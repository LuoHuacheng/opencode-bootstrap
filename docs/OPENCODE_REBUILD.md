# OpenCode 1.17 环境重建手册

> 从另一台 macOS 机器把当前 OpenCode / Claude Code 配置安全地还原。
>
> 源机器：`/Users/hc`（macOS）
> 目标机器：任意 macOS（需 Homebrew + jq + Node ≥ 18）
> 目标版本：OpenCode **1.17+**

---

## 0. 适用对象与前置

### 0.1 目标机器需具备

| 工具 | 最低版本 | 安装方式 |
|---|---|---|
| macOS | 13+ | — |
| Homebrew | latest | https://brew.sh |
| jq | 1.6+ | `brew install jq` |
| Node.js | 18+ | `brew install node` 或 fnm |
| OpenCode CLI | **1.17+** | `brew install anomalyco/tap/opencode` 或 `npm i -g opencode-ai` |
| rtk | 0.38+ | `brew install rtk`（脚本会自动校验/安装） |

### 0.2 Bundle 内含

```
opencode-bootstrap/
├── docs/
│   └── OPENCODE_REBUILD.md          ← 本文件
├── bootstrap.sh                      ← 一键执行
├── templates/
│   ├── opencode.jsonc.template       ← 含 {env:XX} 占位符
│   ├── AGENTS.md.template
│   ├── RTK.md.template
│   └── caveman-rules.md.template
└── sources/                          ← 源机器抽出的原始文件
    ├── agents/                       (7 .md)
    ├── skills/                       (19 个目录，含 SKILL.md + 伴生文件)
    │   ├── code-review-debugging / flutter-dart / nestjs-api / nextjs-react /
    │   │   prisma-postgres / tanstack-stack / taro-wechat / task-router / vue-frontend
    │   ├── find-skills / shadcn / tailwind-design-system / vercel-react-best-practices
    │   └── caveman-commit / caveman-review / caveman-compress /
    │       caveman-help / caveman-stats / cavecrew   (跳 caveman 主 skill)
    ├── commands/                     (caveman.md + caveman-commit.md + caveman-review.md + fix-ci.md)
    ├── plugins/
    │   ├── caveman/                  (plugin.js, caveman-config.cjs, package.json)
    │   └── rtk.ts
    ├── caveman-runtime-config/config.json
    └── karpathy-skill/SKILL.md
```

---

## 1. 敏感信息声明 ⚠️

> **任何时候都不要把以下字段以明文形式提交到 git、dotfiles 仓库、Notion、截图、聊天记录。**

| 字段位置 | 危险值（源机器当前内容） | 处理方式 |
|---|---|---|
| `opencode.jsonc.provider.httpsapi53hkcn.options.apiKey` | `sk-79f201f1c108...` | 模板里改为 `{env:OPENCODE_API_KEY}` |
| `opencode.jsonc.provider.httpsapi53hkcn.options.baseURL` | `https://api.x6m6x.com/v1` | 改为 `{env:OPENCODE_BASE_URL}` |
| `opencode.jsonc.provider.sense.options.apiKey` | `sk-w84DfUHOiO8k...` | 改为 `{env:SENSE_API_KEY}` |
| `opencode.jsonc.provider.sense.options.baseURL` | `https://token.sensenova.cn/v1` | 改为 `{env:SENSE_BASE_URL}` |
| `~/.claude/settings.json` 的 `ANTHROPIC_AUTH_TOKEN` 等 | 同上 | **不**复制整个文件，仅合并 env 到 opencode.jsonc |
| `~/.claude/settings.local.json` | 含权限白名单（**非**敏感） | 已翻译进 permission 块，可直接合并 |

### 1.1 三种 secret 注入方式（任选其一）

**方式 A — 环境变量（最简单，推荐）**

```bash
export OPENCODE_MODEL="minimax/MiniMax-M2.7"
export OPENCODE_SMALL_MODEL="minimax/MiniMax-M2.7-highspeed"
export OPENCODE_API_KEY="sk-..."
export OPENCODE_BASE_URL="https://api.x6m6x.com/v1"
export SENSE_API_KEY="sk-..."
export SENSE_BASE_URL="https://token.sensenova.cn/v1"

bash bootstrap.sh
```

OpenCode 1.17 在启动时自动把 `{env:XX}` 占位符替换为对应变量值。环境变量缺失时优雅降级为空串（脚本会打印 warning，不阻塞）。

**方式 B — 文件引用（更安全）**

