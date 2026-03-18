#!/bin/bash
#
# Obsidian + Nexus MCP 一键配置脚本
# 前提：已安装 Node.js（支持 nvm/volta/brew 等方式）
#
# 用法：bash setup-obsidian-nexus.sh [vault_path]
#   vault_path: 可选，指定已有 vault 路径。不指定则自动检测或创建。
#
# 特性：
#   - 网络下载自动重试（最多 3 次，间隔递增）
#   - 下载失败自动回滚，不留残余文件
#   - 每步独立验证，失败时给出明确的修复建议
#   - 支持非交互模式：NONINTERACTIVE=1 bash setup-obsidian-nexus.sh /path

set -euo pipefail

# ======== 配置常量 ========
MAX_RETRIES=3
RETRY_DELAY=2
CURL_TIMEOUT=30
NEXUS_REPO="ProfSynapse/claudesidian-mcp"
EXCALIDRAW_REPO="zsviczian/obsidian-excalidraw-plugin"
RELEASE_URL="https://github.com/$NEXUS_REPO/releases/latest/download"
EXCALIDRAW_RELEASE_URL="https://github.com/$EXCALIDRAW_REPO/releases/latest/download"
REQUIRED_FILES=(manifest.json main.js styles.css connector.js)
EXCALIDRAW_FILES=(manifest.json main.js styles.css)
BUILDER_REPO="TopcoderFullstack/claude_control_obsidian"
NONINTERACTIVE="${NONINTERACTIVE:-0}"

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

STEP=0
step() { STEP=$((STEP + 1)); echo -e "\n${BLUE}━━━ Step $STEP: $1 ━━━${NC}"; }

# ======== 工具函数 ========

# 带重试的下载函数
# 参数: $1=URL $2=输出路径 $3=文件名（用于日志）
download_with_retry() {
    local url="$1"
    local output="$2"
    local name="$3"
    local attempt=0

    while [ $attempt -lt $MAX_RETRIES ]; do
        attempt=$((attempt + 1))

        if [ $attempt -gt 1 ]; then
            local delay=$((RETRY_DELAY * attempt))
            warn "  第 $attempt/$MAX_RETRIES 次重试 $name（等待 ${delay}s）..."
            sleep "$delay"
        fi

        # 使用 curl 下载，设置超时和重定向跟随
        if curl -fsSL \
            --connect-timeout "$CURL_TIMEOUT" \
            --max-time $((CURL_TIMEOUT * 3)) \
            --retry 2 \
            --retry-delay 1 \
            -o "$output" \
            "$url" 2>/dev/null; then

            # 验证文件非空
            if [ -s "$output" ]; then
                return 0
            else
                warn "  $name 下载完成但文件为空"
                rm -f "$output"
            fi
        else
            warn "  $name 下载失败 (HTTP 错误或超时)"
            rm -f "$output"
        fi
    done

    return 1
}

# 安全的用户输入（支持非交互模式）
# 参数: $1=提示信息 $2=默认值
ask_user() {
    local prompt="$1"
    local default="${2:-}"

    if [ "$NONINTERACTIVE" = "1" ]; then
        echo "$default"
        return
    fi

    echo -n "$prompt"
    read -r answer
    echo "${answer:-$default}"
}

# 回滚函数：清理不完整的插件安装
rollback_plugin() {
    local dir="$1"
    if [ -d "$dir" ]; then
        warn "正在回滚不完整的安装..."
        rm -rf "$dir"
        info "已清理: $dir"
    fi
}

# ======== Step 1: 检测 Node.js ========
step "检测 Node.js"

if command -v node &>/dev/null; then
    NODE_VERSION=$(node --version)
    NODE_PATH=$(command -v node)
    pass "Node.js 已安装: $NODE_VERSION ($NODE_PATH)"

    # 检查版本是否过低（需要 >= 16）
    MAJOR_VERSION=$(echo "$NODE_VERSION" | sed 's/v//' | cut -d. -f1)
    if [ "$MAJOR_VERSION" -lt 16 ]; then
        warn "Node.js 版本过低 ($NODE_VERSION)，推荐 >= 16"
        warn "部分功能可能不正常"
    fi
