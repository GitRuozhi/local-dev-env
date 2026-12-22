# local-dev-env

[English](README.md) | [简体中文](README.zh-CN.md)

**一个轻量、跨 Agent 通用的开发技能与插件：让 AI 跨项目自动记住精简版「本机开发环境快照」（< 2 KB），避免每次开新对话都重复探测工具链；同时内置零依赖、默认脱敏的 Windows 硬件与存储空间（Storage Spaces）JSON 体检脚本。**

---

## 解决什么问题

每次新开对话或切换仓库，AI 往往都要重新跑一遍 `node -v`、`python --version`、`dotnet --info`、Shell 语法试错和硬件检查，既耗时间又浪费上下文。

**`local-dev-env`** 采用 **两层上下文设计**，在「省 Token」与「信息全」之间取得平衡：

| 层级 | 大小 | 上下文开销 | 作用 |
| :--- | :--- | :--- | :--- |
| **精简常驻卡**（`rules/AGENTS.md`） | `< 2 KB` | 约 300–450 tokens | 记录 OS、Shell 坑点、常用运行时版本、CLI、GPU、浏览器和关键避坑；超过 30 天、换机名或升级工具后自动刷新 |
| **完整明细**（`DEV_ENVIRONMENT.md`） | 约 3–5 KB | **平时 0 占用（按需读取）** | 存放精确路径、插件列表与详细备忘（纯文本指针，不会自动内联展开） |
| **硬件体检脚本**（`scripts/hardware-probe.ps1`） | 32 KB | **平时 0 占用（按需运行）** | 零依赖原生 PowerShell 5.1 只读脚本，输出 13 大类硬件 + Windows 存储空间拓扑的结构化 JSON |

---

## 一键安装（支持主流 AI Agent）

### Antigravity（原生全局插件）
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.gemini\config\plugins\local-dev-env"
```

### DeepSeek Harness (DSH)
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.dsh\skills\local-dev-env"
```

### Codex / Claude Code / ZCode / Grok / OpenCode
直接克隆到对应 Agent 的 `skills/local-dev-env` 目录即可（根目录自带标准 [`SKILL.md`](SKILL.md)）：
```powershell
# Codex
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.codex\skills\local-dev-env"

# Claude Code
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.claude\skills\local-dev-env"
```

安装完成后，只需对 Agent 说一句 **「初始化/刷新本机开发环境」**，它就会自动探测当前机器并原地生成你的私有环境基线。

---

## Windows 零依赖硬件与存储空间体检

需要深度排查显卡/大显存（已通过注册表 64 位字段修复 WMI 4 GB 上限）、显示器 EDID、物理磁盘、卷或 Windows Storage Spaces（子系统/存储池/分层/虚拟磁盘）时，直接运行：

```powershell
# 默认安全模式：自动脱敏序列号、MAC 地址与 IP 地址
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1

# 仅限本地排障需要原始序列号/IP 时：
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1 -IncludeSensitive
```

---

## 隐私与安全设计

- **仓库不含任何个人或特定机器信息**：仅分发通用模板，本机生成的 `DEV_ENVIRONMENT.md` 等文件均已写入 `.gitignore`。
- **默认脱敏**：`scripts/hardware-probe.ps1` 默认将硬盘/内存/主板序列号、卷序列号、MAC、IPv4/IPv6、网关与 DNS 替换为 `[REDACTED]`，防止硬件敏感标识误入云端对话或 Issue。
- **严格只读**：不修改系统配置或存储池结构，不在当前项目目录写入任何导出文件。
- **多电脑隔离**：通过主机名校验与 `.gitignore` 防止 A 电脑环境信息串台到 B 电脑，刷新时自动保留手动记录的机器避坑条目。

---

## 欢迎共建

采用 [MIT 协议](LICENSE) 开源，欢迎开发者与 AI Agent 一起提交 PR（例如补充 macOS/Linux 零依赖硬件体检脚本 `hardware-probe.sh`、更多 Agent 适配与边界修复）。
