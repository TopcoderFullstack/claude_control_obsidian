#!/bin/bash
#
# Obsidian + Nexus MCP 完整卸载脚本
# 支持选择性卸载：仅清除插件/配置，或连 Obsidian 一起卸载
#
# 用法：
#   bash uninstall-obsidian-nexus.sh [vault_path] [--all] [--force]
#
# 选项：
#   vault_path   指定 vault 路径，不指定则自动检测
#   --all        同时卸载 Obsidian 应用（默认保留）
#   --force      跳过所有确认提示

set -euo pipefail

# ======== 解析参数 ========
VAULT_PATH=""
UNINSTALL_OBSIDIAN=false
FORCE=false

for arg in "$@"; do
    case "$arg" in
        --all)    UNINSTALL_OBSIDIAN=true ;;
        --force)  FORCE=true ;;
        -*)       echo "未知选项: $arg"; exit 1 ;;
        *)        VAULT_PATH="$arg" ;;
    esac
done

# ======== 颜色输出 ========
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

pass() { echo -e "${GREEN}✓ $1${NC}"; }
fail() { echo -e "${RED}✗ $1${NC}"; }
info() { echo -e "${BLUE}→ $1${NC}"; }
warn() { echo -e "${YELLOW}⚠ $1${NC}"; }
skip() { echo -e "${YELLOW}- $1${NC}"; }

STEP=0
step() { STEP=$((STEP + 1)); echo -e "\n${BLUE}━━━ Step $STEP: $1 ━━━${NC}"; }

# 确认函数
confirm() {
    local prompt="$1"
    if [ "$FORCE" = true ]; then
        return 0
    fi
    echo -n -e "${YELLOW}$prompt [y/N]: ${NC}"
    read -r answer
    [[ "$answer" =~ ^[yY]$ ]]
}

# ======== Step 1: 检测 Vault ========
step "定位 Obsidian Vault"

if [ -n "$VAULT_PATH" ]; then
    if [ -d "$VAULT_PATH/.obsidian" ]; then
        pass "指定的 Vault: $VAULT_PATH"
    else
        fail "$VAULT_PATH 不是有效的 Obsidian Vault"
        exit 1
    fi
