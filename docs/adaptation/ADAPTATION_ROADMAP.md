# DSH Go Adaptation Roadmap — Phase 1 Survey Results

**Date:** 2026-11-29
**Status:** Phase 1 Complete (Survey Top 5)
**Next:** Phase 2 Adaptation (Priority Implementation)

---

## Repository Summary

| # | Repo | Type | Language | Key Value for DSH Go |
|---|------|------|----------|---------------------|
| 1 | **memvid** | Memory Layer | Rust (CLI: Node/Python/Rust) | Persistent AI memory (.mv2 file), local-first, no DB |
| 2 | **browser-use** | Web Automation | Python (CLI + Lib) | Browser agent via CDP, Pydantic AI, MCP server |
| 3 | **skills** (mattpocock) | Skill Collection | Markdown (cross-agent) | 30+ engineering/productivity skills, grilling, TDD, code-review |
| 4 | **github-mcp-server** | MCP Server | Go | 25+ GitHub toolsets, 20+ skills, OAuth/PAT auth |
| 5 | **graphify** | Knowledge Graph | Python (CLI + MCP) | Code→Graph (tree-sitter), query/path/explain, 40 langs |

---

## Adaptation Strategy Matrix

### A. Tools/Libraries → Install as Callable Tools

| Repo | Install Method | DSH Go Integration |
|------|----------------|-------------------|
| **memvid** | `cargo install memvid-cli` / `pip install memvid-sdk` / `npm i -g memvid-cli` | Agent Team member: `memory-engineer` with memvid CLI access |
| **browser-use** | `uv tool install browser-use==1.0.9` / `pip install browser-use` | Agent Team member: `web-automator` + MCP server for browser-use |
| **graphify** | `uv tool install graphifyy` / `pipx install graphifyy` | Agent Team member: `code-grapher` + MCP server for live graph queries |

### B. MCP Servers → Configure in DSH Go MCP Config

| Repo | MCP Config | DSH Go Usage |
|------|------------|--------------|
| **github-mcp-server** | Docker: `ghcr.io/github/github-mcp-server` + PAT/OAuth | Direct GitHub ops from Agent Teams (issues, PRs, repos, actions) |
| **graphify** (MCP) | `uv tool install "graphifyy[mcp]"` → `graphify-mcp` | Query live knowledge graph from Agent Teams |
| **browser-use** (MCP) | `browser-use --cli-mcp` | Browser automation via MCP tools |

### C. Skill Collections → Agent Team Roles + DSH Go Plugins

| Repo | Skills Count | Adaptation Approach |
|------|--------------|---------------------|
| **superpowers** | 17 | ✅ Started: Agent Team `superpowers` (5 roles, 7 tasks) |
| **skills** (mattpocock) | 30+ | Map to Agent Team roles: `grill-master`, `tdd-engineer`, `code-reviewer`, `architect`, `debugger` |
| **andrej-karpathy-skills** | ~10 | Map to roles: `llm-engineer`, `optimizer` |
| **agent-skills** (addyosmani) | ~15 | Map to roles: `planner`, `implementer` |
| **replica-skill** | 1 | Agent Team role: `replica-recon` |
| **ui-ux-pro-max-skill** | 1 | Agent Team role: `ux-designer` |
| **find-skills** (vercel) | 1 | DSH Go Plugin: Skill Discovery capsule/panel |
| **ponytail** | 1 | Agent Team role: `ponytail-analyst` |
| **humanizer** | 1 | Agent Team role: `humanizer` |
| **NOIR** | 1 | Agent Team role: `noir-researcher` |

---

## Phase 2: Priority Implementation Plan

### Priority 1: memvid (AI Memory Layer) — **CRITICAL**
> Already referenced in your PROMPT DEV as `memvid` project at `~/memvid`

**Actions:**
1. Install memvid CLI: `cargo install memvid-cli` (needs Rust 1.85+)
2. Or Python SDK: `pip install memvid-sdk[lex,vec,temporal_track]`
3. Create Agent Team member: `memory-engineer`
4. Skills: `memory-put`, `memory-search`, `memory-timeline`, `memory-capsule`
5. Integrate with `mnemon_runtime_memory` for hybrid hot+cold memory

**Files to create:**
```
/root/workspace/dsh-go-tools/memvid-wrapper.sh
/root/workspace/agent-teams/roles/memory-engineer.md
```

---

### Priority 2: browser-use (Web Automation) — **HIGH**
> Browser agent via CDP, works with local Chrome or Cloud

**Actions:**
1. Install: `uv tool install browser-use==1.0.9` (needs Python 3.11+, uv)
2. Run `browser-use skill install` for agent skill
3. Run `browser-use --cli-mcp` for MCP server
3. Create Agent Team member: `web-automator`
4. Skills: `navigate`, `click`, `type`, `extract`, `screenshot`, `captcha-solve`, `proxy-rotate`