else
    fail "未检测到 Node.js，请先安装"
    echo ""
    echo "  推荐安装方式："
    echo "    brew install node"
    echo "    或 curl https://get.volta.sh | bash && volta install node"
    echo "    或 curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | bash"
    echo ""
    echo "  安装后重新运行本脚本。"
    exit 1
fi

# ======== Step 2: 检测/安装 Obsidian ========
step "检测/安装 Obsidian"

if [ -d "/Applications/Obsidian.app" ]; then
    pass "Obsidian 已安装"
else
    if command -v brew &>/dev/null; then
        info "正在通过 Homebrew 安装 Obsidian..."
        if brew install --cask obsidian 2>&1; then
            if [ -d "/Applications/Obsidian.app" ]; then
                pass "Obsidian 安装成功"
            else
                fail "Homebrew 命令成功但 Obsidian.app 不存在"
                echo "  请手动下载安装: https://obsidian.md"
                exit 1
            fi
        else
            fail "Homebrew 安装 Obsidian 失败"
            echo "  可能原因: 网络问题或 Homebrew 缓存过期"
            echo "  尝试: brew update && brew install --cask obsidian"
            echo "  或手动下载: https://obsidian.md"
            exit 1
        fi
    else
        fail "未检测到 Homebrew，无法自动安装 Obsidian"
        echo ""
        echo "  请选择以下方式之一："
        echo "    1. 安装 Homebrew: /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
        echo "    2. 手动下载 Obsidian: https://obsidian.md"
        echo ""
        echo "  安装后重新运行本脚本。"
        exit 1
    fi
fi

# ======== Step 3: 检测/创建 Vault ========
step "检测/创建 Obsidian Vault"

VAULT_PATH="${1:-}"

if [ -n "$VAULT_PATH" ]; then
    # 用户指定了 vault 路径
    if [ -d "$VAULT_PATH/.obsidian" ]; then
        pass "指定的 Vault 存在: $VAULT_PATH"
    elif [ -d "$VAULT_PATH" ]; then
        info "目录存在但不是 Vault，正在初始化 .obsidian..."
        mkdir -p "$VAULT_PATH/.obsidian"
        pass "Vault 初始化完成: $VAULT_PATH"
    else
        info "正在创建 Vault: $VAULT_PATH"
        if mkdir -p "$VAULT_PATH/.obsidian" 2>/dev/null; then
            pass "Vault 创建成功: $VAULT_PATH"
        else
            fail "无法创建目录: $VAULT_PATH"
            echo "  请检查路径和权限"
            exit 1
        fi
    fi
