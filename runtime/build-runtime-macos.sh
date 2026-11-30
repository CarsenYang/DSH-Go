#!/usr/bin/env bash
# Builds the bundled Android runtime on macOS with the unchanged runtime/build-runtime.sh
# recipe, which itself assumes a Linux x86_64 host (GNU userland, bash 4, a Linux Node.js
# for npm). This entrypoint only supplies the host tooling macOS lacks, then execs the
# recipe with the same arguments and environment:
#
#   runtime/build-runtime-macos.sh                  # both ABIs (x86_64 first)
#   runtime/build-runtime-macos.sh arm64-v8a        # one ABI
#   COMPRESS=gz runtime/build-runtime-macos.sh      # same knobs as the Linux script
#   RUNTIME_OUT=/path runtime/build-runtime-macos.sh
#
# Outputs, pins and runtimeVersion are those of runtime/build-runtime.sh; nothing here is
# part of the Android recipe, so the Linux build identity is unchanged.
#
#   * bash 4: the recipe uses mapfile and associative arrays. macOS's /bin/bash 3.2 is
#     re-exec'd as Homebrew bash (`brew install bash`).
#   * sha256sum: macOS 15 ships /sbin/sha256sum with GNU's output format; older systems get
#     a shasum -a 256 shim (also required by lib/android_recipe.py, which runs it).
#   * host npm: the recipe's host_npm() downloads the pinned Node for Linux x86_64 and only
#     falls back to PATH for other hosts, so the pinned NODE_VERSION's official Darwin build
#     is put on PATH first. npm >= 10.4 is required because the recipe installs with
#     --os=linux --cpu=... --libc=glibc; an older npm would put the host's optional
#     dependencies into the Android rootfs. The download is verified against the mirror's
#     SHASUMS256.txt, like an unpinned input in the recipe.
#   * uname: host_npm() reads `uname -m` and treats x86_64 as "Linux x86_64 host", which is
#     every Intel Mac. A PATH shim answers `-m` with arm64 so the recipe uses the npm on
#     PATH; the recipe reads uname nowhere else. Add a real host branch to
#     build-runtime.sh before relying on uname anywhere else here.
#
# Requires Xcode command line tools (curl, tar, file, python3 3.9+), Homebrew bash and xz.
# zstd is required for Ubuntu noble deb data when python3 < 3.14; gpgv only when
# runtime/locks/ubuntu-noble-*.json is missing or UPDATE_DEB_LOCK=1 re-resolves it.
# DSH_BASH points at a bash >= 4 outside Homebrew's paths.
#
# xz versions differ between macOS and CI, so compressed archive bytes (and the manifest's
# rootfsSha256) can differ for identical inputs. The tar content and runtimeVersion are
# input-derived and match; do not mix macOS and CI assets under one runtimeVersion, because
# upgrade and delta tooling compares archive hashes.
set -euo pipefail

HERE="$(CDPATH= cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE="$HERE/.cache"
SHIM="$HERE/.work/macos-shims"
HOST_ARCH="$(uname -m)"