**DSH Go Advantage:** Already have `mcp__phone__*` for mobile; browser-use adds **desktop web** automation.

**Files to create:**
```
/root/workspace/dsh-go-tools/browser-use-wrapper.sh
/root/workspace/agent-teams/roles/web-automator.md
```

---

### Priority 3: mattpocock/skills (Skill Collection) — **HIGH**
> 30+ skills: grilling, TDD, code-review, architecture, debugging, research, PR, etc.

**Actions:**
1. Survey all skills in `skills/engineering/` and `skills/productivity/`
2. Map each to Agent Team role or DSH Go plugin
3. Create `find-skills` DSH Go plugin (capsule/panel for skill discovery)
4. Port critical skills as Agent Team execution prompts

**Key Skills → Agent Team Roles:**
| Skill | Role | Type |
|-------|------|------|
| `grill-me` / `grill-with-docs` | `grill-master` | User-invoked |
| `tdd` | `tdd-engineer` | Model-invoked |
| `diagnosing-bugs` | `debugger` | Model-invoked |
| `code-review` | `code-reviewer` | Model-invoked |
| `improve-codebase-architecture` | `architect` | User-invoked |
| `research` | `researcher` | Model-invoked |
| `implement` / `implement-spec` | `implementer` | User-invoked |
| `to-spec` / `to-tickets` | `planner` | User-invoked |
| `wayfinder` | `wayfinder` | User-invoked |
| `pr` | `pr-manager` | Model-invoked |
| `wizard` | `wizard` | User-invoked |

---

### Priority 4: github-mcp-server (GitHub Operations) — **MEDIUM**
> 25 toolsets, 20 skills, full GitHub API via MCP

**Actions:**
1. Configure MCP in DSH Go: Docker `ghcr.io/github/github-mcp-server` with PAT
2. Select toolsets: `repos,issues,pull_requests,actions,code_security,context`
3. Create Agent Team member: `github-operator`
4. Skills: All 20 MCP skills available as subagent prompts

**DSH Go Config:**
```json
{
  "mcpServers": {
    "github": {
      "command": "docker",
      "args": ["run", "-i", "--rm", "-e", "GITHUB_PERSONAL_ACCESS_TOKEN", "ghcr.io/github/github-mcp-server"],
      "env": { "GITHUB_PERSONAL_ACCESS_TOKEN": "${GITHUB_PAT}", "GITHUB_TOOLSETS": "repos,issues,pull_requests,actions,code_security,context" }
    }
  }
}
```

---

### Priority 5: graphify (Knowledge Graph) — **MEDIUM**
> Code→Graph via tree-sitter, query/path/explain, MCP server

**Actions:**
1. Install: `uv tool install "graphifyy[all]"` (includes MCP extra)
2. Run `graphify install --platform agents` for cross-framework skill
3. Run `graphify-mcp` for MCP server against local `graph.json`
4. Create Agent Team member: `code-grapher`
5. Skills: `graphify-query`, `graphify-path`, `graphify-explain`, `graphify-affected`, `graphify-prs`

**Integration with superpowers:** Use graphify for `codebase-exploration` skill in writing-plans phase.

---

## Phase 3: Remaining 12 Repos (Batch Adaptation)

| Batch | Repos | Approach |
|-------|-------|----------|
| **Batch A: Skill Collections** | `andrej-karpathy-skills`, `agent-skills`, `replica-skill`, `ui-ux-pro-max-skill`, `ponytail`, `humanizer`, `NOIR` | Survey → Map to Agent Team roles → Create execution prompts |
| **Batch B: Spec/Methodology** | `spec-kit`, `openspec` | Reference for `writing-plans` skill enhancement |
| **Batch C: Tools** | `codegraph` (similar to graphify), `colbymchenry/codegraph` | Evaluate vs graphify; pick one |
| **Batch D: Research** | `context7` (MCP for docs), `dietrichgebert/ponytail` | MCP config + Agent Team role |

---

## DSH Go Specific Implementation

### 1. Agent Teams Structure (`.agent-teams/`)

```
/root/workspace/.agent-teams/
├── superpowers/          # ✅ Created (staged)
├── memory-engineer/      # memvid wrapper
├── web-automator/        # browser-use wrapper
├── github-operator/      # github-mcp-server
├── code-grapher/         # graphify wrapper
├── grill-master/         # mattpocock grill skills
├── tdd-engineer/         # mattpocock tdd skill
├── code-reviewer/        # mattpocock code-review skill
├── debugger/             # mattpocock diagnosing-bugs
├── architect/            # mattpocock improve-codebase-architecture
├── researcher/           # mattpocock research skill
├── implementer/          # mattpocock implement skill
├── planner/              # mattpocock to-spec/to-tickets
├── wayfinder/            # mattpocock wayfinder
├── pr-manager/           # mattpocock pr skill
├── wizard/               # mattpocock wizard skill
├── replica-recon/        # replica-skill
├── ux-designer/          # ui-ux-pro-max-skill
├── ponytail-analyst/     # ponytail
├── humanizer/            # humanizer
├── noir-researcher/      # NOIR
└── llm-engineer/         # andrej-karpathy-skills
```

