# Claude Control Obsidian

One-command setup to connect [Claude Code](https://claude.ai/claude-code) with [Obsidian](https://obsidian.md) via [Nexus MCP](https://github.com/ProfSynapse/claudesidian-mcp). Also provides one-command uninstall.

让 Claude Code 通过 MCP 协议操控 Obsidian，一键安装，一键卸载。

## What This Does

This project automates the full setup chain:

```
Obsidian (app) → Nexus plugin (MCP server) → Claude Code (MCP client)
```

After setup, Claude Code can read, create, edit, search, and organize notes in your Obsidian vault.

## Prerequisites

- macOS
- Node.js >= 16 (brew / volta / nvm all supported)
- Claude Code (for Skill usage; scripts work without it)

## Quick Start

### Install

```bash
# Auto-detect existing vault
bash setup-obsidian-nexus.sh

# Specify vault path
bash setup-obsidian-nexus.sh /path/to/your/vault

# Non-interactive mode (for automation)
NONINTERACTIVE=1 bash setup-obsidian-nexus.sh /path/to/your/vault
```

### Uninstall

```bash
# Remove plugin and config only (keep Obsidian app)
bash uninstall-obsidian-nexus.sh /path/to/your/vault

# Full uninstall (including Obsidian app)
bash uninstall-obsidian-nexus.sh /path/to/your/vault --all

# Skip all confirmation prompts
bash uninstall-obsidian-nexus.sh /path/to/your/vault --all --force
```

### Claude Code Skills

If you copy the `commands/` folder to `~/.claude/commands/`, you get:

```
/setup-obsidian              # Install
/setup-obsidian /path/vault  # Install with specific vault
/uninstall-obsidian          # Uninstall
```

## What the Install Script Does

| Step | Action | On Failure |
|------|--------|------------|
| 1 | Check Node.js installed and >= 16 | Exit with install instructions |
| 2 | Install Obsidian via `brew install --cask obsidian` if missing | Suggest manual download |
| 3 | Detect existing vaults or create new one | Prompt user for path |
| 4 | Download Nexus plugin (4 files) from GitHub | Retry 3x with backoff + rollback |
| 5 | Register nexus in community plugins, disable restricted mode | - |
| 6 | Configure Claude Code MCP via `claude mcp add` | Fallback: write `~/.claude.json` directly |
| 7 | Verify all components | Report errors with fix suggestions |

## What the Uninstall Script Does

| Step | Action |
|------|--------|
| 1 | Locate vault (specified or auto-detect) |
| 2 | Preview all operations, ask for confirmation |
| 3 | Delete Nexus plugin directory |
| 4 | Remove nexus from community plugin list |
| 5 | Remove all `nexus-*` MCP entries from Claude Code config |
| 6 | Uninstall Obsidian app (only with `--all`, closes process first) |
| 7 | Verify everything is cleaned up |

**Your notes are never deleted.** Only the plugin, config, and optionally the app are removed.

## After Running the Install Script

The script handles everything it can automate. You still need to manually:

1. Open Obsidian → select the vault used by the script
2. Press `Cmd + ,` → Community Plugins → confirm Nexus is enabled
3. Back in VSCode → `Cmd + Shift + P` → `Developer: Reload Window`

## Error Handling

| Scenario | How It's Handled |
|----------|-----------------|
| No network | Tests GitHub connectivity first, suggests proxy settings |
| Download failure | 3 retries per file, increasing delay (2s/4s/6s) |
| Incomplete download | Validates files are non-empty + JSON syntax check |
| Upgrade failure | Auto-backup before upgrade, rollback on failure |
| No Homebrew | Suggests installing Homebrew or manual Obsidian download |
| No `claude` CLI | Falls back to directly writing `~/.claude.json` |
| Volta/NVM paths | Uses absolute node path in MCP config |

### China Mainland Users

If GitHub downloads fail, set a proxy:

```bash
export https_proxy=http://127.0.0.1:7890
bash setup-obsidian-nexus.sh /path/to/vault
```

## File Structure

```
setup-obsidian-nexus.sh       # Install script
uninstall-obsidian-nexus.sh   # Uninstall script
commands/
  setup-obsidian.md           # Claude Code install skill
  uninstall-obsidian.md       # Claude Code uninstall skill
```

## Test Results

All tests were performed on a real macOS machine (darwin 24.6.0, Node.js v24.14.0 via Volta).

| Scenario | How Tested | Result |
|----------|-----------|--------|
| Full uninstall (including Obsidian app) | Real execution with `--all --force` | Pass |
| Full install (Obsidian not installed) | Real execution, brew auto-installed Obsidian v1.12.4 | Pass |
| Plugin download + verification + MCP config | Real execution from clean state | Pass |
| Auto-create vault when none exists | Real execution | Pass |
| Permission denied on vault path | Real execution | Correctly reports error |
| GitHub unreachable | Triggered naturally during test (network fluctuation) | Correctly blocked and showed fix suggestions |

### What Was NOT Tested

- Linux / Windows (scripts are macOS-only, `brew` and `/Applications/` are hardcoded)
- Node.js not installed (script exits with install instructions — logic reviewed, not executed)

## How It Works (Technical Details)

The Nexus plugin runs inside Obsidian and exposes MCP tools. Claude Code connects to it via a `connector.js` bridge file (stdio mode):

```
Claude Code → node connector.js → Nexus plugin (inside Obsidian) → Vault files
```

The MCP config added to `~/.claude.json`:

```json
{
  "mcpServers": {
    "nexus-<vault_name>": {
      "command": "/absolute/path/to/node",
      "args": ["/path/to/vault/.obsidian/plugins/claudesidian-mcp/connector.js"]
    }
  }
}
```

Available MCP tool categories after setup:
- **contentManager**: read, write, update notes
- **storageManager**: list, move, copy, archive files
- **searchManager**: content search, directory search, memory search
- **taskManager**: projects and tasks
- **memoryManager**: workspaces, states, workflows
- **canvasManager**: Obsidian canvas operations
- **promptManager**: prompt templates

## License

MIT
