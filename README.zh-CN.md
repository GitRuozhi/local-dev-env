# local-dev-env

[English](README.md) | [简体中文](README.zh-CN.md)

**一个轻量、跨平台（Windows / macOS / Linux）、跨 Agent 通用的开发技能与插件：同时检测本机「软件工具链」与「硬件配置」，跨项目维护一份极精简的环境基线（`< 2 KB`），避免每次开新对话重复探测，默认开启隐私脱敏。**

---

## 解决什么问题

每次新开对话或切换仓库，AI 往往都要重新摸底一遍**软件环境**（`node -v`、`python --version`、`dotnet --info`、Shell 语法限制、包管理器）和**硬件环境**（系统版本、CPU/内存、在线显卡、显示器、磁盘布局），既浪费回合又消耗上下文。

**`local-dev-env`** 采用 **两层上下文设计**，跨 **Windows / macOS / Linux** 通用：

| 层级 | 大小 | 上下文开销 | 覆盖内容 |
| :--- | :--- | :--- | :--- |
| **精简常驻卡**（`rules/AGENTS.md`） | `< 2 KB` | 约 300–450 tokens | **软件 + 硬件**核心基线（OS、Shell 坑点、运行时/CLI 版本、GPU、浏览器、关键避坑）；换机名、升级工具或超 30 天自动刷新 |
| **完整明细**（`DEV_ENVIRONMENT.md`） | 约 3–5 KB | **平时 0 占用（按需读取）** | 精确路径、详细硬件摘要、已装插件与排障备忘（纯文本指针，不会自动内联展开） |
| **深度硬件体检**（Windows 内置 `scripts/hardware-probe.ps1` + macOS/Linux 原生命令） | 32 KB | **平时 0 占用（按需运行）** | 零依赖、只读、默认脱敏的深度软硬件体检，不向当前工作区写垃圾文件 |

### 软件与硬件双重检测范围
- **软件层（跨平台）**：操作系统版本、默认与可用 Shell（PowerShell 5.1 / `pwsh` / `bash` / `zsh`）、包管理器（`winget`/`brew`/`apt` 等）、主流语言运行时与工具链（Node/pnpm、Python/pip/uv、.NET、Go、Rust、Java、C/C++、VS/Xcode、Docker、WSL）、常用 CLI（`git`/`gh`/`7z`/`ffmpeg`/`sqlite3`/`adb` 等）、浏览器及全局插件名称（绝不记录密钥）。
- **硬件层（跨平台）**：CPU 与缓存、主板/BIOS、内存条与容量、GPU 与显存（Windows 下已通过注册表 64 位字段修复 WMI 4 GB 显存上限）、显示器 EDID、磁盘/分区/卷、网卡与电池；Windows 附带零依赖 PowerShell JSON 采集脚本，macOS / Linux 使用系统原生只读命令（`system_profiler`、`sysctl`、`lscpu`、`lspci`、`lsblk` 等）。

---

## 一键安装与验证（支持主流 AI Agent）

### Antigravity（原生全局插件）
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.gemini\config\plugins\local-dev-env"
```
> **安装后验证**：新开一轮对话或在插件页确认 `local-dev-env` 已启用，Agent 会自动探测并生成本机软件 + 硬件基线。

### DeepSeek Harness (DSH)
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.dsh\skills\local-dev-env"
```
> **安装后验证**：刷新或新开会话，确认技能列表中已出现 `local-dev-env`。

### Codex / Claude Code / ZCode / Grok / OpenCode
直接克隆到对应 Agent 的 `skills/local-dev-env` 目录即可（根目录自带标准 [`SKILL.md`](SKILL.md)）：
```powershell
# Codex
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.codex\skills\local-dev-env"

# Claude Code
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.claude\skills\local-dev-env"
```
> **安装后验证**：重启/新开会话，确认可用技能列表中出现 `local-dev-env`，说一句「刷新本机开发环境」即可初始化。

---

## 深度硬件体检与脱敏字段路径

在 **Windows** 上可直接运行内置零依赖、只读 PowerShell 5.1 脚本（无需 Python 或任何外部依赖）：

```powershell
# 默认安全模式：自动脱敏用户名、序列号、MAC 与 IP
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1

# 仅限本地排障需要原始标识时：
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1 -IncludeSensitive
```

### JSON 结构与默认脱敏字段路径（方便 AI 直接解析核验）
- **顶层字段**：`ScannedAt`、`Computer`、`PhysicalDisks`、`OsDisks`、`Partitions`、`LogicalVolumes`、`DiskDrives`、`NetworkDisks`、`Hardware`、`Warnings`
- **`Hardware` 子项**：`ComputerSystem`、`OperatingSystem`、`Bios`、`BaseBoard`、`Processors`、`CpuCaches`、`MemoryArrays`、`MemoryDevices`、`PageFileSettings`/`PageFileUsages`、`VideoControllers`、`Monitors`、`NetworkAdapters`、`Batteries`
- **默认自动脱敏为 `[REDACTED]` 的字段路径**（非空时）：
  - `Hardware.ComputerSystem.UserName`
  - `Hardware.BaseBoard.SerialNumber`
  - `PhysicalDisks[*].SerialNumber`
  - `Hardware.MemoryDevices[*].SerialNumber`
  - `LogicalVolumes[*].VolumeSerialNumber`
  - `LogicalVolumes[*].ProviderName`、`NetworkDisks[*].ProviderName`
  - `Hardware.NetworkAdapters[*].MacAddress`
  - `Hardware.NetworkAdapters[*].IPv4Addresses` / `IPv6Addresses` / `DnsServers` / `DefaultGateways`

---

## 隐私与安全设计

- **仓库零个人信息**：仅分发通用模板，本机生成的 `DEV_ENVIRONMENT.md` 等均已写入 `.gitignore`。
- **默认脱敏**：硬件体检脚本默认隐藏用户名、硬件序列号、MAC、IP、网关与 DNS。
- **严格只读**：不修改系统配置或磁盘结构，不在工作区产生临时导出文件。
- **多电脑隔离**：通过主机名校验防止不同电脑数据串台，刷新时自动保留手动记录的避坑备忘。

---

## 欢迎共建

采用 [MIT 协议](LICENSE) 开源，欢迎人类开发者与 AI Agent 一起提交 PR（例如补充 macOS / Linux 同结构 JSON 硬件体检脚本 `scripts/hardware-probe.sh`、更多 Agent 适配与边界优化）。
