# opencode-_setup 🚀

> Một cú phát — setup opencode hoàn chỉnh.  
> One command — complete opencode setup with all MCP servers, skills, hooks, and configs.

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

---

## 📦 What's included

| Category | Items |
|----------|-------|
| **MCP Servers** | 9 servers: `sequential-thinking`, `github`, `paretools-git`, `paretools-lint`, `paretools-test`, `sqlite`, `markitdown`, `graphify`, `codebase-memory-mcp` |
| **Configs** | `opencode.json` (providers, MCPs, plugins), `claude-settings.json` (env, hooks, marketplaces) |
| **Hooks** | 3 codebase-memory-mcp hooks (PreToolUse, SessionStart, SubagentStart) |
| **Custom MCPs** | `markitdown-mcp` (Python), `graphify-mcp.sh` (conditional MCP server) |
| **Agent Definitions** | 10 agents + 8 categories via `oh-my-openagent.json` |
| **User Skills** | 35 skills (drawio, latex, graphviz, mermaid, understand, ...) |
| **Custom Skills** | `graphify` skill (knowledge graph visualization) |
| **Plugins** | `oh-my-openagent`, `superpowers`, `opencode-openai-codex-auth` |

---

## 🚀 Quick start

```bash
# 1. Clone
git clone <your-repo-url> ~/opencode-setup

# 2. Set secrets (API keys)
export MINIMAX_API_KEY="sk-..."
export ANTHROPIC_AUTH_TOKEN="sk-..."

# 3. Run bootstrap — that's it!
cd ~/opencode-setup && ./bootstrap.sh
```

The script will:

1. ✅ Template config files (replace `{{VAR}}` with your env vars)
2. ✅ Create symlinks to `~/.config/opencode/`, `~/.claude/`, `~/.agents/skills/`
3. ✅ Make hooks executable
4. ✅ Install opencode plugins
5. ✅ Check prerequisites (git, node, python3, opencode)

---

## 📁 Repository structure

```
opencode-setup/
├── bootstrap.sh               # One-command setup script
├── configs/
│   ├── opencode.json.tmpl     # Opencode config (template — secrets via {{VAR}})
│   └── claude-settings.json.tmpl  # Claude settings (template)
├── claude/
│   ├── .mcp.json              # Claude MCP definition
│   └── hooks/                 # codebase-memory-mcp hooks
│       ├── cbm-code-discovery-gate
│       ├── cbm-session-reminder
│       └── cbm-subagent-reminder
├── mcp/
│   ├── markitdown/server.py   # Markitdown MCP server
│   └── graphify-mcp.sh        # Graphify MCP server (conditional)
├── agents/
│   └── oh-my-openagent.json   # Agent definitions (sisyphus, oracle, etc.)
├── skills/
│   ├── user/                  # 35 user-developed skills
│   └── graphify/              # Custom graphify skill
├── secrets/
│   └── .env.example           # Template for API keys (gitignored)
└── .gitignore
```

---

## 🔧 Manual dependencies

These tools are **not included** in the repo and need to be installed separately:

| Tool | Install | Used by |
|------|---------|---------|
| **opencode** | [opencode.ai/download](https://opencode.ai/download) | Required — the AI code editor itself |
| **markitdown** | `pip install markitdown` or download binary | `markitdown-mcp` server |
| **codebase-memory-mcp** | Download from releases | Code discovery MCP server |
| **Node.js** | `nvm` or system package manager | MCP servers via `npx` |

> For `codebase-memory-mcp`, download the binary and place it at `~/.local/bin/codebase-memory-mcp`.

---

## 🔐 Secrets

This repo is **public** — API keys are never committed.

**Template files** use `{{VAR}}` placeholders that `bootstrap.sh` replaces from environment variables:

```bash
export MINIMAX_API_KEY="sk-..."
export ANTHROPIC_AUTH_TOKEN="sk-..."
```

Or create `secrets/.env` (gitignored):

```bash
cp secrets/.env.example secrets/.env
# Edit secrets/.env with your keys
```

---

## 🔄 Syncing updates

When you update a config or skill locally:

```bash
# Pull latest changes from this repo to your system
cd ~/opencode-setup && git pull && ./bootstrap.sh
```

To push local changes back to the repo (manual for now):

```bash
# Update hooks
cp ~/.claude/hooks/cbm-* claude/hooks/

# Update config templates (manually re-template secrets)
cp ~/.config/opencode/opencode.json configs/opencode.json.tmpl
# Then replace API keys with {{PLACEHOLDER}} again

# Update MCP servers
cp ~/.config/opencode/markitdown-mcp/server.py mcp/markitdown/
cp ~/.config/opencode/graphify-mcp.sh mcp/

# Update agent definitions
cp ~/.config/opencode/oh-my-openagent.json agents/

# Commit & push
git add -A && git commit -m "sync: update configs and skills"
git push
```

---

## 🗺️ Roadmap

- [ ] Automated backup script (`scripts/backup.sh`)
- [ ] GitHub Action CI to validate template files
- [ ] Support for multiple opencode versions
- [ ] Cross-platform (macOS support)

---

## 📄 License

MIT
