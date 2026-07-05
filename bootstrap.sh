#!/usr/bin/env bash
# bootstrap.sh — OpenCode 1.17 全局环境重建脚本
#
# 用途：在另一台 macOS 机器上，把本 bundle 还原成与源机器一致的 OpenCode 配置。
# 安全：所有破坏性操作（生产迁移 / 数据库删除 / force-push / rm -rf）一律不执行。
# 失败：任一步出错立即 abort，并在 stdout 打印恢复路径（备份目录）。
#
# 用法：
#   1. export 必需的 env（见下方 require_env）
#   2. bash bootstrap.sh
#   3. 跑完看末尾 verify 报告
#
# 回滚：
#   rsync -a --delete ~/opencode-bootstrap-backup-<ts>/opencode/ ~/.config/opencode/

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="$SCRIPT_DIR/scripts/templates"
SOURCES_DIR="$SCRIPT_DIR/sources"

TARGET_ROOT="$HOME/.config/opencode"
BACKUP_ROOT="$HOME/opencode-bootstrap-backup-$(date +%Y%m%d-%H%M%S)"

REQUIRED_ENVS=(
  OPENCODE_MODEL
  OPENCODE_SMALL_MODEL
  OPENCODE_API_KEY
  OPENCODE_BASE_URL
  SENSE_API_KEY
  SENSE_BASE_URL
)