把 secret 写入 `~/.secrets/opencode-key`，模板改为：
```jsonc
"apiKey": "{file:~/.secrets/opencode-key}"
```
然后 `chmod 600 ~/.secrets/*`。脚本无需改动。

**方式 C — 1Password CLI / macOS Keychain**

```bash
export OPENCODE_API_KEY="$(op read 'op://Personal/opencode/api key')"
```
然后再运行脚本。

---

## 2. OpenCode 1.14 → 1.17 关键差异

本重建方案基于 1.17+ 的新能力，旧版请先升级：

| # | 1.14 | 1.17 |
|---|---|---|
| 1 | 仅 JSON | **JSONC 支持**（模板可加注释） |
| 2 | 单一 opencode.json | **多配置合并**（后覆盖前，非冲突键保留） |
| 3 | 需 `envsubst` 注入 secret | **原生 `{env:XX}` / `{file:XX}` 变量引用** |
| 4 | local plugin 路径 | **npm plugin 自动安装**（Bun 装到 `~/.cache/opencode/node_modules/`） |
| 5 | `webfetch` 仅全局开关 | **按 URL glob 匹配**（完美对应 `WebFetch(domain:)`） |
| 6 | `tools` boolean 字段 | **`permission` 整合**；新增 `disabled_providers` / `enabled_providers` / `subtask` |

---

## 3. 环境清单（脚本会校验）

```bash
opencode --version    # 必须 1.17.x 或更高
rtk --version         # 推荐 0.38.x
node --version        # ≥ 18
jq --version          # ≥ 1.6
brew --version
```

如果任一缺失，脚本会打印明确错误并提示安装命令，**不会**自动 `brew install` 所有依赖（仅 rtk 例外，因为 rtk 是本环境核心工具且无副作用）。

---

## 4. 字段映射总表

| 源机器路径 | 目标机器路径 | 操作 |
|---|---|---|
| `~/.claude/CLAUDE.md` | `~/.config/opencode/AGENTS.md` | 复制（去掉 `@RTK.md` 引用行） |
| `~/.claude/RTK.md` | `~/.config/opencode/RTK.md` | 复制 |
| caveman SKILL.md 规则段 | `~/.config/opencode/caveman-rules.md` | 抽取精简版 |
| 引用 | `opencode.jsonc` → `instructions: ["AGENTS.md","RTK.md","caveman-rules.md"]` | — |
| `~/.claude/settings.json` env | `opencode.jsonc` → `provider.*.options.{apiKey,baseURL}` | 用 `{env:XX}` 占位符 |
| `~/.claude/settings.local.json` bash 白名单 | `opencode.jsonc` → `permission.bash` | 合并去重 |
| `~/.claude/settings.local.json` WebFetch 白名单 | `opencode.jsonc` → `permission.webfetch` | **1.17 新能力**：URL glob 匹配 |
| `~/.claude/settings.local.json` WebSearch | `opencode.jsonc` → `permission.websearch: "allow"` | 翻译 |
| `~/.claude/commands/fix-ci.md` | `~/.config/opencode/commands/fix-ci.md` | 直接复制 |
| `~/.claude/agents/*.md`（7 个） | `~/.config/opencode/agents/*.md` | **必须复制**（复数目录） |
| `~/.claude/skills/**`（9 个）+ `~/.agents/skills/**`（4 个） + caveman 6 sub-skill | `~/.config/opencode/skills/**/SKILL.md` | **方案 C：全量独立复制 19 个**（含 shadcn 7 个伴生文件 + caveman-compress 3 个 + vercel-react-best-practices 3 个） |
| caveman 主 skill（intensity 6 等级） | **跳过** | 内容已被 `caveman-rules.md`（通过 `instructions` 加载）覆盖，避免重复占 context |
| `~/.config/opencode/plugins/caveman/*` | 同路径 | 复制（local plugin） |
| `~/.config/opencode/plugins/rtk.ts` | 同路径 | 复制 |
| `~/.config/caveman/config.json` | 同路径 | 复制 |
| `~/.claude/plugins/cache/karpathy-skills/.../skills/karpathy-guidelines/SKILL.md` | `~/.config/opencode/skills/karpathy-skills/SKILL.md` | 复制（归入主 skills 目录） |
| `~/.claude/plugins/installed_plugins.json`（12 项） | `~/.config/opencode/INSTALLED_CLAUDE_PLUGINS_NOTE.md` | 翻译表 |
| `~/.claude/mcp.json`（ruflo） | **不写入** | 按用户决策丢弃 |
| `~/.claude/statusline-command.sh` | **不移植** | OpenCode 1.17 无此钩子 |
| `~/.claude/hooks/*` | **不移植** | OpenCode plugin 事件模型不同 |

