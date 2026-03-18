# Setup Obsidian + Nexus MCP

自动配置 Obsidian 和 Nexus MCP 插件，使 Claude Code 能操控 Obsidian vault。

## 执行步骤

请按以下步骤自动完成配置。每一步都要验证结果，任何一步失败则给出详细修复建议并停止。

### 1. 检测 Node.js
- 运行 `node --version` 确认 Node.js 已安装且版本 >= 16
- 如未安装，告知用户安装方式（brew/volta/nvm）并停止
- 记录 node 的绝对路径 `command -v node`，后续配置 MCP 时使用

### 2. 检测/安装 Obsidian
- 检查 `/Applications/Obsidian.app` 是否存在
- 如不存在且有 brew，运行 `brew install --cask obsidian`
- 如 brew 安装失败，提示手动下载 https://obsidian.md
- 安装后再次验证 `/Applications/Obsidian.app` 存在

### 3. 检测/创建 Vault
- 如果用户提供了参数 $ARGUMENTS，将其作为 vault 路径
- 否则运行 `find $HOME -name ".obsidian" -type d -maxdepth 5` 搜索已有 vault（限时 30s）
- 如果找到多个，列出让用户选择
- 如果没找到，询问用户路径，默认 `~/Documents/ObsidianVault`
- 创建 vault 时确保 `mkdir -p <path>/.obsidian` 成功

### 4. 下载安装 Nexus 插件（含容错）
- 目标目录: `<vault>/.obsidian/plugins/claudesidian-mcp/`
- 如插件已存在，询问是否重新下载；如重新下载，先备份旧版本
- **网络检测**: 先测试 `curl -fsSL --connect-timeout 10 https://github.com`，失败则提示代理/VPN
- **下载文件**: 从 `https://github.com/ProfSynapse/claudesidian-mcp/releases/latest/download/` 下载：
  - manifest.json, main.js, styles.css, connector.js
- **重试机制**: 每个文件最多重试 3 次，间隔递增（2s, 4s, 6s），curl 超时 30s
- **完整性验证**: 确认所有文件存在且非空，用 `node -e "JSON.parse(...)"` 验证 manifest.json 是合法 JSON
- **失败回滚**: 如下载失败，清理不完整文件，恢复备份（如有）
- **错误提示**: 给出代理设置和手动下载链接

### 5. 启用社区插件
- 确保 `<vault>/.obsidian/community-plugins.json` 存在且包含 `"nexus"`
- 使用 node 安全操作 JSON（避免 sed 处理 JSON 的边界问题）
- 确保 `<vault>/.obsidian/app.json` 中 `restricted` 为 `false`
- 创建 `data.json` 如不存在

### 6. 配置 Claude Code MCP（含 fallback）
- 获取 node 绝对路径（解决 volta/nvm 等 PATH 问题）
- 运行 `claude mcp remove nexus-<vault_name> --scope user`（忽略错误）
- 运行 `claude mcp add nexus-<vault_name> --scope user -- <node_path> <connector_path>`
- 用 `node -c <connector.js>` 先验证 JS 语法
- 如 `claude mcp add` 失败，fallback 到直接用 node 修改 `~/.claude.json`
- 如全部失败，输出手动配置的 JSON 供用户复制

### 7. 最终验证
- 逐项检查: Node.js、Obsidian、Vault、插件文件（4个）、社区插件注册、MCP 配置
- 统计错误数，0 错误则显示成功和后续步骤
- 有错误则显示具体修复建议
- 提示用户打开 Obsidian 启用 Nexus 并 Reload VSCode