# ---------------- logging ----------------
log()  { printf '\033[1;34m[bootstrap]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; }
ok()   { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }

abort() {
  err "$*"
  err "已备份到: $BACKUP_ROOT"
  err "回滚: rsync -a --delete $BACKUP_ROOT/opencode/ $TARGET_ROOT/"
  exit 1
}

# ---------------- step 1: preflight ----------------
preflight() {
  log "step 1/14: preflight checks"

  [[ "$(uname -s)" == "Darwin" ]] || abort "本脚本仅支持 macOS，检测到: $(uname -s)"
  command -v brew   >/dev/null || abort "需要 Homebrew: https://brew.sh"
  command -v jq     >/dev/null || abort "需要 jq：brew install jq"
  command -v node   >/dev/null || abort "需要 Node ≥ 18: brew install node"
  command -v opencode >/dev/null || abort "需要 OpenCode CLI ≥ 1.17: brew install anomalyco/tap/opencode 或 npm i -g opencode-ai"

  local oc_ver
  oc_ver="$(opencode --version 2>/dev/null | head -n1 | tr -d '[:space:]')"
  [[ "$oc_ver" =~ ^1\.1[7-9] ]] || abort "OpenCode 版本需 ≥ 1.17，当前: $oc_ver"

  [[ "$(id -u)" -ne 0 ]] || abort "禁止以 root 运行；请用普通用户"

  for v in "${REQUIRED_ENVS[@]}"; do
    val="${!v-}"
    if [[ -z "$val" ]]; then
      abort "缺少环境变量: ${v}（export 后重试）"
    fi
    if [[ "$val" == __* ]]; then
      abort "${v} 仍是占位符（__ 前缀），请填入真实值"
    fi
  done
  if [[ "${#OPENCODE_API_KEY}" -lt 16 ]]; then
    abort "OPENCODE_API_KEY 长度 < 16，拒绝写入"
  fi

  ok "preflight 通过"
}

# ---------------- step 2: backup ----------------
backup() {
  log "step 2/14: backup existing config to $BACKUP_ROOT"

  mkdir -p "$BACKUP_ROOT"
  for d in "$TARGET_ROOT" "$HOME/.claude" "$HOME/.config/caveman" "$HOME/.agents"; do
    if [[ -e "$d" ]]; then
      local rel="${d/#$HOME\//}"
      mkdir -p "$BACKUP_ROOT/$(dirname "$rel")"
      cp -a "$d" "$BACKUP_ROOT/$rel"
      ok "已备份 $d"
    fi
  done
}

# ---------------- step 3: mkdir tree ----------------
mkdir_tree() {
  log "step 3/14: mkdir -p target tree"
  mkdir -p "$TARGET_ROOT"/{agents,commands,plugins/caveman,skills}
  mkdir -p "$HOME/.config/caveman"
  ok "目录已就绪"
}

# ---------------- step 4: rtk ----------------
install_rtk() {
  log "step 4/14: verify rtk"
  if ! command -v rtk >/dev/null 2>&1; then
    warn "rtk 未安装，尝试 brew install rtk"
    brew install rtk || abort "rtk 安装失败"
  fi
  local rtk_ver
  rtk_ver="$(rtk --version 2>/dev/null | head -n1 | tr -d '[:space:]')"
  [[ "$rtk_ver" =~ ^rtk\.?[0-9]+\.3[8-9] ]] || [[ "$rtk_ver" =~ ^rtk\.?[0-9]+\.([4-9][0-9]|[1-9][0-9][0-9]) ]] || \
    warn "rtk 版本: $rtk_ver（推荐 ≥ 0.38，不阻塞继续）"
  ok "rtk 就绪: $rtk_ver"
}

# ---------------- step 5: write instruction files ----------------
write_instructions() {
  log "step 5/14: write instruction files (AGENTS.md / RTK.md / caveman-rules.md)"
  install -m 0644 "$TEMPLATES_DIR/AGENTS.md.template"       "$TARGET_ROOT/AGENTS.md"
  install -m 0644 "$TEMPLATES_DIR/RTK.md.template"         "$TARGET_ROOT/RTK.md"
  install -m 0644 "$TEMPLATES_DIR/caveman-rules.md.template" "$TARGET_ROOT/caveman-rules.md"
  ok "3 个分文件指令已写入"
}

# ---------------- step 6: write opencode.jsonc ----------------
write_opencode_jsonc() {
  log "step 6/14: install opencode.jsonc template"

  # OpenCode 1.17+ native 支持 {env:VAR} 占位符，直接拷贝即可
  install -m 0600 "$TEMPLATES_DIR/opencode.jsonc.template" "$TARGET_ROOT/opencode.jsonc"

  # 三重 secret 防护（写入后再次校验）
  for placeholder in OPENCODE_API_KEY OPENCODE_BASE_URL SENSE_API_KEY SENSE_BASE_URL; do
    if grep -q "{env:$placeholder}" "$TARGET_ROOT/opencode.jsonc"; then
      : # 这是预期的占位符，不算泄漏
    else
      warn "$placeholder 占位符被替换为空，检查环境变量"
    fi
  done

  # 真实写入校验：JSONC 解析
  jq -e . "$TARGET_ROOT/opencode.jsonc" >/dev/null 2>&1 || abort "opencode.jsonc 解析失败"

  # 检查 instructions 数组
  jq -e '.instructions | contains(["AGENTS.md","RTK.md","caveman-rules.md"])' \
    "$TARGET_ROOT/opencode.jsonc" >/dev/null || abort "instructions 字段校验失败"

  ok "opencode.jsonc 已写入并校验"
}

# ---------------- step 7: copy agents ----------------
copy_agents() {
  log "step 7/14: copy 7 agents from bundle/sources/agents/"
  local count=0
  for f in "$SOURCES_DIR"/agents/*.md; do
    [[ -f "$f" ]] || continue
    install -m 0644 "$f" "$TARGET_ROOT/agents/"
    count=$((count+1))
  done
  [[ "$count" -eq 7 ]] || abort "agents 数量异常: $count (期望 7)"
  ok "已复制 $count 个 agent"
}

# ---------------- step 8: copy skills ----------------
copy_skills() {
  log "step 8/14: copy 20 skills from bundle/sources/skills/ to ~/.config/opencode/skills/"
  local count=0
  local failed_names=()
  for d in "$SOURCES_DIR"/skills/*/; do
    [[ -d "$d" ]] || continue
    local name
    name="$(basename "$d")"
    if [[ ! -f "$d/SKILL.md" ]]; then
      failed_names+=("$name (缺 SKILL.md)")
      continue
    fi
    # OpenCode 1.17 name 校验（防御性，仅警告不阻塞）
    local skill_name
    skill_name="$(awk '/^---$/{c++;next} c==1 && /^name:/{print $2; exit}' "$d/SKILL.md")"
    if [[ -n "$skill_name" && ! "$skill_name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
      warn "skill '$name' 的 name '$skill_name' 非法，OpenCode 可能忽略"
    fi
    # 拷贝整个目录（保留伴生文件）
    cp -a "$d" "$TARGET_ROOT/skills/$name"
    count=$((count+1))
  done
  [[ "$count" -eq 20 ]] || abort "skills 数量异常: $count (期望 20)"
  ok "已复制 $count 个 skill（含 shadcn 7 个伴生文件 + caveman-compress 3 个 + vercel-react-best-practices 3 个 + karpathy-skills）"
}

# ---------------- step 9: copy commands ----------------
copy_commands() {
  log "step 9/14: copy all commands (caveman*.md + fix-ci.md)"
  local count=0
  for f in "$SOURCES_DIR"/commands/*.md; do
    [[ -f "$f" ]] || continue
    install -m 0644 "$f" "$TARGET_ROOT/commands/"
    count=$((count+1))
  done
  [[ "$count" -ge 4 ]] || abort "commands 数量异常: $count (期望 ≥ 4)"
  ok "已复制 $count 个 command"
}

# ---------------- step 10: copy plugins ----------------
copy_plugins() {
  log "step 10/14: copy local plugins (caveman + rtk.ts)"

  # caveman
  for f in plugin.js caveman-config.cjs package.json; do
    local src="$SOURCES_DIR/plugins/caveman/$f"
    [[ -f "$src" ]] || abort "缺 caveman source: $src"
    install -m 0644 "$src" "$TARGET_ROOT/plugins/caveman/"
  done

  # rtk
  local rtk_src="$SOURCES_DIR/plugins/rtk.ts"
  [[ -f "$rtk_src" ]] || abort "缺 rtk source: $rtk_src"
  install -m 0644 "$rtk_src" "$TARGET_ROOT/plugins/rtk.ts"

  ok "2 个 local plugin 已就位（Bun 会在启动 opencode 时按需 install 依赖）"
}

# ---------------- step 11: skip explicit npm install ----------------
# OpenCode 1.17 用 Bun 自动管理 plugin 依赖，无需手动 npm install

# ---------------- step 12: caveman runtime config (karpathy skill 已在 step 8 复制) ----------------
copy_runtime_artifacts() {
  log "step 12/14: copy caveman runtime config"

  local caveman_cfg="$SOURCES_DIR/caveman-runtime-config/config.json"
  [[ -f "$caveman_cfg" ]] || abort "缺 caveman runtime config: $caveman_cfg"
  install -m 0644 "$caveman_cfg" "$HOME/.config/caveman/config.json"

  ok "caveman runtime config 已就位（karpathy skill 已在 step 8 一并复制）"
}

# ---------------- step 13: write Claude plugin note ----------------
write_claude_plugin_note() {
  log "step 13/14: write Claude plugin translation note"
  cat > "$TARGET_ROOT/INSTALLED_CLAUDE_PLUGINS_NOTE.md" <<'NOTE'
# 已安装的 Claude 插件 — OpenCode 等价物对照

本文件记录原 Claude Code 环境的插件（来源：`~/.claude/plugins/installed_plugins.json`），
以及在 OpenCode 1.17 中的对应处理方式。**仅作历史记录**，OpenCode 不会读取此文件。

## 有等价物

| Claude 插件 | OpenCode 等价物 | 说明 |
|---|---|---|
| `context7` | `mcp.context7` | `npx -y @upstash/context7-mcp` |
| `playwright` | `mcp.playwright` | `npx -y @playwright/mcp@latest` |
| `chrome-devtools-mcp` | `mcp.chrome-devtools` | `npx -y chrome-devtools-mcp@latest` |
| `andrej-karpathy-skills` 1.0.0 | skill 安装到 `~/.config/opencode/skills/karpathy-skills/SKILL.md` | OpenCode 自动发现 |
| `caveman` | local plugin `~/.config/opencode/plugins/caveman/` | 已翻译版，行为一致 |

## 已移植的 Skills（19 个）

方案 C：把 `~/.claude/skills/` (9) + `~/.agents/skills/` (4) + caveman 插件的 6 个 sub-skill，
全量复制到 `~/.config/opencode/skills/`。**跳过** caveman 主 skill（已被 `instructions` 中的 `caveman-rules.md` 覆盖）。

| 来源 | 数量 | skill 列表 |
|---|---|---|
| `~/.claude/skills/` | 9 | code-review-debugging, flutter-dart, nestjs-api, nextjs-react, prisma-postgres, tanstack-stack, taro-wechat, task-router, vue-frontend |
| `~/.agents/skills/` | 4 | find-skills, shadcn, tailwind-design-system, vercel-react-best-practices |
| caveman 插件 sub-skill | 6 | caveman-commit, caveman-review, caveman-compress, caveman-help, caveman-stats, cavecrew |
| karpathy skill（来自 `~/.claude/plugins/cache/karpathy-skills/`） | 1 | karpathy-skills（并入 `~/.config/opencode/skills/karpathy-skills/`） |
| caveman 主 skill | 0（跳过） | 已被 `caveman-rules.md` 替代 |
| **合计** | **19** | — |

shadcn 含有 Claude 专属字段 `user-invocable: false` 和 `allowed-tools`，OpenCode 1.17 静默忽略。如需隐藏：
```jsonc
"permission": { "skill": { "*": "allow", "shadcn": "deny" } }
```

## 跳过

| Claude 插件 | 原因 |
|---|---|
| `claude-code-setup` | OpenCode 自带 init/setup，无对应需要 |

## 记录名（无 OpenCode 等价物，需用户评估）

| Claude 插件 | 替代方案 |
|---|---|
| `superpowers` 6.1.1 | 使用 `general-purpose` subagent + `task-router` skill |
| `frontend-design` | 使用 `vercel-react-best-practices` skill 覆盖一部分 |
| `claude-md-management` | OpenCode 用 `instructions: [...]` 字段，无对应 |
| `code-review` | 使用 `general-purpose` subagent + `task-router` skill |
| `code-simplifier` | 自行编写 `/simplify` 命令兜底 |
| `prisma` | 使用 `prisma-postgres` skill 已覆盖 |

## 不移植

| 项目 | 原因 |
|---|---|
| `mcp.json` 的 `ruflo` | 按用户决策丢弃 |
| `~/.claude/statusline-command.sh` | OpenCode 1.17 不支持自定义 statusline |
| `Claude Code hooks` | OpenCode plugin 事件模型不同，等价物需重写 |

---
NOTE
  ok "INSTALLED_CLAUDE_PLUGINS_NOTE.md 已写入"
}

# ---------------- step 14: verify ----------------
verify() {
  log "step 14/14: run 10 verification checks"
  local pass=0 fail=0

  check() {
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then
      ok "  [PASS] $name"
      pass=$((pass+1))
    else
      err "  [FAIL] $name"
      fail=$((fail+1))
    fi
  }

  check "opencode ≥ 1.17"               bash -c "opencode --version | grep -qE '^1\.1[7-9]'"
  check "rtk ≥ 0.38"                    bash -c "rtk --version | grep -qE '^rtk(\.| )?0\.3[8-9]'"
  check "opencode.jsonc parses"         jq -e . "$TARGET_ROOT/opencode.jsonc"
  check "instructions 字段正确"          jq -e '.instructions | contains(["AGENTS.md","RTK.md","caveman-rules.md"])' "$TARGET_ROOT/opencode.jsonc"
  check "agents 数量 = 7"               bash -c "[[ \$(ls '$TARGET_ROOT'/agents/*.md 2>/dev/null | wc -l) -eq 7 ]]"
  check "commands 数量 ≥ 4"              bash -c "[[ \$(ls '$TARGET_ROOT'/commands/*.md 2>/dev/null | wc -l) -ge 4 ]]"
  check "skills 数量 = 20"               bash -c "[[ \$(ls -d '$TARGET_ROOT'/skills/*/ 2>/dev/null | wc -l) -eq 20 ]]"
  check "caveman plugin.js 存在"        test -f "$TARGET_ROOT/plugins/caveman/plugin.js"
  check "rtk.ts 存在"                   test -f "$TARGET_ROOT/plugins/rtk.ts"
  check "3 个指令文件齐全"               bash -c "for f in AGENTS RTK caveman-rules; do test -f '$TARGET_ROOT'/\$f.md || exit 1; done"

  echo
  log "verify result: pass=$pass fail=$fail"

  if [[ "$fail" -gt 0 ]]; then
    err "有 $fail 项校验失败，请查看上方错误"
    err "备份仍在: $BACKUP_ROOT"
    exit 1
  fi

  echo
  log "全部 $pass 项通过。手动 smoke 建议："
  echo "    opencode"
  echo "    /caveman                  # 验 caveman plugin"
  echo "    /skill list               # 期望 20 个 skill（9 claude + 4 agents + 6 caveman sub-skill + 1 karpathy）"
  echo "    @backend-architect 你好   # 验 agent"
  echo "    use the context7 tool to fetch react docs  # 验 MCP"
  echo
  log "回滚命令（仅在需要时执行）："
  echo "    rsync -a --delete $BACKUP_ROOT/opencode/ $TARGET_ROOT/"
}

# ---------------- main ----------------
main() {
  preflight
  backup
  mkdir_tree
  install_rtk
  write_instructions
  write_opencode_jsonc
  copy_agents
  copy_skills
  copy_commands
  copy_plugins
  copy_runtime_artifacts
  write_claude_plugin_note
  verify
  ok "完成。备份保留在: $BACKUP_ROOT"
}

main "$@"