log() { printf '\033[1;34m[runtime-macos %s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
die() { printf '\033[1;31m[runtime-macos] error:\033[0m %s\n' "$*" >&2; exit 1; }
sha256_of() { sha256sum "$1" | cut -d' ' -f1; }

[[ -n "${BASH_VERSION:-}" ]] || die "run this with bash: bash runtime/build-runtime-macos.sh"
[[ "$(uname -s)" == Darwin ]] || die "this entrypoint is for macOS; use runtime/build-runtime.sh on Linux"
[[ -f "$HERE/build-runtime.sh" ]] || die "runtime/build-runtime.sh not found next to $0"

# ---- bash >= 4: the recipe uses mapfile and associative arrays ---------------------------
if (( ${BASH_VERSINFO[0]:-0} < 4 )); then
  bash4=""
  for candidate in "${DSH_BASH:-}" \
                   "$(brew --prefix 2>/dev/null || true)/bin/bash" \
                   /opt/homebrew/bin/bash /usr/local/bin/bash \
                   /opt/homebrew/opt/bash/bin/bash /usr/local/opt/bash/bin/bash; do
    [[ -n "$candidate" && -x "$candidate" ]] || continue
    if "$candidate" -c '(( BASH_VERSINFO[0] >= 4 ))' 2>/dev/null; then bash4="$candidate"; break; fi
  done
  [[ -n "$bash4" ]] || die "bash $BASH_VERSION is too old for runtime/build-runtime.sh; install Homebrew bash: brew install bash"
  log "re-executing with $bash4 ($("$bash4" -c 'printf %s "$BASH_VERSION"'))"
  exec "$bash4" "$0" "$@"
fi

command -v python3 >/dev/null || die "python3 is required: install the Xcode command line tools (xcode-select --install)"
command -v xz >/dev/null || die "xz is required: brew install xz"
if ! python3 -I -c 'import compression.zstd' 2>/dev/null && ! command -v zstd >/dev/null; then
  die "zstd is required to unpack Ubuntu noble debs with this python3: brew install zstd"
fi

# ---- recipe constants: reuse the Linux script's defaults instead of copying them ---------
recipe_default() {  # $1 = NAME -> default value of NAME="${NAME:-default}"
  python3 -I - "$HERE/build-runtime.sh" "$1" <<'PYEOF'
import re, sys
source = open(sys.argv[1], encoding="utf-8").read()
name = re.escape(sys.argv[2])
match = re.search(r'^%s="\$\{%s:-(.*)\}"$' % (name, name), source, re.M)
print(match[1] if match else "", end="")
PYEOF
}
recipe_value() {  # $1 = NAME -> literal value of NAME="value"
  python3 -I - "$HERE/build-runtime.sh" "$1" <<'PYEOF'
import re, sys
source = open(sys.argv[1], encoding="utf-8").read()
match = re.search(r'^%s="([^"\n]*)"$' % re.escape(sys.argv[2]), source, re.M)
print(match[1] if match else "", end="")
PYEOF
}

NODE_VERSION="${NODE_VERSION:-$(recipe_default NODE_VERSION)}"
NODE_MIRROR="${NODE_MIRROR:-$(recipe_value NODE_MIRROR)}"
[[ -n "$NODE_VERSION" && -n "$NODE_MIRROR" ]] || die "cannot read NODE_VERSION/NODE_MIRROR from runtime/build-runtime.sh"

case "$HOST_ARCH" in
  x86_64) NODE_ARCH=x64 ;;
  arm64|aarch64) NODE_ARCH=arm64 ;;
  *) die "unsupported macOS host architecture: $HOST_ARCH" ;;
esac

# ---- host shims --------------------------------------------------------------------------
rm -rf "$SHIM" || die "cannot reset $SHIM"
mkdir -p "$SHIM" || die "cannot create $SHIM"

# host_npm() treats uname -m == x86_64 as a Linux x86_64 host and runs the linux-x64 Node
# from the download cache. Every Intel Mac would take that branch; answer as a non-x86_64
# host so the recipe uses the pinned Darwin Node on PATH below.
cat > "$SHIM/uname" <<'EOF'
#!/bin/sh
if [ "$1" = "-m" ] || [ "$1" = "--machine" ]; then printf 'arm64\n'; exit 0; fi
exec /usr/bin/uname "$@"
EOF
chmod 0755 "$SHIM/uname"

if ! command -v sha256sum >/dev/null 2>&1; then
  cat > "$SHIM/sha256sum" <<'EOF'
#!/bin/sh
[ "$1" = "--" ] && shift
exec /usr/bin/shasum -a 256 "$@"
EOF
  chmod 0755 "$SHIM/sha256sum"
  log "sha256sum not found; using a shasum -a 256 shim"
fi
export PATH="$SHIM:$PATH"