---

## 4.1 Skill 发现规则与方案 C 必要性

OpenCode 1.17 自动从以下位置发现 skills：

| 路径 | 范围 | 状态（本机） |
|---|---|---|
| `~/.config/opencode/skills/<name>/SKILL.md` | OpenCode 全局 | ✅ 方案 C 写到这里 |
| `~/.claude/skills/<name>/SKILL.md` | Claude 兼容全局 | ✅ OpenCode 自动发现 |
| `~/.agents/skills/<name>/SKILL.md` | Agent 兼容全局 | ✅ OpenCode 自动发现 |
| `.opencode/skills/<name>/SKILL.md` | 项目级 | — |
| `.claude/skills/<name>/SKILL.md` | 项目级 Claude 兼容 | — |
| `.agents/skills/<name>/SKILL.md` | 项目级 Agent 兼容 | — |

**注意**：`~/.claude/plugins/cache/<plugin>/<ver>/skills/` **不在** OpenCode 自动发现列表里。

这是方案 C 的必要性：
- `~/.claude/skills/` 9 个 + `~/.agents/skills/` 4 个 = **13 个** 已被 OpenCode 自动发现
- caveman 插件的 7 个 skill 在 `~/.claude/plugins/cache/caveman/.../skills/`，**OpenCode 看不到**
- 方案 C 把 13 + 6（跳过 caveman 主 skill）= **19 个** 全量复制到 `~/.config/opencode/skills/`
- 优点：完全摆脱 `~/.claude/` 依赖；OpenCode-only 机器可独立工作；caveman sub-skill 也能被加载
- 缺点：磁盘约 +300 KB；如果修改 `~/.claude/skills/` 那份，`~/.config/opencode/skills/` 不会自动同步

### Skill frontmatter 兼容性

OpenCode 1.17 只识别以下 5 个字段，其他被静默忽略：

```yaml
name: ...           # 必填，1-64 字符，^[a-z0-9]+(-[a-z0-9]+)*$，必须匹配目录名
description: ...    # 必填，1-1024 字符
license: ...        # 可选
compatibility: ...  # 可选
metadata: ...       # 可选，string-to-string map
```

本机所有 19 个 skill 全部通过校验。**唯一不完美项**：`shadcn` 含 Claude 专属字段 `user-invocable: false` 和 `allowed-tools: ...`，OpenCode 忽略。如需"隐藏 shadcn 防止 LLM 误触发"，加 `permission.skill` 规则：

```jsonc
"permission": { "skill": { "*": "allow", "shadcn": "deny" } }
```

---

## 5. Claude 插件 → OpenCode 等价物表

完整版见脚本生成的 `~/.config/opencode/INSTALLED_CLAUDE_PLUGINS_NOTE.md`。摘要：

### 5.1 有等价物

| Claude 插件 | OpenCode 处理 |
|---|---|
| `context7` | `mcp.context7` = `npx -y @upstash/context7-mcp` |
| `playwright` | `mcp.playwright` = `npx -y @playwright/mcp@latest` |
| `chrome-devtools-mcp` | `mcp.chrome-devtools` = `npx -y chrome-devtools-mcp@latest` |
| `andrej-karpathy-skills` 1.0.0 | 复制 SKILL.md 到 `~/.agents/skills/karpathy-skills/` |
| `caveman` | local plugin `~/.config/opencode/plugins/caveman/` |

### 5.2 跳过 / 记录名

| Claude 插件 | 替代方案 |
|---|---|
| `claude-code-setup` | OpenCode 自带，无需 |
| `superpowers` | 用 `general-purpose` subagent |
| `frontend-design` | `vercel-react-best-practices` skill 部分覆盖 |
| `claude-md-management` | OpenCode 用 `instructions` 字段 |
| `code-review` | 用 `general-purpose` subagent |
| `code-simplifier` | 自写 `/simplify` 命令 |
| `prisma` | `prisma-postgres` skill 覆盖 |

### 5.3 不移植

| 项目 | 原因 |
|---|---|
| `mcp.json` ruflo | 用户决策丢弃 |
| `statusline-command.sh` | OpenCode 1.17 无 statusline 钩子 |
| Claude Code hooks | plugin 事件模型不同 |

---

## 6. 权限翻译（settings.local.json → opencode.jsonc 1.17）

