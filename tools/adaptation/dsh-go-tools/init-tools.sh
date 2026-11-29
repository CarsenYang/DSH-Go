#!/bin/bash
# init-tools.sh - Initialize all DSH Go tools environment
# Usage: source /root/workspace/dsh-go-tools/init-tools.sh

set -euo pipefail

echo "🔧 Initializing DSH Go tools environment..."

# Load Rust/Cargo env
if [[ -f "$HOME/.cargo/env" ]]; then
    source "$HOME/.cargo/env"
    echo "✅ Rust/Cargo env loaded"
fi

# Load uv env
if [[ -f "$HOME/.local/bin/env" ]]; then
    source "$HOME/.local/bin/env"
    echo "✅ uv env loaded"
fi

# Load memvid wrapper
if [[ -f "/root/workspace/dsh-go-tools/memvid-wrapper.sh" ]]; then
    source "/root/workspace/dsh-go-tools/memvid-wrapper.sh"
    echo "✅ memvid wrapper loaded"
fi

# Load browser-use wrapper
if [[ -f "/root/workspace/dsh-go-tools/browser-use-wrapper.sh" ]]; then
    source "/root/workspace/dsh-go-tools/browser-use-wrapper.sh"
    echo "✅ browser-use wrapper loaded"
fi

# Initialize workspaces
memvid_init_project >/dev/null 2>&1 || true
browser_use_init_workspace >/dev/null 2>&1 || true

echo ""
echo "🎯 All tools ready! Available functions:"
echo ""
echo "  📦 memvid (AI Memory Layer):"
echo "    memvid_create, memvid_put, memvid_put_str, memvid_search, memvid_timeline"
echo "    memvid_lock, memvid_unlock, memvid_ask, memvid_vec_search, memvid_when"
echo "    memvid_init_project, memvid_store_turn, memvid_search_project"
echo ""
echo "  🌐 browser-use (Web Automation):"
echo "    browser_use_task, browser_use_task_model, browser_use_local, browser_use_domains"
echo "    browser_use_secrets, browser_use_workspace, browser_use_mcp_start, browser_use_mcp_stop"
echo "    browser_use_research, browser_use_login, browser_use_doctor"
echo ""
echo "  🔧 Project helpers:"
echo "    Project memory: /root/workspace/.project_memory.mv2"
echo "    Browser workspace: /root/workspace/browser-workspace/"
echo ""
echo "💡 Add to ~/.bashrc for persistence:"
echo "    echo 'source /root/workspace/dsh-go-tools/init-tools.sh' >> ~/.bashrc"