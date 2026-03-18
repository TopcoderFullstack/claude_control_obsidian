# Uninstall Obsidian + Nexus MCP

完整卸载 Nexus MCP 插件和相关配置，可选卸载 Obsidian 应用。用户的笔记数据不会被删除。

## 执行步骤

逐步执行以下操作，每步验证结果。

### 1. 定位 Vault
- 如果用户提供了参数 $ARGUMENTS，将其作为 vault 路径
- 否则运行 `find $HOME -name ".obsidian" -type d -maxdepth 5` 搜索已有 vault
- 显示搜到的 vault 列表，标注哪些有 Nexus 插件
- 让用户选择要清理的 vault

### 2. 展示操作预览
- 列出将要执行的所有操作，让用户确认后再执行
- 明确说明笔记数据不会被删除

### 3. 删除 Nexus 插件
- 删除 `<vault>/.obsidian/plugins/claudesidian-mcp/` 目录
- 验证目录已不存在

### 4. 清理社区插件注册
- 从 `<vault>/.obsidian/community-plugins.json` 中移除 `"nexus"`
- 使用 node 安全操作 JSON

### 5. 移除 Claude Code MCP 配置
- 检查 `~/.claude.json` 中所有以 `nexus-` 开头的 MCP 配置
- 逐个移除：优先用 `claude mcp remove`，失败则 fallback 到 node 直接修改 JSON
- 验证配置已清除

### 6. 卸载 Obsidian（仅当用户明确要求时）
- 询问用户是否要卸载 Obsidian 应用本身
- 如要卸载：
  - 先关闭 Obsidian 进程（`osascript -e 'quit app "Obsidian"'`，必要时 killall）
  - 删除 `/Applications/Obsidian.app`
  - 询问是否清理 `~/Library/Application Support/obsidian` 缓存
- 如不卸载，跳过此步

### 7. 最终验证
- 逐项确认：插件、社区插件注册、MCP 配置、Obsidian 应用
- 提醒用户笔记数据仍完好保存在 vault 目录
