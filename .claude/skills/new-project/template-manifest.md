# 模版文件清单 / Template Manifest

标记为 `模版` 的文件会被复制到新项目。标记为 `项目专属` 的不会复制。

## 模版文件（复制）

```
CLAUDE.md
.gitignore
.claude/settings.json
.claude/rules/thinking-principles.md
.claude/skills/deploy-rules/SKILL.md
.claude/skills/deploy-rules/iron-rules-claude.md
.claude/skills/deploy-rules/iron-rules-specific.md
.claude/skills/draw/SKILL.md
.claude/skills/draw/api-reference.md
.claude/skills/new-project/SKILL.md
.claude/skills/new-project/template-manifest.md
excalidraw-builder/index.mjs
excalidraw-builder/lib/colors.mjs
excalidraw-builder/lib/elements.mjs
excalidraw-builder/lib/diagram.mjs
excalidraw-builder/examples/architecture.mjs
deploy-rules.sh
```

## 项目专属文件（不复制）

```
README.md
setup-obsidian-nexus.sh
uninstall-obsidian-nexus.sh
.claude/skills/setup-obsidian/
.claude/skills/uninstall-obsidian/
.claude/skills/preview-draw/
.claude/settings.local.json
```
