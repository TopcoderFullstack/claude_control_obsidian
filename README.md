# Claude Control Obsidian

One-command setup to connect [Claude Code](https://claude.ai/claude-code) with [Obsidian](https://obsidian.md) via [Nexus MCP](https://github.com/ProfSynapse/claudesidian-mcp), with Excalidraw diagram generation and iron-rule thinking principles.

一键连接 Claude Code 与 Obsidian（通过 Nexus MCP），包含 Excalidraw 绘图能力和铁律级思考原则。

## What This Does / 功能概览

```
Claude Code (VSCode) ← MCP → Nexus plugin (Obsidian) → Vault files
                                                      → Excalidraw drawings
```

After setup, Claude Code can:
- Read, create, edit, search notes in your Obsidian vault / 读写搜索笔记
- Generate Excalidraw diagrams programmatically / 编程生成 Excalidraw 图表
- Preview diagrams via Playwright / 通过 Playwright 预览图表

## Prerequisites / 前提条件

- macOS
- Node.js >= 16 (brew / volta / nvm)

## Quick Start / 快速开始

### Install / 安装

```bash
bash setup-obsidian-nexus.sh                          # auto-detect vault
bash setup-obsidian-nexus.sh /path/to/vault           # specify vault
NONINTERACTIVE=1 bash setup-obsidian-nexus.sh /path   # non-interactive
```

### Uninstall / 卸载

```bash
bash uninstall-obsidian-nexus.sh /path/to/vault              # keep Obsidian
bash uninstall-obsidian-nexus.sh /path/to/vault --all        # remove Obsidian too
bash uninstall-obsidian-nexus.sh /path/to/vault --all --force  # skip prompts
```

### Deploy Thinking Principles / 部署思考原则

```bash
bash deploy-rules.sh            # deploy iron rules to this machine
bash deploy-rules.sh --dry-run  # preview only
```

### Claude Code Skills

```
/setup-obsidian              # install everything
/uninstall-obsidian           # remove everything
/draw <description>           # generate Excalidraw diagram
/preview-draw [filename]      # preview diagram in browser
/deploy-rules                 # deploy iron rules to this machine
```

## What the Install Script Does / 安装脚本做了什么

| Step | Action / 操作 | On Failure / 失败时 |
|------|---------------|---------------------|
| 1 | Check Node.js >= 16 / 检测 Node.js | Exit with install instructions |
| 2 | Install Obsidian via brew / 安装 Obsidian | Suggest manual download |
| 3 | Detect or create vault / 检测或创建 Vault | Prompt user |
| 4 | Download Nexus MCP plugin / 下载 Nexus 插件 | Retry 3x + rollback |
| 5 | Download Excalidraw plugin / 下载 Excalidraw 插件 | Non-critical, warn |
| 6 | Register community plugins / 注册社区插件 | - |
| 7 | Configure Claude Code MCP / 配置 MCP | Fallback: write JSON directly |
| 8 | Deploy Builder library + Skills / 部署绘图库和技能 | Non-critical, warn |
| 9 | Verify all components / 验证 | Report errors |

## Excalidraw Builder / 绘图库

Generate Excalidraw diagrams with minimal code instead of raw JSON:

用极少代码生成 Excalidraw 图表，替代手写 JSON：

```javascript
import { Diagram } from "./excalidraw-builder/index.mjs";

const d = new Diagram("System Architecture");

const ui = d.section("Frontend", "blue");
ui.rect("app", "React App", "blue");
ui.ellipse("user", "User", "yellow");

const api = d.section("Backend", "green");
api.rect("server", "API Server", "green");
api.diamond("auth", "Auth", "orange");

d.arrow("app", "server", "blue");
d.arrow("server", "auth", "orange");

writeFileSync("output.excalidraw.md", d.toObsidianMd());
```

12 color presets / 12 种预设颜色: `blue`, `green`, `red`, `orange`, `yellow`, `purple`, `teal`, `pink`, `lime`, `gray`, `dark`, `violet`

## Iron Rules / 铁律

This project includes a set of thinking principles that can be deployed to any machine's Claude Code configuration. They are marked as iron rules (铁律) — non-negotiable and loaded into every conversation.

本项目包含一套可部署到任意机器 Claude Code 配置的思考原则。标记为铁律——不可协商，每次对话自动加载。

- **Core habit / 核心习惯**: Pause before every assertion — is this verified or assumed?
- **Specific rules / 分原则**: 8 trigger-action rules derived from real mistakes
- **Deploy script**: `bash deploy-rules.sh` merges with existing config without destroying it

## File Structure / 文件结构

```
setup-obsidian-nexus.sh              # Install script / 安装脚本
uninstall-obsidian-nexus.sh          # Uninstall script / 卸载脚本
deploy-rules.sh                      # Deploy thinking principles / 部署思考原则
excalidraw-builder/                  # Diagram builder library / 绘图库
  index.mjs                          #   Entry point
  lib/colors.mjs                     #   12 color presets
  lib/elements.mjs                   #   Element factories
  lib/diagram.mjs                    #   Auto-layout Diagram class
  examples/architecture.mjs          #   Example diagram
.claude/
  CLAUDE.md                          # Core habit (project) / 核心习惯
  rules/thinking-principles.md       # Specific rules (project) / 分原则
  skills/
    setup-obsidian/SKILL.md           # /setup-obsidian
    uninstall-obsidian/SKILL.md       # /uninstall-obsidian
    draw/SKILL.md                     # /draw
    draw/api-reference.md             #   Builder API docs
    preview-draw/SKILL.md             # /preview-draw
    deploy-rules/SKILL.md             # /deploy-rules
    deploy-rules/iron-rules-claude.md #   Core habit template
    deploy-rules/iron-rules-specific.md # Specific rules template
```

## Error Handling / 容错机制

| Scenario / 场景 | How It's Handled / 处理方式 |
|-----------------|---------------------------|
| No network / 无网络 | Tests GitHub connectivity, suggests proxy |
| Download failure / 下载失败 | 3 retries per file, increasing delay |
| Incomplete download / 不完整 | File non-empty check + JSON syntax validation |
| Upgrade failure / 升级失败 | Auto-backup, rollback on failure |
| No Homebrew | Suggests install or manual download |
| No `claude` CLI | Fallback: write `~/.claude.json` directly |
| Volta/NVM paths | Uses absolute node path in MCP config |
| China mainland / 中国大陆 | `export https_proxy=http://127.0.0.1:7890` |

## Test Results / 测试结果

All tests performed on real macOS machine (darwin 24.6.0, Node.js v24.14.0 via Volta).

| Scenario / 场景 | How Tested / 测试方式 | Result / 结果 |
|-----------------|---------------------|--------------|
| Full uninstall (including Obsidian) | Real: `--all --force` | Pass |
| Full install (Obsidian not installed) | Real: brew auto-installed v1.12.4 | Pass |
| Plugin download + MCP config | Real: from clean state | Pass |
| Excalidraw plugin auto-install | Real: downloaded v2.21.0 | Pass |
| Builder library + Skills deployment | Real: 4 skills deployed | Pass |
| Excalidraw diagram generation | Real: 46 elements rendered correctly | Pass |
| Playwright preview | Real: loaded in excalidraw.com | Pass |
| GitHub unreachable | Real: network fluctuation | Correctly blocked |
| Deploy rules to clean machine | Real: created CLAUDE.md + iron-rules.md | Pass |
| Deploy rules with existing config | Real: prepended, preserved originals | Pass |

### Not Tested / 未测试

- Linux / Windows (macOS-only: `brew`, `/Applications/`)
- Node.js not installed (logic reviewed, not executed)

## License

MIT
