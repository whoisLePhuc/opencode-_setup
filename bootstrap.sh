#!/usr/bin/env bash
# ================================================================
# opencode-_setup — Bootstrap Script
# ================================================================
# Usage:
#   export MINIMAX_API_KEY="sk-..."
#   export ANTHROPIC_AUTH_TOKEN="sk-..."
#   ./bootstrap.sh
#
# What it does:
#   1. Symlinks configs, hooks, MCP servers, skills, agents
#   2. Processes .tmpl files (replaces {{VAR}} with env vars)
#   3. Installs opencode plugins
#   4. Guides you through remaining manual steps
# ================================================================
set -euo pipefail

# ---- Colors ----
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
info()  { echo -e "${CYAN}[INFO]${NC}  $*"; }
ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
fail()  { echo -e "${RED}[FAIL]${NC}  $*"; }
header(){ echo -e "\n${BOLD}━━━ $* ━━━${NC}"; }

# ---- Resolve repo directory ----
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
info "Repo directory: $REPO_DIR"

# ---- Prerequisites ----
header "Checking prerequisites"

for cmd in bash git node python3; do
    if command -v "$cmd" &>/dev/null; then
        ok "$cmd found: $(command -v "$cmd")"
    else
        fail "$cmd not found. Please install it first."
        exit 1
    fi
done

if command -v opencode &>/dev/null; then
    ok "opencode found: $(command -v opencode)"
else
    warn "opencode not found in PATH. Install it from https://opencode.ai/download"
    warn "Continuing with file setup only..."
fi

# ---- Environment variables ----
header "Checking secrets"

SECRETS_MISSING=false

if [ -z "${MINIMAX_API_KEY:-}" ]; then
    warn "MINIMAX_API_KEY not set — config will have placeholder"
    SECRETS_MISSING=true
else
    ok "MINIMAX_API_KEY set"
fi

if [ -z "${ANTHROPIC_AUTH_TOKEN:-}" ]; then
    warn "ANTHROPIC_AUTH_TOKEN not set — claude-settings will have placeholder"
    SECRETS_MISSING=true
else
    ok "ANTHROPIC_AUTH_TOKEN set"
fi

# Try loading from .env if exists
if [ -f "$REPO_DIR/secrets/.env" ]; then
    set -a; source "$REPO_DIR/secrets/.env"; set +a
    info "Loaded secrets from secrets/.env"
fi

# ---- Helper: process template ----
process_template() {
    local src="$1" dst="$2"
    local tmp
    tmp=$(mktemp)

    cp "$src" "$tmp"

    # Replace {{HOME}} with actual $HOME
    # Escape $HOME for sed (replace / with \/)
    local home_escaped
    home_escaped=$(echo "$HOME" | sed 's/[\/&]/\\&/g')
    sed -i "s/{{HOME}}/$home_escaped/g" "$tmp"

    # Replace {{VAR}} with environment variable values
    for var in MINIMAX_API_KEY ANTHROPIC_AUTH_TOKEN OPENAI_API_KEY; do
        if [ -n "${!var:-}" ]; then
            local val_escaped
            val_escaped=$(echo "${!var}" | sed 's/[\/&]/\\&/g')
            sed -i "s/{{$var}}/$val_escaped/g" "$tmp"
        fi
    done

    mkdir -p "$(dirname "$dst")"
    mv "$tmp" "$dst"
    chmod 644 "$dst"
    ok "Templated: $src → $dst"
}

# ---- Helper: create symlink with backup ----
safe_symlink() {
    local target="$1" link_path="$2"
    mkdir -p "$(dirname "$link_path")"

    if [ -L "$link_path" ]; then
        local current
        current=$(readlink "$link_path")
        if [ "$current" = "$target" ]; then
            ok "Symlink already correct: $link_path"
            return 0
        fi
        warn "Replacing symlink: $link_path (was → $current)"
        rm "$link_path"
    elif [ -e "$link_path" ]; then
        local backup="${link_path}.bak.$(date +%s)"
        warn "Backing up existing file: $link_path → $backup"
        mv "$link_path" "$backup"
    fi

    ln -sf "$target" "$link_path"
    ok "Symlink created: $link_path → $target"
}

# ================================================================
# STEP 1: Config files
# ================================================================
header "Step 1/5 — Config files"

process_template "$REPO_DIR/configs/opencode.json.tmpl" \
    "$HOME/.config/opencode/opencode.json"

process_template "$REPO_DIR/configs/claude-settings.json.tmpl" \
    "$HOME/.claude/settings.json"

safe_symlink "$REPO_DIR/claude/.mcp.json" \
    "$HOME/.claude/.mcp.json"

# ================================================================
# STEP 2: Claude hooks
# ================================================================
header "Step 2/5 — Claude hooks"

