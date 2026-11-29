#!/bin/bash
# browser-use-wrapper.sh - Browser-use CLI wrapper for DSH Go Agent Teams
# Usage: source this file, then use functions: browser_use_task, browser_use_mcp

set -euo pipefail

# Ensure uv env is loaded
if [[ -f "$HOME/.local/bin/env" ]]; then
    source "$HOME/.local/bin/env"
fi

BROWSER_USE_CMD="browser-use"

# =============================================================================
# Core Operations
# =============================================================================

# Run a browser task
# Usage: browser_use_task "task description" [--model bu-4.0] [--browser chromium]
browser_use_task() {
    local task="${1:?Usage: browser_use_task \"task description\" [options]}"
    shift
    $BROWSER_USE_CMD "$task" "$@"
}

# Run with specific model
# Usage: browser_use_task_model "task" "model-name"
browser_use_task_model() {
    local task="${1:?Task required}"
    local model="${2:?Model required (e.g., bu-4.0, bu-4.0-mini, bu-4.0-pro, gpt-6-luna)}"
    $BROWSER_USE_CMD "$task" --llm "$model"
}

# Run with local browser
# Usage: browser_use_local "task" [chromium|chrome]
browser_use_local() {
    local task="${1:?Task required}"
    local browser="${2:-chromium}"
    $BROWSER_USE_CMD "$task" --browser "$browser"
}

# Run with specific allowed domains
# Usage: browser_use_domains "task" "example.com,*.google.com"
browser_use_domains() {
    local task="${1:?Task required}"
    local domains="${2:?Comma-separated domains required}"
    $BROWSER_USE_CMD "$task" --allowed-domains "$domains"
}

# Run with sensitive data (passwords, tokens)
# Usage: browser_use_secrets "task" "password=secret123,api_key=xxx"
browser_use_secrets() {
    local task="${1:?Task required}"
    local secrets="${2:?Comma-separated key=value pairs}"
    $BROWSER_USE_CMD "$task" --sensitive-data "$secrets"
}

# Run with workspace for uploads/downloads
# Usage: browser_use_workspace "task" /path/to/workspace
browser_use_workspace() {
    local task="${1:?Task required}"
    local workspace="${2:?Workspace path required}"
    $BROWSER_USE_CMD "$task" --workspace "$workspace"
}

# =============================================================================
# MCP Server (for Agent Teams integration)
# =============================================================================

# Start MCP server (run in background)
# Usage: browser_use_mcp_start [--port 3000]
browser_use_mcp_start() {
    $BROWSER_USE_CMD --cli-mcp "$@" &
    local pid=$!
    echo $pid > /tmp/browser-use-mcp.pid
    echo "Browser-use MCP server started (PID: $pid)"
}

# Stop MCP server
browser_use_mcp_stop() {
    if [[ -f /tmp/browser-use-mcp.pid ]]; then
        kill $(cat /tmp/browser-use-mcp.pid) 2>/dev/null || true
        rm -f /tmp/browser-use-mcp.pid
        echo "Browser-use MCP server stopped"
    fi
}

# =============================================================================
# Skill Installation
# =============================================================================

# Install browser-use skill for agent
browser_use_skill_install() {
    $BROWSER_USE_CMD skill install
}

# =============================================================================
# Doctor / Diagnostics
# =============================================================================

# Run diagnostics
browser_use_doctor() {
    $BROWSER_USE_CMD --doctor
}

# =============================================================================
# Project Helpers
# =============================================================================

# Default project browser workspace
DEFAULT_BROWSER_WORKSPACE="/root/workspace/browser-workspace"

browser_use_init_workspace() {
    mkdir -p "$DEFAULT_BROWSER_WORKSPACE/downloads"
    mkdir -p "$DEFAULT_BROWSER_WORKSPACE/uploads"
    echo "Browser workspace initialized at $DEFAULT_BROWSER_WORKSPACE"
}

# Quick research task
# Usage: browser_use_research "research topic" [output-file]
browser_use_research() {
    local topic="${1:?Research topic required}"
    local output="${2:-}"
    local task="Research $topic thoroughly. Find authoritative sources, extract key facts, and provide a structured summary with citations."
    if [[ -n "$output" ]]; then
        task="$task Save the research to $output."
    fi
    browser_use_task "$task" --workspace "$DEFAULT_BROWSER_WORKSPACE"
}

# Quick login task (for sites with saved profiles)
# Usage: browser_use_login "site-name" "username"
browser_use_login() {
    local site="${1:?Site name required}"
    local username="${2:?Username required}"
    browser_use_task "Log into $site as $username using the saved profile. Handle any 2FA if needed." --browser chrome
}

# =============================================================================
# Export functions
# =============================================================================
export -f browser_use_task browser_use_task_model browser_use_local browser_use_domains
export -f browser_use_secrets browser_use_workspace browser_use_mcp_start browser_use_mcp_stop
export -f browser_use_skill_install browser_use_doctor browser_use_init_workspace
export -f browser_use_research browser_use_login

echo "browser-use wrapper loaded. Functions available:"
echo "  browser_use_task, browser_use_task_model, browser_use_local, browser_use_domains"
echo "  browser_use_secrets, browser_use_workspace, browser_use_mcp_start, browser_use_mcp_stop"
echo "  browser_use_skill_install, browser_use_doctor, browser_use_init_workspace"
echo "  browser_use_research, browser_use_login"