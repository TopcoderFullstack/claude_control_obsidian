---
name: setup-obsidian
description: One-command setup for Obsidian + Nexus MCP + Excalidraw + Builder. Use when the user wants to set up or configure Obsidian integration with Claude Code.
argument-hint: "[vault_path]"
disable-model-invocation: true
allowed-tools: Bash, Read, Grep, Glob
---

# Setup Obsidian + Nexus MCP + Excalidraw

自动配置 Obsidian 及全套插件，使 Claude Code 能操控 Obsidian vault 并绘制 Excalidraw 图表。

可通过运行项目根目录的脚本完成，或逐步手动执行。

## 快捷方式：运行脚本

项目中已有完整的安装脚本，优先使用：

```bash
# 指定 vault 路径
bash ${CLAUDE_SKILL_DIR}/../../../setup-obsidian-nexus.sh $ARGUMENTS

# 或自动检测
bash ${CLAUDE_SKILL_DIR}/../../../setup-obsidian-nexus.sh

# 非交互模式
NONINTERACTIVE=1 bash ${CLAUDE_SKILL_DIR}/../../../setup-obsidian-nexus.sh $ARGUMENTS
```

脚本会自动完成以下 9 步。如果脚本不可用，按以下步骤手动执行。

## 手动步骤

### 1. 检测 Node.js
- 运行 `node --version` 确认已安装且版本 >= 16
- 记录绝对路径 `command -v node`

### 2. 检测/安装 Obsidian
- 检查 `/Applications/Obsidian.app`
- 不存在则 `brew install --cask obsidian`

### 3. 检测/创建 Vault
- 如有 `$ARGUMENTS`，用作 vault 路径
- 否则 `find $HOME -name ".obsidian" -type d -maxdepth 5` 搜索

### 4. 安装 Nexus MCP 插件
- 下载到 `<vault>/.obsidian/plugins/claudesidian-mcp/`
- 文件：manifest.json, main.js, styles.css, connector.js
- 来源：`https://github.com/ProfSynapse/claudesidian-mcp/releases/latest/download/`
- 重试 3 次，失败回滚

### 5. 安装 Excalidraw 插件
- 下载到 `<vault>/.obsidian/plugins/obsidian-excalidraw-plugin/`
- 文件：manifest.json, main.js, styles.css
- 来源：`https://github.com/zsviczian/obsidian-excalidraw-plugin/releases/latest/download/`

### 6. 启用社区插件
- `community-plugins.json` 中注册 `nexus` + `obsidian-excalidraw-plugin`
- `app.json` 中 `restricted: false`

### 7. 配置 Claude Code MCP
- `claude mcp add nexus-<vault_name> --scope user -- <node_path> <connector.js>`
- 失败则 fallback 写 `~/.claude.json`

### 8. 部署 Builder 库和 Skills
- 复制 `excalidraw-builder/` 到 vault 旁
- 复制 skills 到 `~/.claude/commands/`（兼容模式）

### 9. 验证
- 逐项检查所有组件