for hook in cbm-code-discovery-gate cbm-session-reminder cbm-subagent-reminder; do
    chmod +x "$REPO_DIR/claude/hooks/$hook"
    safe_symlink "$REPO_DIR/claude/hooks/$hook" \
        "$HOME/.claude/hooks/$hook"
done

# ================================================================
# STEP 3: Custom MCP servers
# ================================================================
header "Step 3/5 — Custom MCP servers"

safe_symlink "$REPO_DIR/mcp/markitdown" \
    "$HOME/.config/opencode/markitdown-mcp"

chmod +x "$REPO_DIR/mcp/graphify-mcp.sh"
safe_symlink "$REPO_DIR/mcp/graphify-mcp.sh" \
    "$HOME/.config/opencode/graphify-mcp.sh"

# Install markitdown CLI if missing
if ! command -v markitdown &>/dev/null; then
    warn "markitdown CLI not found. Install it:"
    warn "  pip install markitdown"
    warn "  # or download binary to ~/.local/bin/markitdown"
else
    ok "markitdown CLI found"
fi

# codebase-memory-mcp binary check
if [ -x "$HOME/.local/bin/codebase-memory-mcp" ]; then
    ok "codebase-memory-mcp binary found"
else
    warn "codebase-memory-mcp not at ~/.local/bin/codebase-memory-mcp"
    warn "Install from: https://github.com/your-org/codebase-memory-mcp"
fi

# ================================================================
# STEP 4: Skills & agent definitions
# ================================================================
header "Step 4/5 — Skills & agents"

# oh-my-openagent (agent definitions)
safe_symlink "$REPO_DIR/agents/oh-my-openagent.json" \
    "$HOME/.config/opencode/oh-my-openagent.json"

# Custom graphify skill
safe_symlink "$REPO_DIR/skills/graphify" \
    "$HOME/.config/opencode/skills/graphify"

# User skills (all 35 from ~/.agents/skills/)
for skill_dir in "$REPO_DIR/skills/user/"*/; do
    skill_name="$(basename "$skill_dir")"
    safe_symlink "$skill_dir" "$HOME/.agents/skills/$skill_name"
done

# Create Claude Code pointer files for ~/.claude/skills/
# (opencode reads these as text symlinks)
header "Creating Claude Code skill pointers"

mkdir -p "$HOME/.claude/skills"
for skill_dir in "$REPO_DIR/skills/user/"*/; do
    skill_name="$(basename "$skill_dir")"
    pointer_file="$HOME/.claude/skills/$skill_name"
    rel_path="../../.agents/skills/$skill_name"

    if [ ! -f "$pointer_file" ]; then
        echo "$rel_path" > "$pointer_file"
        ok "Pointer created: ~/.claude/skills/$skill_name → $rel_path"
    fi
done

# ================================================================
# STEP 5: Install opencode plugins
# ================================================================
header "Step 5/5 — Opencode plugins"

if command -v opencode &>/dev/null; then
    for plugin in \
        "oh-my-openagent@latest" \
        "superpowers@git+https://github.com/obra/superpowers.git" \
        "opencode-openai-codex-auth"; do
        if opencode plugin list 2>/dev/null | grep -q "$plugin"; then
            ok "Plugin already installed: $plugin"
        else
            info "Installing plugin: $plugin"
            opencode plugin add "$plugin" 2>/dev/null && \
                ok "Installed: $plugin" || \
                warn "Failed to install: $plugin (may need manual setup)"
        fi
    done
else
    warn "Skip plugin installation — opencode CLI not available"
fi

# ================================================================
# Summary
# ================================================================
header "Setup complete!"
echo ""
echo -e "  ${GREEN}✓${NC} Config files installed"
echo -e "  ${GREEN}✓${NC} Hooks installed"
echo -e "  ${GREEN}✓${NC} MCP servers installed"
echo -e "  ${GREEN}✓${NC} Skills & agents installed"
echo -e "  ${GREEN}✓${NC} Plugins installed"
echo ""

if [ "$SECRETS_MISSING" = true ]; then
    warn "Some secrets were not set. Config files may contain {{PLACEHOLDER}} values."
    echo ""
    echo "  To fix, either:"
    echo "    1. Export vars before running:"
    echo "       export MINIMAX_API_KEY=\"sk-...\""
    echo "       export ANTHROPIC_AUTH_TOKEN=\"sk-...\""
    echo "       ./bootstrap.sh"
    echo ""
    echo "    2. Create secrets/.env file (see secrets/.env.example)"
    echo ""
fi

echo -e "  ${YELLOW}Next steps${NC}:"
echo "    1. Verify opencode picks up the config: opencode config"
echo "    2. Check MCP servers are registered: opencode mcp list"
echo "    3. Open opencode and start coding!"
echo ""
echo -e "  ${CYAN}Happy coding!${NC}"