源 `~/.claude/settings.local.json` 的 `allow` 列表，翻译为 OpenCode 1.17 的 `permission` 块：

### 6.1 bash 规则

```jsonc
"bash": {
  "*": "ask",
  // settings.local.json 中明确允许的：
  "node *": "allow",              // Bash(node *)
  "brew list *": "allow",         // Bash(brew list *)
  "brew uninstall *": "allow",    // Bash(brew uninstall *)
  "brew cleanup *": "allow",      // Bash(brew cleanup *)
  "npm search *": "allow",        // Bash(npm search *)
  "npm view *": "allow",          // Bash(npm view *)
  "rtk *": "allow",               // Bash(rtk ls *) / --version / gain * / read *
  // 原 opencode.json 中已存在的：
  "bun *": "allow", "docker *": "allow", "git *": "allow",
  "npm *": "allow", "npx *": "allow", "pip *": "allow",
  "pnpm *": "allow", "python *": "allow", "yarn *": "allow",
  // 通用 read-only 检查：
  "opencode --version": "allow",
  "opencode --help":    "allow"
}
```

### 6.2 webfetch / websearch

```jsonc
"webfetch": {
  "github.com":                "allow",  // WebFetch(domain:github.com)
  "mcpslim.github.io":         "allow",  // WebFetch(domain:mcpslim.github.io)
  "raw.githubusercontent.com": "allow"   // WebFetch(domain:raw.githubusercontent.com)
},
"websearch": "allow"                    // WebSearch
```

### 6.3 edit / external_directory

沿用原 `opencode.json`：
```jsonc
"edit": "allow",
"external_directory": {
  "*":              "ask",
  "~/Documents/**": "allow",
  "~/Projects/**":  "allow"
}
```

---

## 7. 逐步操作

### 7.1 把 bundle 同步到目标机器

```bash
# 方式 1: rsync
rsync -avz /path/to/opencode-bootstrap/ user@target:~/opencode-bootstrap/

# 方式 2: 打包后 scp
tar czf opencode-bootstrap.tgz opencode-bootstrap/
scp opencode-bootstrap.tgz user@target:~/
ssh user@target "tar xzf opencode-bootstrap.tgz"
```

### 7.2 在目标机器 export env

```bash
ssh user@target
cd ~/opencode-bootstrap

export OPENCODE_MODEL="minimax/MiniMax-M2.7"
export OPENCODE_SMALL_MODEL="minimax/MiniMax-M2.7-highspeed"
export OPENCODE_API_KEY="sk-..."
export OPENCODE_BASE_URL="https://api.x6m6x.com/v1"
export SENSE_API_KEY="sk-..."
export SENSE_BASE_URL="https://token.sensenova.cn/v1"
```

### 7.3 执行脚本

```bash
bash bootstrap.sh
```

脚本会：
1. 前置检查（拒绝 macOS 以外的 OS、缺工具、缺 env、root 运行）
2. 备份当前 `~/.config/opencode/` 等到 `~/opencode-bootstrap-backup-<ts>/`
3. 建目录树（含 `skills/`）
4. 校验/安装 rtk
5. 写 3 个分文件指令
6. 写 `opencode.jsonc`（含 `{env:XX}` 占位符）
7. 复制 7 个 agents
8. 复制 19 个 skills（含 shadcn 等伴生文件，跳过 caveman 主 skill）
9. 复制 commands（caveman 3 个 + fix-ci 1 个）
10. 复制 2 个 local plugin
11. 跳过手动 npm install（1.17 由 Bun 自动管）
12. 复制 caveman runtime config + karpathy skill
13. 写 Claude 插件翻译表
14. 跑 10 项验证

### 7.4 smoke 测试

```bash
opencode                      # 进入 TUI
/caveman                      # 应切换模式
/caveman off                  # 关闭
/skill list                   # 期望看到 19 个 skill（9 用户级 Claude + 4 agents + 6 caveman sub-skill）
@backend-architect 你好       # 验 agent 加载
use the context7 tool to fetch react docs   # 验 MCP
```

---

## 8. 10 项验证清单

