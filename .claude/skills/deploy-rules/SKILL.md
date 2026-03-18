---
name: deploy-rules
description: Deploy iron-rule thinking principles to any machine's Claude Code configuration. Merges with existing rules without destroying them. Use when setting up a new machine or syncing principles.
description-zh: 将铁律级思考原则部署到任意机器的 Claude Code 配置中。与已有规则合并但不破坏它们。用于新机器初始化或原则同步。
argument-hint: "[--dry-run]"
disable-model-invocation: true
allowed-tools: Bash, Read, Write, Edit, Grep, Glob
---

# Deploy Iron-Rule Thinking Principles / 部署铁律级思考原则

Deploy the core thinking principles to the target machine's `~/.claude/` configuration. These principles are marked as **iron rules (铁律)** — they take absolute precedence over all other rules.

将核心思考原则部署到目标机器的 `~/.claude/` 配置。这些原则标记为**铁律**——绝对优先于所有其他规则。

## What gets deployed / 部署内容

1. **Core Habit / 核心习惯** → `~/.claude/CLAUDE.md` (prepended as first section, existing content preserved below)
2. **Iron Rules / 铁律** → `~/.claude/rules/iron-rules.md` (our principles, standalone file)
3. **Existing rules** → organized but never deleted or modified

## Execution Steps / 执行步骤

If `$ARGUMENTS` contains `--dry-run`, only show what would change without writing anything.
如果参数包含 `--dry-run`，只展示将要变更的内容，不写入任何文件。

### Step 1: Audit existing configuration / 审计现有配置

Read and report:
- `~/.claude/CLAUDE.md` — does it exist? what content?
- `~/.claude/rules/` — what files exist? list each with a summary
- Report findings to the user before proceeding

### Step 2: Deploy Core Habit to CLAUDE.md / 部署核心习惯

The iron rule header must be the FIRST section in `~/.claude/CLAUDE.md`.

**Iron rule content** (copy exactly from [iron-rules-claude.md](iron-rules-claude.md)):

- If `~/.claude/CLAUDE.md` does not exist → create it with iron rule content only
- If it exists and already has our iron rule header (`# Iron Rules / 铁律`) → update the iron rule section in place, preserve everything else
- If it exists without our header → prepend iron rule section, then a separator `---`, then all original content unchanged

### Step 3: Deploy specific principles / 部署分原则

Write [iron-rules-specific.md](iron-rules-specific.md) to `~/.claude/rules/iron-rules.md`.

- If `~/.claude/rules/iron-rules.md` already exists → overwrite (it's ours)
- If `~/.claude/rules/` doesn't exist → create the directory first

### Step 4: Organize existing rules / 整理现有规则

For any OTHER files in `~/.claude/rules/` (not `iron-rules.md`):
- Read each file
- Categorize: is it a project convention? coding style? workflow? personal preference?
- If any existing rule CONFLICTS with an iron rule → warn the user, suggest resolution
- Do NOT delete or modify other rule files — only report

### Step 5: Verify / 验证

- Read `~/.claude/CLAUDE.md` and confirm iron rules are at the top
- Read `~/.claude/rules/iron-rules.md` and confirm content is correct
- List all rules files with status
- Report complete