else
    # 自动检测已有 vault
    info "正在搜索已有 Vault（最多 30s）..."
    FOUND_VAULTS=()
    while IFS= read -r -d '' vault; do
        FOUND_VAULTS+=("$(dirname "$vault")")
    done < <(timeout 30 find "$HOME" -name ".obsidian" -type d -maxdepth 5 -print0 2>/dev/null || true)

    if [ ${#FOUND_VAULTS[@]} -gt 0 ]; then
        echo "  检测到以下 Vault:"
        for i in "${!FOUND_VAULTS[@]}"; do
            echo "    [$((i+1))] ${FOUND_VAULTS[$i]}"
        done

        if [ ${#FOUND_VAULTS[@]} -eq 1 ]; then
            VAULT_PATH="${FOUND_VAULTS[0]}"
            pass "自动选择唯一 Vault: $VAULT_PATH"
        else
            choice=$(ask_user "  请选择 Vault 编号 (1-${#FOUND_VAULTS[@]}): " "1")
            if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#FOUND_VAULTS[@]} ]; then
                VAULT_PATH="${FOUND_VAULTS[$((choice-1))]}"
                pass "已选择: $VAULT_PATH"
            else
                fail "无效选择: $choice"
                exit 1
            fi
        fi
    else
        DEFAULT_VAULT="$HOME/Documents/ObsidianVault"
        warn "未检测到已有 Vault"
        custom_path=$(ask_user "  创建新 Vault? 路径 [$DEFAULT_VAULT]: " "$DEFAULT_VAULT")
        VAULT_PATH="${custom_path:-$DEFAULT_VAULT}"
        if mkdir -p "$VAULT_PATH/.obsidian" 2>/dev/null; then
            pass "Vault 创建成功: $VAULT_PATH"
        else
            fail "无法创建 Vault 目录: $VAULT_PATH"
            exit 1
        fi
    fi
fi

# 提取 vault 名称用于 MCP 服务器命名（去除特殊字符）
VAULT_NAME=$(basename "$VAULT_PATH" | tr ' ' '_' | tr -cd '[:alnum:]_-')

# ======== Step 4: 下载安装 Nexus 插件 ========
step "安装 Nexus (Claudesidian MCP) 插件"

PLUGIN_DIR="$VAULT_PATH/.obsidian/plugins/claudesidian-mcp"

INSTALLED_VERSION=""
NEED_DOWNLOAD=true

if [ -f "$PLUGIN_DIR/main.js" ] && [ -f "$PLUGIN_DIR/manifest.json" ] && [ -f "$PLUGIN_DIR/connector.js" ]; then
    INSTALLED_VERSION=$(grep -o '"version": "[^"]*"' "$PLUGIN_DIR/manifest.json" | head -1 | cut -d'"' -f4 || echo "unknown")
    pass "Nexus 插件已安装 (v$INSTALLED_VERSION)"
    reinstall=$(ask_user "  是否重新下载最新版? [y/N]: " "N")
    if [[ "$reinstall" =~ ^[yY]$ ]]; then
        info "备份旧版本..."
        BACKUP_DIR="${PLUGIN_DIR}.backup.$(date +%s)"
        cp -r "$PLUGIN_DIR" "$BACKUP_DIR"
        pass "已备份到: $BACKUP_DIR"
        rm -rf "$PLUGIN_DIR"
        mkdir -p "$PLUGIN_DIR"
    else
        info "跳过重新安装"
        NEED_DOWNLOAD=false
    fi
fi

if [ "$NEED_DOWNLOAD" = true ] && [ ! -f "$PLUGIN_DIR/main.js" ]; then
    mkdir -p "$PLUGIN_DIR"
    info "正在从 GitHub 下载 Nexus 插件..."

    # 先测试网络连通性
    info "检测 GitHub 连通性..."
    if ! curl -fsSL --connect-timeout 10 --max-time 15 "https://github.com" -o /dev/null 2>/dev/null; then
        fail "无法连接到 GitHub"
        echo ""
        echo "  可能原因："
        echo "    1. 网络未连接"
        echo "    2. 需要代理/VPN（中国大陆用户）"
        echo "    3. GitHub 临时不可用"
        echo ""
        echo "  解决办法："
        echo "    1. 检查网络连接"
        echo "    2. 设置代理: export https_proxy=http://127.0.0.1:7890"
        echo "    3. 稍后重试"
        # 如果有备份，回滚
        if [ -n "${BACKUP_DIR:-}" ] && [ -d "${BACKUP_DIR:-}" ]; then
            info "正在从备份恢复..."
            rm -rf "$PLUGIN_DIR"
            mv "$BACKUP_DIR" "$PLUGIN_DIR"
            pass "已从备份恢复"
        fi
        exit 1
    fi
    pass "GitHub 连通性正常"

    # 逐个下载文件
    DOWNLOAD_SUCCESS=true
    DOWNLOADED_FILES=()

    for file in "${REQUIRED_FILES[@]}"; do
        if download_with_retry "$RELEASE_URL/$file" "$PLUGIN_DIR/$file" "$file"; then
            echo -e "    ${GREEN}✓${NC} $file"
            DOWNLOADED_FILES+=("$file")
        else
            echo -e "    ${RED}✗${NC} $file (${MAX_RETRIES} 次重试后仍失败)"
            DOWNLOAD_SUCCESS=false
            break
        fi
    done

    if [ "$DOWNLOAD_SUCCESS" = false ]; then
        fail "下载失败"
        # 回滚：清理已下载的不完整文件
        rollback_plugin "$PLUGIN_DIR"
        # 如果有备份，恢复
        if [ -n "${BACKUP_DIR:-}" ] && [ -d "${BACKUP_DIR:-}" ]; then
            info "正在从备份恢复..."
            mv "$BACKUP_DIR" "$PLUGIN_DIR"
            pass "已从备份恢复旧版本"
        fi
        echo ""
        echo "  建议："
        echo "    1. 检查网络连接后重试"
        echo "    2. 设置代理: export https_proxy=http://127.0.0.1:7890"
        echo "    3. 手动下载: https://github.com/$NEXUS_REPO/releases/latest"
        exit 1
    fi

    # 验证文件完整性
    VERIFY_OK=true
    for file in "${REQUIRED_FILES[@]}"; do
        if [ ! -s "$PLUGIN_DIR/$file" ]; then
            fail "  文件校验失败: $file"
            VERIFY_OK=false
        fi
    done

    # 额外验证 manifest.json 是合法 JSON
    if ! node -e "JSON.parse(require('fs').readFileSync('$PLUGIN_DIR/manifest.json','utf8'))" 2>/dev/null; then
        fail "  manifest.json 不是合法 JSON"
        VERIFY_OK=false
    fi

    if [ "$VERIFY_OK" = false ]; then
        fail "文件完整性验证失败"
        rollback_plugin "$PLUGIN_DIR"
        if [ -n "${BACKUP_DIR:-}" ] && [ -d "${BACKUP_DIR:-}" ]; then
            mv "$BACKUP_DIR" "$PLUGIN_DIR"
            pass "已从备份恢复"
        fi
        exit 1
    fi

    INSTALLED_VERSION=$(grep -o '"version": "[^"]*"' "$PLUGIN_DIR/manifest.json" | head -1 | cut -d'"' -f4 || echo "unknown")
    pass "Nexus 插件安装成功 (v$INSTALLED_VERSION)"

    # 清理备份（下载成功后不再需要）
    if [ -n "${BACKUP_DIR:-}" ] && [ -d "${BACKUP_DIR:-}" ]; then
        rm -rf "$BACKUP_DIR"
        info "已清理旧版本备份"
    fi
fi

# ======== Step 5: 安装 Excalidraw 插件 ========
step "安装 Excalidraw 插件"

EXCALIDRAW_DIR="$VAULT_PATH/.obsidian/plugins/obsidian-excalidraw-plugin"
EXCALIDRAW_VERSION=""

if [ -f "$EXCALIDRAW_DIR/main.js" ] && [ -f "$EXCALIDRAW_DIR/manifest.json" ]; then
    EXCALIDRAW_VERSION=$(grep -o '"version": "[^"]*"' "$EXCALIDRAW_DIR/manifest.json" | head -1 | cut -d'"' -f4 || echo "unknown")
    pass "Excalidraw 插件已安装 (v$EXCALIDRAW_VERSION)"
else
    mkdir -p "$EXCALIDRAW_DIR"
    info "正在从 GitHub 下载 Excalidraw 插件..."

    EXCALIDRAW_OK=true
    for file in "${EXCALIDRAW_FILES[@]}"; do
        if download_with_retry "$EXCALIDRAW_RELEASE_URL/$file" "$EXCALIDRAW_DIR/$file" "excalidraw-$file"; then
            echo -e "    ${GREEN}✓${NC} $file"
        else
            echo -e "    ${RED}✗${NC} $file"
            EXCALIDRAW_OK=false
        fi
    done

    if [ "$EXCALIDRAW_OK" = true ] && [ -s "$EXCALIDRAW_DIR/manifest.json" ]; then
        EXCALIDRAW_VERSION=$(grep -o '"version": "[^"]*"' "$EXCALIDRAW_DIR/manifest.json" | head -1 | cut -d'"' -f4 || echo "unknown")
        echo '{}' > "$EXCALIDRAW_DIR/data.json"
        pass "Excalidraw 插件安装成功 (v$EXCALIDRAW_VERSION)"
    else
        warn "Excalidraw 插件安装失败（非关键，可手动安装）"
        rm -rf "$EXCALIDRAW_DIR"
    fi
fi

# ======== Step 6: 确保社区插件已启用 ========
step "启用社区插件支持"

COMMUNITY_PLUGINS_FILE="$VAULT_PATH/.obsidian/community-plugins.json"

# 确保 community-plugins.json 存在且包含 nexus
if [ -f "$COMMUNITY_PLUGINS_FILE" ]; then
    if grep -q '"nexus"' "$COMMUNITY_PLUGINS_FILE"; then
        pass "Nexus 已在社区插件列表中"
    else
        # 读取现有内容并安全地添加 nexus
        CONTENT=$(cat "$COMMUNITY_PLUGINS_FILE" 2>/dev/null || echo "[]")
        if [ "$CONTENT" = "[]" ] || [ -z "$CONTENT" ]; then
            echo '["nexus"]' > "$COMMUNITY_PLUGINS_FILE"
        else
            # 使用 node 安全地操作 JSON（避免 sed 处理 JSON 的问题）
            if node -e "
                const fs = require('fs');
                const data = JSON.parse(fs.readFileSync('$COMMUNITY_PLUGINS_FILE', 'utf8'));
                if (!data.includes('nexus')) data.push('nexus');
                if (!data.includes('obsidian-excalidraw-plugin')) data.push('obsidian-excalidraw-plugin');
                fs.writeFileSync('$COMMUNITY_PLUGINS_FILE', JSON.stringify(data));
            " 2>/dev/null; then
                true
            else
                # node 失败时 fallback 到 sed
                sed -i '' 's/\]$/,"nexus"]/' "$COMMUNITY_PLUGINS_FILE" 2>/dev/null || \
                    echo '["nexus"]' > "$COMMUNITY_PLUGINS_FILE"
            fi
        fi
        pass "已将 Nexus 添加到社区插件列表"
    fi
else
    echo '["nexus","obsidian-excalidraw-plugin"]' > "$COMMUNITY_PLUGINS_FILE"
    pass "已创建社区插件配置并启用 Nexus + Excalidraw"
fi

# 禁用安全模式（允许第三方插件）
CORE_CONFIG="$VAULT_PATH/.obsidian/app.json"
if [ -f "$CORE_CONFIG" ]; then
    # 使用 node 安全地修改 JSON
    if node -e "
        const fs = require('fs');
        const data = JSON.parse(fs.readFileSync('$CORE_CONFIG', 'utf8'));
        data.restricted = false;
        fs.writeFileSync('$CORE_CONFIG', JSON.stringify(data, null, 2));
    " 2>/dev/null; then
        true
    else
        # fallback
        if grep -q '"restricted"' "$CORE_CONFIG"; then
            sed -i '' 's/"restricted": *true/"restricted": false/' "$CORE_CONFIG"
        fi
    fi
else
    echo '{"restricted": false}' > "$CORE_CONFIG"
fi

# 确保 data.json 存在
NEXUS_DATA="$PLUGIN_DIR/data.json"
if [ ! -f "$NEXUS_DATA" ]; then
    echo '{}' > "$NEXUS_DATA"
fi

pass "社区插件配置完成"

# ======== Step 6: 配置 Claude Code MCP ========
step "配置 Claude Code MCP 连接"

CONNECTOR_PATH="$PLUGIN_DIR/connector.js"
MCP_SERVER_NAME="nexus-${VAULT_NAME}"

if [ ! -f "$CONNECTOR_PATH" ]; then
    fail "connector.js 不存在: $CONNECTOR_PATH"
    echo "  插件文件可能不完整，请重新运行脚本"
    exit 1
fi

# 验证 connector.js 是合法 JS
if ! node -c "$CONNECTOR_PATH" 2>/dev/null; then
    fail "connector.js 语法错误，文件可能损坏"
    echo "  请删除插件目录后重新运行: rm -rf $PLUGIN_DIR"
    exit 1
fi

# 获取 node 的绝对路径（确保 MCP 能找到 node）
NODE_ABSOLUTE_PATH=$(command -v node)

if command -v claude &>/dev/null; then
    # 先移除已有同名配置（忽略错误）
    claude mcp remove "$MCP_SERVER_NAME" --scope user 2>/dev/null || true

    # 添加新配置
    if claude mcp add "$MCP_SERVER_NAME" --scope user -- "$NODE_ABSOLUTE_PATH" "$CONNECTOR_PATH" 2>/dev/null; then
        pass "Claude Code MCP 配置成功: $MCP_SERVER_NAME"
    else
        warn "claude mcp add 命令失败，尝试手动写入配置..."
        # Fallback：直接修改 ~/.claude.json
        CLAUDE_CONFIG="$HOME/.claude.json"
        if [ -f "$CLAUDE_CONFIG" ]; then
            if node -e "
                const fs = require('fs');
                const config = JSON.parse(fs.readFileSync('$CLAUDE_CONFIG', 'utf8'));
                if (!config.mcpServers) config.mcpServers = {};
                config.mcpServers['$MCP_SERVER_NAME'] = {
                    command: '$NODE_ABSOLUTE_PATH',
                    args: ['$CONNECTOR_PATH']
                };
                fs.writeFileSync('$CLAUDE_CONFIG', JSON.stringify(config, null, 2));
            " 2>/dev/null; then
                pass "已通过手动方式写入 Claude Code 配置"
            else
                fail "配置写入失败"
                echo ""
                echo "  请手动添加以下内容到 $CLAUDE_CONFIG:"
                echo "  \"mcpServers\": {"
                echo "    \"$MCP_SERVER_NAME\": {"
                echo "      \"command\": \"$NODE_ABSOLUTE_PATH\","
                echo "      \"args\": [\"$CONNECTOR_PATH\"]"
                echo "    }"
                echo "  }"
                exit 1
            fi
        else
            # 创建新的配置文件
            cat > "$CLAUDE_CONFIG" <<JSONEOF
{
  "mcpServers": {
    "$MCP_SERVER_NAME": {
      "command": "$NODE_ABSOLUTE_PATH",
      "args": ["$CONNECTOR_PATH"]
    }
  }
}
JSONEOF
            pass "已创建 Claude Code 配置文件"
        fi
    fi
else
    warn "未检测到 claude CLI"
    echo ""
    info "请手动添加以下 MCP 配置到 ~/.claude.json:"
    echo ""
    cat <<JSONEOF
{
  "mcpServers": {
    "$MCP_SERVER_NAME": {
      "command": "$NODE_ABSOLUTE_PATH",
      "args": ["$CONNECTOR_PATH"]
    }
  }
}
JSONEOF
    echo ""
fi

# ======== Step 8: 部署 Builder 库和 Skills ========
step "部署 Excalidraw Builder 库和 Claude Code Skills"

# 获取脚本所在目录（builder 库和 skills 都在这里）
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 部署 builder 库到 vault 旁边（方便访问）
BUILDER_TARGET="$VAULT_PATH/../excalidraw-builder"
if [ -d "$SCRIPT_DIR/excalidraw-builder" ]; then
    cp -r "$SCRIPT_DIR/excalidraw-builder" "$BUILDER_TARGET" 2>/dev/null && \
        pass "Builder 库已部署: $BUILDER_TARGET" || \
        warn "Builder 库部署失败（非关键）"
else
    info "Builder 库不在脚本目录中，尝试从 GitHub 下载..."
    if command -v git &>/dev/null; then
        TEMP_DIR=$(mktemp -d)
        if git clone --depth 1 "https://github.com/$BUILDER_REPO.git" "$TEMP_DIR/repo" 2>/dev/null; then
            if [ -d "$TEMP_DIR/repo/excalidraw-builder" ]; then
                cp -r "$TEMP_DIR/repo/excalidraw-builder" "$BUILDER_TARGET"
                pass "Builder 库已从 GitHub 下载并部署"
            fi
        else
            warn "无法从 GitHub 下载 builder 库（非关键）"
        fi
        rm -rf "$TEMP_DIR"
    fi
fi

# 部署 Claude Code Skills（优先 skills 格式，兼容 commands）
SKILLS_SRC="$SCRIPT_DIR/.claude/skills"
SKILLS_DST="$HOME/.claude/skills"

if [ -d "$SKILLS_SRC" ]; then
    mkdir -p "$SKILLS_DST"
    cp -r "$SKILLS_SRC"/* "$SKILLS_DST/" 2>/dev/null
    DEPLOYED=$(ls -d "$SKILLS_DST"/*/ 2>/dev/null | wc -l | tr -d ' ')
    pass "Claude Code Skills 已部署: $DEPLOYED 个 (skills 格式)"
else
    warn "Skills 目录不在项目中（非关键）"
fi

# ======== Step 9: 最终验证 ========
step "最终验证"

echo ""
ERRORS=0

# 1. Node.js
if command -v node &>/dev/null; then
    pass "  Node.js: $(node --version)"
else
    fail "  Node.js: 未安装"
    ERRORS=$((ERRORS + 1))
fi

# 2. Obsidian
if [ -d "/Applications/Obsidian.app" ]; then
    pass "  Obsidian: 已安装"
else
    fail "  Obsidian: 未安装"
    ERRORS=$((ERRORS + 1))
fi

# 3. Vault
if [ -d "$VAULT_PATH/.obsidian" ]; then
    pass "  Vault: $VAULT_PATH"
else
    fail "  Vault: 不存在"
    ERRORS=$((ERRORS + 1))
fi

# 4. Nexus 插件（逐文件验证）
PLUGIN_OK=true
for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -s "$PLUGIN_DIR/$file" ]; then
        fail "  Nexus 插件: 缺少 $file"
        PLUGIN_OK=false
        ERRORS=$((ERRORS + 1))
    fi
done
if [ "$PLUGIN_OK" = true ]; then
    [ -z "$INSTALLED_VERSION" ] && INSTALLED_VERSION=$(grep -o '"version": "[^"]*"' "$PLUGIN_DIR/manifest.json" | head -1 | cut -d'"' -f4 || echo "unknown")
    pass "  Nexus 插件: v$INSTALLED_VERSION (${#REQUIRED_FILES[@]} 文件完整)"
fi

# 5. Excalidraw 插件
if [ -f "$EXCALIDRAW_DIR/main.js" ]; then
    [ -z "$EXCALIDRAW_VERSION" ] && EXCALIDRAW_VERSION=$(grep -o '"version": "[^"]*"' "$EXCALIDRAW_DIR/manifest.json" | head -1 | cut -d'"' -f4 || echo "unknown")
    pass "  Excalidraw 插件: v$EXCALIDRAW_VERSION"
else
    warn "  Excalidraw 插件: 未安装（可手动安装）"
fi

# 6. 社区插件配置
if [ -f "$COMMUNITY_PLUGINS_FILE" ] && grep -q '"nexus"' "$COMMUNITY_PLUGINS_FILE"; then
    pass "  社区插件注册: nexus 已启用"
else
    fail "  社区插件注册: nexus 未启用"
    ERRORS=$((ERRORS + 1))
fi

# 7. Builder 库
if [ -d "$BUILDER_TARGET/lib" ]; then
    pass "  Builder 库: 已部署"
else
    warn "  Builder 库: 未部署（可手动复制）"
fi

# 8. Skills
SKILL_COUNT=0
for s in setup-obsidian uninstall-obsidian draw preview-draw; do
    [ -d "$HOME/.claude/skills/$s" ] && SKILL_COUNT=$((SKILL_COUNT + 1))
done
if [ $SKILL_COUNT -ge 3 ]; then
    pass "  Claude Code Skills: ${SKILL_COUNT} 个已部署 (skills 格式)"
else
    warn "  Claude Code Skills: 仅 ${SKILL_COUNT} 个（预期 4 个）"
fi

# 6. Claude Code MCP
if [ -f "$HOME/.claude.json" ] && grep -q "$MCP_SERVER_NAME" "$HOME/.claude.json" 2>/dev/null; then
    pass "  Claude Code MCP: 已配置 ($MCP_SERVER_NAME)"
else
    warn "  Claude Code MCP: 未检测到配置（可能需手动配置）"
fi

echo ""

if [ $ERRORS -eq 0 ]; then
    echo -e "${GREEN}━━━ 安装完成！所有检查通过 ━━━${NC}"
    echo ""
    echo "  后续步骤："
    echo "  1. 打开 Obsidian 并选择 vault: $VAULT_PATH"
    echo "  2. 按 Cmd+, → 第三方插件 → 确认 Nexus 已启用"
    echo "  3. 在 VSCode 中 Cmd+Shift+P → Developer: Reload Window"
    echo "  4. 在 Claude Code 中即可使用 Nexus MCP 操作 Obsidian"
    echo ""
    echo "  如需在 Claude Code 中验证连接，请输入："
    echo "    /setup-obsidian"
    exit 0
else
    echo -e "${RED}━━━ 安装完成但有 $ERRORS 个问题 ━━━${NC}"
    echo ""
    echo "  请根据上方的错误信息修复后重新运行本脚本。"
    exit 1
fi