```bash
[1]  opencode --version | grep -qE '^1\.1[7-9]'
[2]  rtk --version | grep -qE '^rtk(\.| )?0\.3[8-9]'
[3]  jq -e . ~/.config/opencode/opencode.jsonc
[4]  jq -e '.instructions | contains(["AGENTS.md","RTK.md","caveman-rules.md"])' \
        ~/.config/opencode/opencode.jsonc
[5]  ls ~/.config/opencode/agents/*.md | wc -l | grep -q '^7$'
[6]  ls ~/.config/opencode/commands/*.md | wc -l | grep -qE '^[3-9]$'
[7]  ls -d ~/.config/opencode/skills/*/ | wc -l | grep -q '^19$'   # 方案 C 验收
[8]  test -f ~/.config/opencode/plugins/caveman/plugin.js
[9]  test -f ~/.config/opencode/plugins/rtk.ts
[10] for f in AGENTS RTK caveman-rules; do test -f ~/.config/opencode/$f.md; done
```

全部通过即为成功。

---

## 9. 回滚方案

脚本在第 2 步做完整备份。回滚一行：

```bash
rsync -a --delete ~/opencode-bootstrap-backup-<ts>/opencode/ ~/.config/opencode/
# 同时回滚 caveman runtime：
rsync -a ~/opencode-bootstrap-backup-<ts>/config/caveman/ ~/.config/caveman/
# 回滚 karpathy skill：
rsync -a ~/opencode-bootstrap-backup-<ts>/agents/skills/karpathy-skills/ ~/.agents/skills/karpathy-skills/
```

如果只想回滚 opencode.jsonc（保留其余配置）：

```bash
cp ~/opencode-bootstrap-backup-<ts>/opencode/opencode.jsonc ~/.config/opencode/opencode.jsonc
```

---

## 10. 已知差异 / 局限

| 项 | Claude Code | OpenCode 1.17 | 影响 |
|---|---|---|---|
| 自定义 statusline | `~/.claude/statusline-command.sh` | 不支持 | 无 caveman badge 显示（次要） |
| `WebFetch(domain:)` 嵌套规则 | 数组支持 | 顶级 URL glob | 复杂嵌套需重写 |
| `SessionStart` / `UserPromptSubmit` hook | 支持 | 通过 plugin `session_start` / `user_message` 事件 | caveman 已翻译 |
| `~/.claude/hooks/*` 其他钩子 | 全部支持 | 仅 plugin hooks 覆盖 | 部分钩子语义不同 |
| 项目级 `.claude/settings.local.json` | 支持 | 项目级 `opencode.json` 替代 | 迁移：把 `.claude/settings.local.json` 翻译进项目 `opencode.json` 的 `permission` |

---

## 11. 升级路径（旧 1.14 → 1.17）

如果你已经在目标机器上有 OpenCode 1.14 配置，升级到 1.17 后**不需要重建**：

```bash
brew upgrade opencode   # 或 npm i -g opencode-ai@latest

# 手动改 ~/.config/opencode/opencode.json → .jsonc 重命名（可选）
mv ~/.config/opencode/opencode.json ~/.config/opencode/opencode.jsonc

# 如果以前用 envsubst 注入 secret，把 apiKey 改为：
#   "{env:OPENCODE_API_KEY}"
#   "{file:~/.secrets/opencode-key}"

# 如果启用了 webfetch 域名白名单，把 WebFetch(domain:foo.com) 翻译为：
#   "webfetch": { "foo.com": "allow" }
```

---

## 12. 附录 A — 文件清单

详见 bundle 根目录的 `tree` 输出。

## 13. 附录 B — FAQ

**Q: 脚本会 rm -rf 吗？**
A: **不会**。脚本只做 mkdir / cp / install；任何写覆盖都先备份。

**Q: 可以二次运行吗（幂等）？**
A: 可以。每次都会做新备份覆盖。3 个指令文件会被覆盖；agents/commands/plugins 同名文件会被覆盖；多出的文件保留。

**Q: 我有多个 provider，可以扩展模板吗？**
A: 可以。在 `templates/opencode.jsonc.template` 的 `provider` 块加新 provider，对应新增 env 变量即可。

**Q: agent 数量从 7 个变多/少了怎么办？**
A: 脚本硬编码 7 个 agent 校验。增减 agent 时同步更新 `bootstrap.sh` 中的 `[[ "$count" -eq 7 ]]` 行。

**Q: `~/.claude/settings.local.json` 是机器特定的（git worktree 白名单），能否单独维护？**
A: 是。把它从 bundle 抽离，作为 `~/personal-machine-overrides.jsonc` 通过 `OPENCODE_CONFIG` 环境变量加载：
```bash
export OPENCODE_CONFIG=~/personal-machine-overrides.jsonc
```

---

*文档生成时间：源机器快照*
*OpenCode 版本：1.17+*
*文档版本：v4（locked）*