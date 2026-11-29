#!/bin/bash
# memvid-wrapper.sh - Memvid CLI wrapper for DSH Go Agent Teams
# Usage: source this file, then use functions: memvid_create, memvid_put, memvid_search, memvid_timeline, memvid_capsule

set -euo pipefail

# Ensure cargo env is loaded
if [[ -f "$HOME/.cargo/env" ]]; then
    source "$HOME/.cargo/env"
fi

MEMCVID_CMD="memvid"

# =============================================================================
# Core Operations
# =============================================================================

# Create a new memory file
# Usage: memvid_create <memory-file.mv2>
memvid_create() {
    local memory_file="${1:?Usage: memvid_create <memory-file.mv2>}"
    $MEMCVID_CMD create "$memory_file"
}

# Put content into memory (reads from stdin or file)
# Usage: memvid_put <memory-file.mv2> [--input <file>] [--title "title"] [--tag key=value] [--embedding]
memvid_put() {
    local memory_file="${1:?Usage: memvid_put <memory-file.mv2> [options]}"
    shift
    $MEMCVID_CMD put "$memory_file" "$@"
}

# Put string directly
# Usage: memvid_put_str <memory-file.mv2> "content" [--title "title"]
memvid_put_str() {
    local memory_file="${1:?Usage: memvid_put_str <memory-file.mv2> \"content\" [options]}"
    local content="${2:?Content required}"
    shift 2
    echo "$content" | $MEMCVID_CMD put "$memory_file" "$@"
}

# Search memory (lexical + semantic hybrid)
# Usage: memvid_search <memory-file.mv2> "query" [--k 10]
memvid_search() {
    local memory_file="${1:?Usage: memvid_search <memory-file.mv2> \"query\" [options]}"
    local query="${2:?Query required}"
    shift 2
    $MEMCVID_CMD find "$memory_file" --query "$query" "$@"
}

# Timeline view
# Usage: memvid_timeline <memory-file.mv2>
memvid_timeline() {
    local memory_file="${1:?Usage: memvid_timeline <memory-file.mv2>}"
    $MEMCVID_CMD timeline "$memory_file"
}

# Stats
# Usage: memvid_stats <memory-file.mv2>
memvid_stats() {
    local memory_file="${1:?Usage: memvid_stats <memory-file.mv2>}"
    $MEMCVID_CMD stats "$memory_file"
}

# =============================================================================
# Capsule Operations (Encrypted .mv2e)
# =============================================================================

# Encrypt memory to capsule
# Usage: memvid_lock <memory-file.mv2> <capsule-file.mv2e> --password "pass"
memvid_lock() {
    local memory_file="${1:?Usage: memvid_lock <memory-file.mv2> <capsule-file.mv2e> --password \"pass\"}"
    local capsule_file="${2:?Capsule file required}"
    shift 2
    $MEMCVID_CMD lock "$memory_file" "$capsule_file" "$@"
}

# Decrypt capsule to memory
# Usage: memvid_unlock <capsule-file.mv2e> <memory-file.mv2> --password "pass"
memvid_unlock() {
    local capsule_file="${1:?Usage: memvid_unlock <capsule-file.mv2e> <memory-file.mv2> --password \"pass\"}"
    local memory_file="${2:?Memory file required}"
    shift 2
    $MEMCVID_CMD unlock "$capsule_file" "$memory_file" "$@"
}

# =============================================================================
# Advanced Operations
# =============================================================================

# Ask question with retrieval + synthesis
# Usage: memvid_ask <memory-file.mv2> "question"
memvid_ask() {
    local memory_file="${1:?Usage: memvid_ask <memory-file.mv2> \"question\"}"
    local question="${2:?Question required}"
    $MEMCVID_CMD ask "$memory_file" --question "$question"
}

# Vector similarity search
# Usage: memvid_vec_search <memory-file.mv2> "query" [--k 10]
memvid_vec_search() {
    local memory_file="${1:?Usage: memvid_vec_search <memory-file.mv2> \"query\" [options]}"
    local query="${2:?Query required}"
    shift 2
    $MEMCVID_CMD vec-search "$memory_file" --query "$query" "$@"
}

# Temporal query
# Usage: memvid_when <memory-file.mv2> "last week"
memvid_when() {
    local memory_file="${1:?Usage: memvid_when <memory-file.mv2> \"temporal phrase\"}"
    local phrase="${2:?Temporal phrase required}"
    $MEMCVID_CMD when "$memory_file" --phrase "$phrase"
}

# Verify integrity
# Usage: memvid_verify <memory-file.mv2>
memvid_verify() {
    local memory_file="${1:?Usage: memvid_verify <memory-file.mv2>}"
    $MEMCVID_CMD verify "$memory_file"
}

# Export facts
# Usage: memvid_export_facts <memory-file.mv2> --format ntriples|json|csv
memvid_export_facts() {
    local memory_file="${1:?Usage: memvid_export_facts <memory-file.mv2> --format ntriples|json|csv}"
    shift
    $MEMCVID_CMD export "$memory_file" "$@"
}

# =============================================================================
# Project Memory Helpers
# =============================================================================

# Default project memory location
DEFAULT_PROJECT_MEMORY="/root/workspace/.project_memory.mv2"

# Initialize project memory if not exists
memvid_init_project() {
    if [[ ! -f "$DEFAULT_PROJECT_MEMORY" ]]; then
        echo "Initializing project memory at $DEFAULT_PROJECT_MEMORY"
        memvid_create "$DEFAULT_PROJECT_MEMORY"
    fi
}

# Store conversation turn
# Usage: memvid_store_turn "user: ...\nassistant: ..."
memvid_store_turn() {
    local content="${1:?Content required}"
    memvid_init_project
    echo "$content" | memvid_put "$DEFAULT_PROJECT_MEMORY" --title "Conversation Turn $(date -u +%Y-%m-%dT%H:%M:%SZ)" --tag type=conversation --tag timestamp="$(date -u +%s)"
}

# Search project memory
# Usage: memvid_search_project "query"
memvid_search_project() {
    local query="${1:?Query required}"
    memvid_init_project
    memvid_search "$DEFAULT_PROJECT_MEMORY" "$query"
}

# =============================================================================
# Export functions
# =============================================================================
export -f memvid_create memvid_put memvid_put_str memvid_search memvid_timeline memvid_stats
export -f memvid_lock memvid_unlock memvid_ask memvid_vec_search memvid_when memvid_verify memvid_export_facts
export -f memvid_init_project memvid_store_turn memvid_search_project

echo "memvid wrapper loaded. Functions available:"
echo "  memvid_create, memvid_put, memvid_put_str, memvid_search, memvid_timeline, memvid_stats"
echo "  memvid_lock, memvid_unlock, memvid_ask, memvid_vec_search, memvid_when, memvid_verify"
echo "  memvid_init_project, memvid_store_turn, memvid_search_project"