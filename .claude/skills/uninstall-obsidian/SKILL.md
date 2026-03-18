---
name: uninstall-obsidian
description: Clean uninstall of Nexus MCP, Excalidraw plugin, Builder library, Skills, and optionally Obsidian app. Notes are never deleted.
argument-hint: "[vault_path] [--all] [--force]"
disable-model-invocation: true
allowed-tools: Bash, Read, Grep, Glob
---

# Uninstall Obsidian + Nexus MCP + Excalidraw

完整卸载所有插件、配置和工具。用户的笔记数据不会被删除。

## 快捷方式：运行脚本

```bash
# 仅清除插件和配置（保留 Obsidian）
bash ${CLAUDE_SKILL_DIR}/../../../uninstall-obsidian-nexus.sh $ARGUMENTS

# 完全卸载（含 Obsidian）
bash ${CLAUDE_SKILL_DIR}/../../../uninstall-obsidian-nexus.sh $ARGUMENTS --all

# 跳过确认
bash ${CLAUDE_SKILL_DIR}/../../../uninstall-obsidian-nexus.sh $ARGUMENTS --all --force
```

## 手动步骤

### 1. 定位 Vault
- 使用 `$ARGUMENTS` 或自动搜索

### 2. 操作预览
- 列出所有将执行的操作，确认后执行

### 3. 删除 Nexus 插件
- `rm -rf <vault>/.obsidian/plugins/claudesidian-mcp/`

### 4. 删除 Excalidraw 插件 + Builder 库
- `rm -rf <vault>/.obsidian/plugins/obsidian-excalidraw-plugin/`
- `rm -rf <vault>/../excalidraw-builder/`

### 5. 清理社区插件注册
- 从 `community-plugins.json` 移除 `nexus` 和 `obsidian-excalidraw-plugin`

### 6. 移除 MCP 配置
- `claude mcp remove nexus-<vault_name> --scope user`
- fallback: 用 node 直接修改 `~/.claude.json`

### 7. 删除 Skills
- 删除 `~/.claude/commands/` 中的 4 个 skill 文件

### 8. 卸载 Obsidian（仅 --all）
- 关闭进程 → 删除 `/Applications/Obsidian.app` → 可选清缓存

### 9. 验证
- 逐项确认清除状态
- 提醒笔记数据完好
