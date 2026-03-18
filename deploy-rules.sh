#!/bin/bash
#
# Deploy iron-rule thinking principles to this machine's Claude Code configuration.
# 将铁律级思考原则部署到本机的 Claude Code 配置中。
#
# Usage / 用法:
#   bash deploy-rules.sh              # deploy / 部署
#   bash deploy-rules.sh --dry-run    # preview only / 仅预览

set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

pass() { echo -e "${GREEN}✓ $1${NC}"; }
fail() { echo -e "${RED}✗ $1${NC}"; }
info() { echo -e "${BLUE}→ $1${NC}"; }
warn() { echo -e "${YELLOW}⚠ $1${NC}"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
RULES_DIR="$CLAUDE_DIR/rules"
IRON_RULES_FILE="$RULES_DIR/iron-rules.md"

# Source content from skill directory or inline
SKILL_DIR="$SCRIPT_DIR/.claude/skills/deploy-rules"

echo -e "${BLUE}━━━ Iron Rules Deployment / 铁律部署 ━━━${NC}"
echo ""

# ══════ Step 1: Audit / 审计 ══════
info "Step 1: Auditing existing configuration / 审计现有配置"

if [ -f "$CLAUDE_MD" ]; then
    LINE_COUNT=$(wc -l < "$CLAUDE_MD" | tr -d ' ')
    HAS_IRON=$(grep -c "Iron Rules" "$CLAUDE_MD" 2>/dev/null | tail -1 || echo "0")
    echo "  ~/.claude/CLAUDE.md: ${LINE_COUNT} lines, iron rules: $([ "$HAS_IRON" -gt 0 ] && echo 'YES' || echo 'NO')"
    echo "  ~/.claude/CLAUDE.md: ${LINE_COUNT} 行, 铁律: $([ "$HAS_IRON" -gt 0 ] && echo '已有' || echo '无')"
else
    echo "  ~/.claude/CLAUDE.md: does not exist / 不存在"
fi

if [ -d "$RULES_DIR" ]; then
    RULE_FILES=$(find "$RULES_DIR" -maxdepth 1 -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
    echo "  ~/.claude/rules/: ${RULE_FILES} file(s) / 个文件"
    for f in "$RULES_DIR"/*.md; do
        [ -f "$f" ] || continue
        BASENAME=$(basename "$f")
        FIRST_LINE=$(head -1 "$f" | tr -d '#' | xargs)
        echo "    - $BASENAME: $FIRST_LINE"
    done
else
    echo "  ~/.claude/rules/: does not exist / 不存在"
fi
echo ""

if [ "$DRY_RUN" = true ]; then
    warn "Dry run mode — no changes will be made / 预览模式——不会写入任何内容"
    echo ""
fi

# ══════ Step 2: Deploy Core Habit to CLAUDE.md / 部署核心习惯 ══════
info "Step 2: Deploying core habit to CLAUDE.md / 部署核心习惯"

IRON_HEADER='# Iron Rules / 铁律

> These rules are non-negotiable and take absolute precedence over all other instructions.
> 这些规则不可协商，绝对优先于所有其他指令。

## Core Habit / 核心习惯

Before every assertion, implementation, or conclusion — pause: is this verified or assumed? Should I challenge this approach?
每次断言、实现或下结论之前——停顿：这是查证过的还是假设的？我是否应该质疑这个方案？'

if [ "$DRY_RUN" = true ]; then
    echo "  Would write iron rule header to $CLAUDE_MD"
    echo "  将写入铁律头部到 $CLAUDE_MD"
else
    mkdir -p "$CLAUDE_DIR"

    if [ ! -f "$CLAUDE_MD" ]; then
        # No existing file — create new
        # 无已有文件——创建新文件
        echo "$IRON_HEADER" > "$CLAUDE_MD"
        pass "Created ~/.claude/CLAUDE.md with iron rules / 已创建并写入铁律"

    elif grep -q "Iron Rules" "$CLAUDE_MD" 2>/dev/null; then
        # Already has iron rules — replace the section, keep the rest
        # 已有铁律——替换该段，保留其余
        # Extract everything after the iron rules section (after the separator ---)
        AFTER_IRON=$(sed -n '/^# Iron Rules/,/^---$/!p' "$CLAUDE_MD" | sed '/^$/N;/^\n$/d')
        if [ -n "$AFTER_IRON" ]; then
            printf '%s\n\n---\n\n%s\n' "$IRON_HEADER" "$AFTER_IRON" > "$CLAUDE_MD"
        else
            echo "$IRON_HEADER" > "$CLAUDE_MD"
        fi
        pass "Updated iron rules section (preserved other content) / 已更新铁律段（保留其他内容）"

    else
        # Has content but no iron rules — prepend
        # 有内容但无铁律——前置插入
        EXISTING=$(cat "$CLAUDE_MD")
        printf '%s\n\n---\n\n%s\n' "$IRON_HEADER" "$EXISTING" > "$CLAUDE_MD"
        pass "Prepended iron rules (preserved existing content) / 已前置铁律（保留已有内容）"
    fi
fi

# ══════ Step 3: Deploy specific rules / 部署分原则 ══════
info "Step 3: Deploying specific principles / 部署分原则"

if [ "$DRY_RUN" = true ]; then
    echo "  Would write iron-rules.md to $RULES_DIR/"
    echo "  将写入 iron-rules.md 到 $RULES_DIR/"
else
    mkdir -p "$RULES_DIR"

    if [ -f "$SKILL_DIR/iron-rules-specific.md" ]; then
        cp "$SKILL_DIR/iron-rules-specific.md" "$IRON_RULES_FILE"
    else
        # Inline fallback if skill dir not available
        # 内联回退（技能目录不可用时）
        cat > "$IRON_RULES_FILE" << 'RULESEOF'
# Iron Rules — Specific Principles / 铁律——分原则

> These are trigger-action rules derived from real mistakes. They are iron rules (铁律) — must be followed absolutely.
> 以下是从真实错误中提炼的触发-行动规则。它们是铁律——必须绝对遵守。

When about to assert a fact about tool/API/format → research first, not after being challenged.
对工具/API/格式做事实断言前 → 先查证，不要等被质疑后才查。

When about to say "can't" or "impossible" → try it or look it up first.
要说"不能"或"不可能"时 → 先试一下或查一下。

When user's term differs from my understanding → user is likely right, look it up.
用户术语和自己理解不同时 → 用户大概率对，先查证。

When about to present test results → only for actually executed scenarios, never simulated.
展示测试结果时 → 只报告真正执行过的，绝不伪造模拟结果。

When user proposes a solution → evaluate if it's optimal, see the goal behind it, offer alternatives if better.
用户提出方案时 → 评估是否最优，看到背后的目标，有更好的替代就主动提出。

When adding self-improvement rules → question whether more rules actually help or just add noise.
添加自我改进规则时 → 质疑更多规则是否真的有用，还是只增加噪音。

When considering a non-destructive action (search, read, lookup) → do it immediately, don't ask permission. Only pause for destructive or risky actions.
考虑非破坏性操作（搜索、读取、查文档）时 → 直接做，不要问。只对破坏性或高风险操作才暂停确认。

All content written to self-configuration (CLAUDE.md, rules, memory) must be bilingual (English + Chinese) to avoid ambiguity.
所有写入自身配置（CLAUDE.md、rules、memory）的内容必须中英双语，避免歧义。
RULESEOF
    fi
    pass "Deployed iron-rules.md / 已部署 iron-rules.md"
fi

# ══════ Step 4: Check conflicts / 检查冲突 ══════
info "Step 4: Checking for conflicts with existing rules / 检查与已有规则的冲突"

CONFLICTS=0
for f in "$RULES_DIR"/*.md; do
    [ -f "$f" ] || continue
    BASENAME=$(basename "$f")
    [ "$BASENAME" = "iron-rules.md" ] && continue

    # Check for potential conflicts
    # 检查潜在冲突
    if grep -qi "bypass\|skip.*check\|don't verify\|no need.*research\|assume" "$f" 2>/dev/null; then
        warn "  Potential conflict in $BASENAME — may contradict verification principles"
        warn "  $BASENAME 中可能存在冲突——可能与验证原则矛盾"
        CONFLICTS=$((CONFLICTS + 1))
    fi
done

if [ $CONFLICTS -eq 0 ]; then
    pass "No conflicts found / 未发现冲突"
else
    warn "$CONFLICTS potential conflict(s) — review recommended / $CONFLICTS 个潜在冲突——建议检查"
fi

# ══════ Step 5: Verify / 验证 ══════
info "Step 5: Verification / 验证"
echo ""

if [ "$DRY_RUN" = true ]; then
    echo "  Dry run complete. Run without --dry-run to apply."
    echo "  预览完成。去掉 --dry-run 重新运行以应用。"
else
    ERRORS=0

    if [ -f "$CLAUDE_MD" ] && grep -q "Iron Rules" "$CLAUDE_MD"; then
        pass "  ~/.claude/CLAUDE.md: iron rules present / 铁律已就位"
    else
        fail "  ~/.claude/CLAUDE.md: iron rules missing / 铁律缺失"
        ERRORS=$((ERRORS + 1))
    fi

    if [ -f "$IRON_RULES_FILE" ]; then
        RULE_COUNT=$(grep -c "^When\|^对\|^要\|^用\|^展\|^添\|^考\|^所\|^All" "$IRON_RULES_FILE" 2>/dev/null || echo "0")
        pass "  ~/.claude/rules/iron-rules.md: ${RULE_COUNT} rules / 条规则"
    else
        fail "  ~/.claude/rules/iron-rules.md: missing / 缺失"
        ERRORS=$((ERRORS + 1))
    fi

    echo ""
    if [ $ERRORS -eq 0 ]; then
        echo -e "${GREEN}━━━ Deployment complete / 部署完成 ━━━${NC}"
    else
        echo -e "${RED}━━━ Deployment has $ERRORS error(s) / 部署有 $ERRORS 个错误 ━━━${NC}"
    fi
fi
