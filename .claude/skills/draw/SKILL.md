---
name: draw
description: Generate Excalidraw diagrams in Obsidian vault using the excalidraw-builder library. Use when the user wants to create flowcharts, architecture diagrams, or any visual diagram.
argument-hint: "<description of the diagram to draw>"
disable-model-invocation: false
allowed-tools: Bash, Read, Write, Grep, Glob
---

# Draw Excalidraw Diagram

根据用户描述，使用 excalidraw-builder 库生成 Excalidraw 图表并写入 Obsidian vault。

## Builder 库 API

Builder 库位于项目的 `excalidraw-builder/` 目录。核心 API 参见 [api-reference.md](api-reference.md)。

## 执行步骤

### 1. 确认环境
- 搜索 vault: `find $HOME -name ".obsidian" -type d -maxdepth 5`
- 确认 Excalidraw 插件存在: `<vault>/.obsidian/plugins/obsidian-excalidraw-plugin/main.js`
- 如不存在，提示 `/setup-obsidian`

### 2. 生成图表
- 根据用户的描述 `$ARGUMENTS`，编写一个使用 builder API 的 Node.js 脚本
- 运行脚本输出到 `<vault>/Excalidraw/<图表名称>.excalidraw.md`

### 3. 确认结果
- 告知用户文件路径
- 提示可用 `/preview-draw` 预览

## 颜色名

blue, green, red, orange, yellow, purple, teal, pink, lime, gray, dark, violet
