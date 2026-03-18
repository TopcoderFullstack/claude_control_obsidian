---
name: new-project
description: 从当前模版项目派生一个新的独立 GitHub 仓库，继承铁律、绘图库、通用 skills，但不包含项目专属内容。
description-en: Scaffold a new independent GitHub repo from the template layer of this project. Inherits iron rules, builder library, and universal skills.
argument-hint: "<项目名> [描述]"
disable-model-invocation: true
allowed-tools: Bash, Read, Write, Grep, Glob
---

# 从模版创建新项目 / New Project from Template

根据 `$ARGUMENTS` 创建新项目。第一个参数为项目名（必填），后续为描述（可选）。

示例：`/new-project my-api-server "Express 后端 API"`

## 执行步骤

### 1. 解析参数

- 项目名：`$ARGUMENTS` 的第一个词（`$0`）
- 描述：`$ARGUMENTS` 中项目名之后的内容
- 如果未提供项目名，提示用户输入

### 2. 确定路径

- 模版目录：当前项目根目录（`${CLAUDE_SKILL_DIR}/../../..`）
- 新项目目录：模版目录的同级，即 `<模版父目录>/<项目名>`
- 如果目标目录已存在，警告并停止

### 3. 按清单复制模版文件

参照 [template-manifest.md](template-manifest.md) 中的文件清单，逐项复制。

**只复制清单中标记为"模版"的文件，不复制标记为"项目专属"的文件。**

复制完成后验证所有模版文件都存在。

### 4. 生成 README.md

为新项目生成一个基础 README：

```markdown
# <项目名>

<描述>

## 继承的能力

- 铁律级思考原则（`.claude/rules/`）
- Excalidraw 绘图库（`excalidraw-builder/`）
- Claude Code Skills：`/draw`、`/deploy-rules`、`/new-project`

## 快速开始

1. 用 Claude Code 打开本项目
2. 所有铁律和 skills 自动生效
3. 使用 `/draw` 生成图表
4. 使用 `/new-project` 继续派生新项目
```

### 5. 初始化 Git + 创建 GitHub 仓库

```bash
cd <新项目目录>
git init -b main
git add -A
git commit -m "从 claude_control_obsidian 模版初始化"
gh repo create <项目名> --public --description "<描述>" --source . --push
```

### 6. 报告结果

- 输出新项目路径
- 输出 GitHub 仓库 URL
- 提示可用 `code <路径>` 在 VSCode 中打开