# ---- pinned host Node.js (same NODE_VERSION as the Linux host npm) ------------------------
host_node_bin() {
  local name="node-v$NODE_VERSION-darwin-$NODE_ARCH.tar.xz"
  local cache="$CACHE/node/v$NODE_VERSION" tarball="$CACHE/node/v$NODE_VERSION/$name"
  local sums="$cache/SHASUMS256.txt" want dir parent
  mkdir -p "$cache"
  if [[ ! -s "$sums" ]]; then
    log "download $NODE_MIRROR/v$NODE_VERSION/SHASUMS256.txt"
    curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -sS -o "$sums.part" \
      "$NODE_MIRROR/v$NODE_VERSION/SHASUMS256.txt" || { rm -f "$sums.part"; die "cannot download SHASUMS256.txt for Node $NODE_VERSION"; }
    mv "$sums.part" "$sums"
  fi
  want="$(awk -v f="$name" '$2==f {print $1}' "$sums")"
  [[ -n "$want" ]] || die "$name is not listed in $sums (bump NODE_VERSION?)"
  if [[ ! -f "$tarball" || "$(sha256_of "$tarball")" != "$want" ]]; then
    log "download $NODE_MIRROR/v$NODE_VERSION/$name"
    curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -sS -o "$tarball.part" \
      "$NODE_MIRROR/v$NODE_VERSION/$name" || { rm -f "$tarball.part"; die "cannot download $name"; }
    [[ "$(sha256_of "$tarball.part")" == "$want" ]] || { rm -f "$tarball.part"; die "sha256 mismatch for $name"; }
    mv "$tarball.part" "$tarball"
  fi
  parent="$CACHE/host-node-darwin"
  dir="$parent/node-v$NODE_VERSION-darwin-$NODE_ARCH"
  if [[ ! -x "$dir/bin/node" || ! -f "$dir/.complete" || "$(cat "$dir/.sha256" 2>/dev/null || true)" != "$want" ]]; then
    rm -rf "$dir" || die "cannot clear incomplete host Node cache $dir"
    mkdir -p "$parent" || die "cannot create host Node cache"
    tar -xJf "$tarball" -C "$parent" || die "cannot extract host Node $tarball"
    [[ "$("$dir/bin/node" -v)" == "v$NODE_VERSION" ]] || die "host Node $dir does not report v$NODE_VERSION"
    printf '%s' "$want" > "$dir/.sha256" || die "cannot record host Node digest"
    touch "$dir/.complete" || die "cannot mark host Node cache complete"
  fi
  printf '%s' "$dir/bin"
}

NODE_BIN="$(host_node_bin)"
export PATH="$NODE_BIN:$PATH"
NPM_BIN="$NODE_BIN/npm"
[[ -x "$NPM_BIN" ]] || die "Node $NODE_VERSION has no npm at $NPM_BIN"
npm_version="$("$NPM_BIN" --version)"
npm_major="${npm_version%%.*}"; npm_rest="${npm_version#*.}"; npm_minor="${npm_rest%%.*}"
if (( npm_major < 10 || (npm_major == 10 && npm_minor < 4) )); then
  die "npm $npm_version is too old: the runtime needs --os/--libc (npm >= 10.4), which Node $NODE_VERSION ships"
fi

# ---- early, actionable errors for the inputs the recipe would fail on later --------------
abis=("$@")
[[ ${#abis[@]} -gt 0 ]] || abis=(x86_64 arm64-v8a)
for abi in "${abis[@]}"; do
  case "$abi" in
    arm64-v8a) arch=arm64 ;;
    x86_64) arch=amd64 ;;
    *) continue ;;  # let build-runtime.sh reject unknown ABIs
  esac
  lock="$HERE/locks/ubuntu-noble-$arch.json"
  if [[ ! -f "$lock" || "${UPDATE_DEB_LOCK:-0}" == 1 ]] && ! command -v gpgv >/dev/null; then
    die "gpgv is required to resolve $lock: install it (e.g. Homebrew gnupg) and put gpgv on PATH"
  fi
done

log "host: macOS $HOST_ARCH, bash $BASH_VERSION, Node $NODE_VERSION darwin-$NODE_ARCH (npm $npm_version)"
exec "$BASH" "$HERE/build-runtime.sh" "$@"