### 2. DSH Go Native Plugins (`$DSH_HOME/dsh-go/plugins/`)

| Plugin | Type | Features |
|--------|------|----------|
| `find-skills` | Capsule/Panel | Search & install skills from mattpocock/skills, superpowers, etc. |
| `memvid-panel` | Panel | Visual memory timeline, search, capsule management |
| `graphify-panel` | Panel | Interactive graph.html viewer, query input |
| `browser-use-panel` | Panel | Live view, task input, result display |
| `github-panel` | Panel | Issues, PRs, Actions status, repo browser |

### 3. Tool Wrappers (`/root/workspace/dsh-go-tools/`)

```bash
# memvid-wrapper.sh
memvid() { cargo run --manifest-path ~/memvid/Cargo.toml -- "$@"; }

# browser-use-wrapper.sh
browser-use() { uv run --tool browser-use "$@"; }

# graphify-wrapper.sh
graphify() { uv run --tool graphifyy "$@"; }
```

---

## Installation Commands (Run in DSH Go Terminal)

```bash
# 1. Install Rust (for memvid)
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
source ~/.cargo/env
rustup default stable

# 2. Install uv (for browser-use, graphify, skills)
curl -LsSf https://astral.sh/uv/install.sh | sh
source ~/.bashrc

# 3. Install memvid CLI
cargo install memvid-cli

# 4. Install browser-use (pinned)
uv tool install browser-use==1.0.9
browser-use skill install

# 5. Install graphify (with all extras)
uv tool install "graphifyy[all]"
graphify install --platform agents

# 6. Install mattpocock skills (for any agent)
npx skills@latest add mattpocock/skills -a opencode  # or devin, cursor, etc.

# 7. Configure GitHub MCP (Docker)
docker pull ghcr.io/github/github-mcp-server
# Add to DSH Go MCP config with PAT

# 8. Create tool wrappers
mkdir -p /root/workspace/dsh-go-tools
cat > /root/workspace/dsh-go-tools/memvid-wrapper.sh << 'EOF'
#!/bin/bash
memvid "$@"
EOF
chmod +x /root/workspace/dsh-go-tools/*.sh
```

---

## Next Steps (Phase 2 Execution)

### Immediate (This Session):
1. **Approve superpowers team** → start brainstorming for your target project
2. **Install memvid CLI** → test basic memory operations
3. **Install browser-use** → test local browser automation
4. **Install graphify** → build graph for superpowers repo itself

### Short-term (Next 1-2 Sessions):
1. Create Agent Team roles for memvid, browser-use, graphify
2. Configure GitHub MCP server in DSH Go
3. Build `find-skills` DSH Go plugin (capsule + panel)
4. Map mattpocock skills to Agent Team roles

### Medium-term:
1. Batch adapt remaining 12 repos
2. Create DSH Go native plugins for each major tool
3. Integrate with your existing `note_app` Flutter project
4. Document patterns in `PROMPT_DEV_DSH_GO.md`

---

## Resource Requirements

| Resource | Needed | Status |
|----------|--------|--------|
| Rust 1.85+ | memvid | ❌ Install |
| Python 3.11+ | browser-use, graphify | ✅ Available |
| uv | All Python tools | ❌ Install |
| Docker | github-mcp-server, browser-use cloud | ✅ Available |
| Node.js/npm | memvid CLI alt, skills installer | ✅ Available |
| GitHub PAT | github-mcp-server | 🔐 User provides |

---

## Risk Assessment

| Risk | Impact | Mitigation |
|------|--------|------------|
| Rust compilation time/space | High (memvid) | Use prebuilt binary or Python SDK alternative |
| uv/browser-use version conflicts | Medium | Pin exact versions, use uv tool isolation |
| MCP server config complexity | Medium | Document Docker run commands, test incrementally |
| Token costs (API embeddings) | Medium | Use local embeddings (BGE-small ONNX) for memvid/graphify |
| Skill overlap/conflicts | Low | Namespace Agent Team roles clearly, use subagent isolation |

---

## Success Metrics

- [ ] All 5 priority tools installed and callable from DSH Go
- [ ] Agent Teams for each tool operational
- [ ] `find-skills` plugin working in dsh-go UI
- [ ] GitHub MCP configured and tested
- [ ] Knowledge graph built for at least 2 projects
- [ ] Memory layer (memvid) persisting across sessions
- [ ] Web automation (browser-use) completing real tasks
- [ ] Superpowers team executing a real feature end-to-end

---

**Document Location:** `/root/workspace/ADAPTATION_ROADMAP.md`
**Update:** After each Phase 2 implementation step