else
    info "正在搜索已有 Vault..."
    FOUND_VAULTS=()
    while IFS= read -r -d '' vault; do
        FOUND_VAULTS+=("$(dirname "$vault")")
    done < <(find "$HOME" -name ".obsidian" -type d -maxdepth 5 -print0 2>/dev/null || true)

    if [ ${#FOUND_VAULTS[@]} -eq 0 ]; then
        warn "未检测到任何 Vault"
        VAULT_PATH=""
    elif [ ${#FOUND_VAULTS[@]} -eq 1 ]; then
        VAULT_PATH="${FOUND_VAULTS[0]}"
        pass "自动选择唯一 Vault: $VAULT_PATH"
    else
        echo "  检测到以下 Vault:"
        for i in "${!FOUND_VAULTS[@]}"; do
            # 检查哪些有 Nexus 插件
            HAS_NEXUS=""
            if [ -d "${FOUND_VAULTS[$i]}/.obsidian/plugins/claudesidian-mcp" ]; then
                HAS_NEXUS=" (有 Nexus)"
            fi
            echo "    [$((i+1))] ${FOUND_VAULTS[$i]}${HAS_NEXUS}"
        done
        echo -n "  请选择 Vault 编号 (1-${#FOUND_VAULTS[@]}): "
        read -r choice
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#FOUND_VAULTS[@]} ]; then
            VAULT_PATH="${FOUND_VAULTS[$((choice-1))]}"
            pass "已选择: $VAULT_PATH"
        else
            fail "无效选择"
            exit 1
        fi
    fi
fi

# ======== 展示将要执行的操作 ========
echo ""
echo -e "${YELLOW}━━━ 将要执行以下卸载操作 ━━━${NC}"
echo ""

if [ -n "$VAULT_PATH" ]; then
    PLUGIN_DIR="$VAULT_PATH/.obsidian/plugins/claudesidian-mcp"
    EXCALIDRAW_DIR="$VAULT_PATH/.obsidian/plugins/obsidian-excalidraw-plugin"
    BUILDER_DIR="$VAULT_PATH/../excalidraw-builder"
    VAULT_NAME=$(basename "$VAULT_PATH" | tr ' ' '_' | tr -cd '[:alnum:]_-')
    MCP_SERVER_NAME="nexus-${VAULT_NAME}"

    [ -d "$PLUGIN_DIR" ] && echo "  1. 删除 Nexus 插件: $PLUGIN_DIR" || echo "  1. Nexus 插件（不存在，跳过）"
    [ -d "$EXCALIDRAW_DIR" ] && echo "  2. 删除 Excalidraw 插件: $EXCALIDRAW_DIR" || echo "  2. Excalidraw 插件（不存在，跳过）"
    echo "  3. 从社区插件列表移除 nexus + excalidraw 注册"
    [ -d "$BUILDER_DIR" ] && echo "  4. 删除 Builder 库: $BUILDER_DIR" || echo "  4. Builder 库（不存在，跳过）"
else
    echo "  1-4. 未指定 Vault，跳过插件清理"
    MCP_SERVER_NAME=""
    EXCALIDRAW_DIR=""
    BUILDER_DIR=""
fi

# 检测所有 MCP 配置中的 nexus 条目
CLAUDE_CONFIG="$HOME/.claude.json"
if [ -f "$CLAUDE_CONFIG" ] && command -v node &>/dev/null; then
    MCP_NAMES=$(node -e "
        const cfg = JSON.parse(require('fs').readFileSync('$CLAUDE_CONFIG','utf8'));
        const servers = cfg.mcpServers || {};
        Object.keys(servers).filter(k => k.startsWith('nexus-')).forEach(k => console.log(k));
    " 2>/dev/null || true)
    if [ -n "$MCP_NAMES" ]; then
        echo "  5. 移除 Claude Code MCP 配置: $MCP_NAMES"
    else
        echo "  5. Claude Code MCP 配置（无 nexus 条目，跳过）"
    fi
else
    echo "  5. Claude Code MCP 配置（无法检测）"
    MCP_NAMES=""
fi

echo "  6. 删除 Claude Code Skills (draw, preview-draw, setup, uninstall)"

if [ "$UNINSTALL_OBSIDIAN" = true ]; then
    echo -e "  7. ${RED}卸载 Obsidian 应用${NC}"
else
    echo "  7. 保留 Obsidian 应用（使用 --all 可卸载）"
fi

echo ""
warn "注意: Vault 中的笔记数据不会被删除，只清除插件和配置"
echo ""

if ! confirm "确认执行以上操作?"; then
    info "已取消"
    exit 0
fi

# ======== Step 2: 删除 Nexus 插件 ========
step "删除 Nexus 插件"

if [ -n "$VAULT_PATH" ] && [ -d "$PLUGIN_DIR" ]; then
    rm -rf "$PLUGIN_DIR"
    [ ! -d "$PLUGIN_DIR" ] && pass "已删除: $PLUGIN_DIR" || fail "无法删除: $PLUGIN_DIR"
else
    skip "Nexus 插件不存在，跳过"
fi

# ======== Step 3: 删除 Excalidraw 插件 + Builder 库 ========
step "删除 Excalidraw 插件和 Builder 库"

if [ -n "$EXCALIDRAW_DIR" ] && [ -d "$EXCALIDRAW_DIR" ]; then
    rm -rf "$EXCALIDRAW_DIR"
    [ ! -d "$EXCALIDRAW_DIR" ] && pass "已删除 Excalidraw 插件" || fail "无法删除 Excalidraw 插件"
else
    skip "Excalidraw 插件不存在，跳过"
fi

if [ -n "$BUILDER_DIR" ] && [ -d "$BUILDER_DIR" ]; then
    rm -rf "$BUILDER_DIR"
    [ ! -d "$BUILDER_DIR" ] && pass "已删除 Builder 库" || fail "无法删除 Builder 库"
else
    skip "Builder 库不存在，跳过"
fi

# ======== Step 4: 从社区插件列表移除 ========
step "清理社区插件注册"

if [ -n "$VAULT_PATH" ]; then
    COMMUNITY_FILE="$VAULT_PATH/.obsidian/community-plugins.json"
    if [ -f "$COMMUNITY_FILE" ] && (grep -q '"nexus"' "$COMMUNITY_FILE" || grep -q '"obsidian-excalidraw-plugin"' "$COMMUNITY_FILE"); then
        if command -v node &>/dev/null; then
            node -e "
                const fs = require('fs');
                const f = '$COMMUNITY_FILE';
                const d = JSON.parse(fs.readFileSync(f, 'utf8'));
                const filtered = d.filter(p => p !== 'nexus' && p !== 'obsidian-excalidraw-plugin');
                fs.writeFileSync(f, JSON.stringify(filtered));
            " 2>/dev/null
            pass "已从社区插件列表移除 nexus + excalidraw"
        else
            sed -i '' 's/,"nexus"//;s/"nexus",//;s/"nexus"//;s/,"obsidian-excalidraw-plugin"//;s/"obsidian-excalidraw-plugin",//;s/"obsidian-excalidraw-plugin"//' "$COMMUNITY_FILE" 2>/dev/null
            pass "已从社区插件列表移除 (sed)"
        fi
    else
        skip "nexus 不在社区插件列表中"
    fi
else
    skip "未指定 Vault，跳过"
fi

# ======== Step 4: 移除 Claude Code MCP 配置 ========
step "移除 Claude Code MCP 配置"

if [ -n "$MCP_NAMES" ]; then
    for name in $MCP_NAMES; do
        if command -v claude &>/dev/null; then
            if claude mcp remove "$name" --scope user 2>/dev/null; then
                pass "已移除 MCP 配置: $name"
            else
                warn "claude mcp remove $name 失败，尝试手动清理..."
                # fallback: 直接用 node 修改配置
                if node -e "
                    const fs = require('fs');
                    const f = '$CLAUDE_CONFIG';
                    const cfg = JSON.parse(fs.readFileSync(f, 'utf8'));
                    if (cfg.mcpServers && cfg.mcpServers['$name']) {
                        delete cfg.mcpServers['$name'];
                        fs.writeFileSync(f, JSON.stringify(cfg, null, 2));
                    }
                " 2>/dev/null; then
                    pass "已手动移除 MCP 配置: $name"
                else
                    fail "无法移除 MCP 配置: $name"
                    echo "  请手动编辑 $CLAUDE_CONFIG 删除 \"$name\" 条目"
                fi
            fi
        else
            # 无 claude CLI，直接用 node
            if node -e "
                const fs = require('fs');
                const f = '$CLAUDE_CONFIG';
                const cfg = JSON.parse(fs.readFileSync(f, 'utf8'));
                if (cfg.mcpServers && cfg.mcpServers['$name']) {
                    delete cfg.mcpServers['$name'];
                    fs.writeFileSync(f, JSON.stringify(cfg, null, 2));
                }
            " 2>/dev/null; then
                pass "已移除 MCP 配置: $name"
            else
                fail "无法移除 MCP 配置: $name"
            fi
        fi
    done
else
    skip "无 nexus MCP 配置需要清理"
fi

# ======== Step 6: 删除 Claude Code Skills ========
step "删除 Claude Code Skills"

SKILLS_REMOVED=0

# 清理 skills 格式
SKILLS_DIR="$HOME/.claude/skills"
for skill_name in setup-obsidian uninstall-obsidian draw preview-draw; do
    if [ -d "$SKILLS_DIR/$skill_name" ]; then
        rm -rf "$SKILLS_DIR/$skill_name"
        SKILLS_REMOVED=$((SKILLS_REMOVED + 1))
    fi
done

# 兼容：也清理旧 commands 格式
COMMANDS_DIR="$HOME/.claude/commands"
for cmd in setup-obsidian.md uninstall-obsidian.md draw.md preview-draw.md; do
    if [ -f "$COMMANDS_DIR/$cmd" ]; then
        rm -f "$COMMANDS_DIR/$cmd"
        SKILLS_REMOVED=$((SKILLS_REMOVED + 1))
    fi
done

if [ $SKILLS_REMOVED -gt 0 ]; then
    pass "已删除 $SKILLS_REMOVED 个 Skills"
else
    skip "无 Skills 需要清理"
fi

# ======== Step 7: 卸载 Obsidian（可选） ========
step "Obsidian 应用"

if [ "$UNINSTALL_OBSIDIAN" = true ]; then
    if [ -d "/Applications/Obsidian.app" ]; then
        # 先关闭 Obsidian（如果正在运行）
        if pgrep -x "Obsidian" &>/dev/null; then
            info "正在关闭 Obsidian..."
            osascript -e 'quit app "Obsidian"' 2>/dev/null || true
            sleep 2
            # 如果还没关闭，强制结束
            if pgrep -x "Obsidian" &>/dev/null; then
                killall "Obsidian" 2>/dev/null || true
                sleep 1
            fi
            pass "Obsidian 已关闭"
        fi

        rm -rf "/Applications/Obsidian.app"
        if [ ! -d "/Applications/Obsidian.app" ]; then
            pass "Obsidian 已卸载"
        else
            fail "无法卸载 Obsidian（权限问题？尝试 sudo）"
        fi

        # 清理 Obsidian 应用缓存（可选）
        OBSIDIAN_SUPPORT="$HOME/Library/Application Support/obsidian"
        if [ -d "$OBSIDIAN_SUPPORT" ]; then
            if confirm "  是否同时删除 Obsidian 应用缓存? ($OBSIDIAN_SUPPORT)"; then
                rm -rf "$OBSIDIAN_SUPPORT"
                pass "应用缓存已清理"
            else
                skip "保留应用缓存"
            fi
        fi
    else
        skip "Obsidian 未安装"
    fi
else
    skip "保留 Obsidian（使用 --all 可卸载）"
fi

# ======== Step 8: 最终验证 ========
step "最终验证"

echo ""
REMAINING=0

# 检查 Nexus 插件
if [ -n "$VAULT_PATH" ] && [ -d "$PLUGIN_DIR" ]; then
    fail "  Nexus 插件: 仍存在"
    REMAINING=$((REMAINING + 1))
else
    pass "  Nexus 插件: 已清除"
fi

# 检查 Excalidraw 插件
if [ -n "$EXCALIDRAW_DIR" ] && [ -d "$EXCALIDRAW_DIR" ]; then
    fail "  Excalidraw 插件: 仍存在"
    REMAINING=$((REMAINING + 1))
else
    pass "  Excalidraw 插件: 已清除"
fi

# 检查 Builder 库
if [ -n "$BUILDER_DIR" ] && [ -d "$BUILDER_DIR" ]; then
    fail "  Builder 库: 仍存在"
    REMAINING=$((REMAINING + 1))
else
    pass "  Builder 库: 已清除"
fi

# 检查社区插件注册
if [ -n "$VAULT_PATH" ] && [ -f "$COMMUNITY_FILE" ] && (grep -q '"nexus"' "$COMMUNITY_FILE" 2>/dev/null || grep -q '"obsidian-excalidraw-plugin"' "$COMMUNITY_FILE" 2>/dev/null); then
    fail "  社区插件注册: 仍有残留"
    REMAINING=$((REMAINING + 1))
else
    pass "  社区插件注册: 已清除"
fi

# 检查 Skills
SKILL_REMAIN=0
for s in setup-obsidian uninstall-obsidian draw preview-draw; do
    [ -d "$HOME/.claude/skills/$s" ] && SKILL_REMAIN=$((SKILL_REMAIN + 1))
    [ -f "$HOME/.claude/commands/$s.md" ] && SKILL_REMAIN=$((SKILL_REMAIN + 1))
done
if [ $SKILL_REMAIN -eq 0 ]; then
    pass "  Claude Code Skills: 已清除"
else
    fail "  Claude Code Skills: 仍有 $SKILL_REMAIN 个"
    REMAINING=$((REMAINING + 1))
fi

# 检查 MCP 配置
if [ -f "$CLAUDE_CONFIG" ]; then
    REMAINING_MCP=$(node -e "
        const cfg = JSON.parse(require('fs').readFileSync('$CLAUDE_CONFIG','utf8'));
        const servers = cfg.mcpServers || {};
        const nexus = Object.keys(servers).filter(k => k.startsWith('nexus-'));
        if (nexus.length > 0) console.log(nexus.join(', '));
    " 2>/dev/null || true)
    if [ -n "$REMAINING_MCP" ]; then
        fail "  MCP 配置: 仍有 $REMAINING_MCP"
        REMAINING=$((REMAINING + 1))
    else
        pass "  MCP 配置: 已清除"
    fi
else
    pass "  MCP 配置: 无配置文件"
fi

# 检查 Obsidian
if [ "$UNINSTALL_OBSIDIAN" = true ]; then
    if [ -d "/Applications/Obsidian.app" ]; then
        fail "  Obsidian: 仍安装"
        REMAINING=$((REMAINING + 1))
    else
        pass "  Obsidian: 已卸载"
    fi
else
    if [ -d "/Applications/Obsidian.app" ]; then
        skip "  Obsidian: 保留（已安装）"
    else
        skip "  Obsidian: 未安装"
    fi
fi

echo ""
if [ $REMAINING -eq 0 ]; then
    echo -e "${GREEN}━━━ 卸载完成！所有内容已清除 ━━━${NC}"
else
    echo -e "${RED}━━━ 卸载完成但有 $REMAINING 个残留 ━━━${NC}"
fi

if [ -n "$VAULT_PATH" ]; then
    echo ""
    info "你的笔记数据完好保存在: $VAULT_PATH"
fi
echo ""
