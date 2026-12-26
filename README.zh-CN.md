# local-dev-env

[English](README.md) | [简体中文](README.zh-CN.md)

**跨平台（`Windows` / `macOS` / `Linux`）、跨 Agent 通用的轻量技能与插件：同时检测本机软件工具链与硬件配置，跨项目维护一份 `< 2 KB` 极简环境基线——告别重复摸底，默认隐私脱敏。**

## 两层上下文设计

| 文件 | 常驻开销 | 作用 |
| :--- | :--- | :--- |
| `rules/AGENTS.md` | `< 2 KB`（~350 tokens） | **软件 + 硬件**精简快照（升级工具、换机名或超 30 天自动刷新） |
| `DEV_ENVIRONMENT.md` | **0 占用**（按需读） | 精确路径、详细硬件摘要、插件与避坑备忘（已 `.gitignore`） |
| `scripts/hardware-probe.ps1` | **0 占用**（按需跑） | Windows 零依赖 PowerShell 5.1 只读硬件 JSON 采集（macOS/Linux 用 [`SKILL.md`](SKILL.md) 原生命令） |

## 检测范围

- **软件**：OS 与 Shell 坑点（PowerShell 5.1 / `pwsh` / `bash` / `zsh`）、包管理器、语言运行时（Node/pnpm、Python/pip/uv、.NET、Go、Rust、Java、C/C++、Docker、WSL）、常用 CLI（`git`/`gh`/`7z`/`ffmpeg`/`adb` 等）、浏览器及全局插件名（不记录密钥）。
- **硬件**：CPU 与缓存、主板/BIOS、内存、GPU 与显存（Windows 已修复 WMI 4 GB 显存上限）、显示器 EDID、磁盘/卷、网卡与电池。

## 一键安装

```powershell
# Antigravity（原生全局插件）
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.gemini\config\plugins\local-dev-env"

# DeepSeek Harness (DSH)
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.dsh\skills\local-dev-env"

# Codex / Claude Code / ZCode / Grok / OpenCode（任意支持 SKILL.md 的 Agent）
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.codex\skills\local-dev-env"
```

**验证与初始化**：刷新或新开会话，确认技能/插件列表中出现 `local-dev-env`，让 Agent 刷新本机环境即可（按 [`SKILL.md`](SKILL.md) 执行）。多 Agent 共用时，只保留这一份，在其他 Agent 全局规则里加 2 行指针即可。

## 深度硬件体检（Windows）

```powershell
# 默认安全模式：自动脱敏用户名、序列号、MAC 与 IP
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1

# 仅本地排障需要原始标识时：
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1 -IncludeSensitive
```

直接向 stdout 输出单份标准 JSON（含 `Hardware` 下的 `ComputerSystem`、`OperatingSystem`、`Bios`、`BaseBoard`、`Processors`、`CpuCaches`、`MemoryDevices`、`VideoControllers`、`Monitors`、`NetworkAdapters`、`Batteries` 及顶层 `PhysicalDisks`、`Partitions`、`LogicalVolumes`、`DiskDrives`）。

**默认脱敏为 `[REDACTED]` 的字段路径**（非空时）：
`Hardware.ComputerSystem.UserName`、`Hardware.BaseBoard.SerialNumber`、`PhysicalDisks[*].SerialNumber`、`Hardware.MemoryDevices[*].SerialNumber`、`LogicalVolumes[*].VolumeSerialNumber`、`LogicalVolumes[*].ProviderName`、`NetworkDisks[*].ProviderName`、`Hardware.NetworkAdapters[*].MacAddress`、`Hardware.NetworkAdapters[*].IPv4Addresses` / `IPv6Addresses` / `DnsServers` / `DefaultGateways`。

## 隐私与安全

- **仓库零个人数据**：只含通用模板，生成的 `DEV_ENVIRONMENT.md` 已加入 `.gitignore`。
- **只读 + 默认脱敏**：不改动系统与磁盘，不在工作区产生临时文件，敏感标识默认隐藏。
- **多机隔离**：主机名变化自动重采，刷新时保留手动避坑条目。

采用 [MITNC-1.1 协议](LICENSE)，欢迎开发者与 AI Agent 提交 PR（特别欢迎补充同结构 macOS/Linux `scripts/hardware-probe.sh`）。
