# local-dev-env

[English](README.md) | [简体中文](README.zh-CN.md)

**A lightweight, cross-platform (Windows / macOS / Linux) AI Agent Skill & Plugin that inspects both software toolchains and hardware to maintain a token-efficient (`< 2 KB`) local environment baseline across all your projects — with privacy-safe defaults.**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Cross-Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-blue.svg)](#cross-platform-software--hardware-coverage)
[![Zero Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen.svg)](#deep-hardware-inspection)
[![Read-Only](https://img.shields.io/badge/safety-read--only-success.svg)](#privacy--safety-by-design)

---

## Why This Exists

Every time an AI coding agent starts a new conversation or switches repositories, it burns turns and tokens re-probing both **software** (`node -v`, `python --version`, `dotnet --info`, shell quirks, package managers) and **hardware** (OS build, CPU/RAM, active GPU, monitors, disk layout) — and rediscovering machine-specific caveats.

**`local-dev-env`** solves this with a minimal **two-tier context design** that works on **Windows, macOS, and Linux**:

| Layer | Size | Context Cost | What It Covers |
| :--- | :--- | :--- | :--- |
| **Compact Baseline** (`rules/AGENTS.md`) | `< 2 KB` | ~300–450 tokens | Always-on snapshot of **both software & hardware** (OS, shell quirks, toolchains, CLIs, GPUs, browsers, critical caveats) |
| **Full Profile** (`DEV_ENVIRONMENT.md`) | ~3–5 KB | **0 tokens until read** | Exact binary paths, detailed hardware summary, installed plugins, and troubleshooting notes (plain-text pointer — never auto-inlined) |
| **Deep Hardware Probe** (`scripts/hardware-probe.ps1` + native macOS/Linux recipes) | 32 KB | **0 tokens until run** | On-demand deep hardware & disk inspection returning privacy-redacted structured data without writing files to your workspace |

---

## Cross-Platform Software & Hardware Coverage

- **Software Inspection (Windows / macOS / Linux)**:
  - OS version/build, default & installed shells (`PowerShell 5.1`, `pwsh`, `bash`, `zsh`), terminal quirks, package managers (`winget`, `brew`, `apt`, etc.)
  - Runtimes & toolchains: Node.js / npm / pnpm / yarn / bun, Python / pip / py / uv, .NET SDKs & runtimes, Go, Rust, Java, C/C++ / Visual Studio / Xcode, Docker, WSL
  - Core CLIs (`git`, `gh`, `7z`, `ffmpeg`, `sqlite3`, `adb`, `rg`, `fd`, `dust`, `jq`, etc.), browsers, and global agent plugins (names only — zero secrets)
- **Hardware Inspection (Windows / macOS / Linux)**:
  - CPU & cache hierarchy, motherboard/BIOS, RAM modules & capacity, GPUs & VRAM (including 64-bit registry VRAM fix on Windows beyond WMI's 4 GB cap), monitors/EDID, disks/partitions/volumes, network adapters, and battery health
  - **Windows** ships with a bundled zero-dependency PowerShell 5.1 JSON collector (`scripts/hardware-probe.ps1`); **macOS** and **Linux** use zero-dependency native commands (`system_profiler`, `sysctl`, `lscpu`, `lspci`, `lsblk`, `free`, `df`).

---

## For AI Agents: Direct Install & Verify

If you are an AI agent (Antigravity, DeepSeek Harness, Codex, Claude Code, ZCode, OpenCode, Cursor, Gemini CLI) installing this repository for a user, run the matching command below, verify discovery, and follow [`SKILL.md`](SKILL.md) to probe the local machine:

### Antigravity (Native Global Plugin)
```bash
git clone https://github.com/GitRuozhi/local-dev-env.git ~/.gemini/config/plugins/local-dev-env
```
*Windows PowerShell:*
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.gemini\config\plugins\local-dev-env"
```
> **Verify**: Antigravity auto-discovers `plugin.json` and `rules/AGENTS.md`. Start a new turn or check Plugins to confirm `local-dev-env` is active; the agent will automatically bootstrap the local software + hardware baseline.

### DeepSeek Harness (DSH)
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.dsh\skills\local-dev-env"
```
> **Verify**: Refresh or open a session and confirm `local-dev-env` appears in DSH's active skill catalog.

### Codex
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.codex\skills\local-dev-env"
```
> **Verify**: Start a new session and confirm `local-dev-env` appears in the discovered skills list.

### Claude Code
```bash
git clone https://github.com/GitRuozhi/local-dev-env.git ~/.claude/skills/local-dev-env
```
> **Verify**: Start a new session and confirm `local-dev-env` is listed among available skills.

### ZCode / Grok / OpenCode / Other `SKILL.md`-Compatible Agents
Clone into your agent's `skills/local-dev-env` directory — [`SKILL.md`](SKILL.md) sits at the repository root for zero-config discovery.

### Sharing One Local Profile Across Multiple Agents
Keep **one** local installation (for example `~/.gemini/config/plugins/local-dev-env/`) and add a 2-line pointer in other agents' global instruction files (`~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, etc.) so every agent reads and refreshes the exact same machine baseline.

---

## Deep Hardware Inspection

On **Windows**, run the bundled **zero-dependency, strictly read-only** PowerShell 5.1 probe directly (no Python, no external binaries, writes zero files):

```powershell
# Default (privacy-safe): redacts usernames, serial numbers, MACs, and IPs
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1

# Optional (local-only): include raw local identifiers
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1 -IncludeSensitive
```

### JSON Output Schema & Redacted Field Paths
The probe prints a single valid JSON object to stdout:
- **Top-level keys**: `ScannedAt`, `Computer`, `PhysicalDisks`, `OsDisks`, `Partitions`, `LogicalVolumes`, `DiskDrives`, `NetworkDisks`, `Hardware`, `Warnings`
- **`Hardware` sections**: `ComputerSystem`, `OperatingSystem`, `Bios`, `BaseBoard`, `Processors`, `CpuCaches`, `MemoryArrays`, `MemoryDevices`, `PageFileSettings` / `PageFileUsages`, `VideoControllers`, `Monitors`, `NetworkAdapters`, `Batteries`
- **Automatically redacted to `[REDACTED]` by default** (when non-empty):
  - `Hardware.ComputerSystem.UserName`
  - `Hardware.BaseBoard.SerialNumber`
  - `PhysicalDisks[*].SerialNumber`
  - `Hardware.MemoryDevices[*].SerialNumber`
  - `LogicalVolumes[*].VolumeSerialNumber`
  - `LogicalVolumes[*].ProviderName` & `NetworkDisks[*].ProviderName`
  - `Hardware.NetworkAdapters[*].MacAddress`
  - `Hardware.NetworkAdapters[*].IPv4Addresses` / `IPv6Addresses` / `DnsServers` / `DefaultGateways`

On **macOS / Linux**, follow the native zero-dependency commands documented in [`SKILL.md`](SKILL.md).

---

## Privacy & Safety by Design

- **Zero personal data in this repository**: Ships only clean generic templates; `DEV_ENVIRONMENT.md` and generated snapshots are `.gitignore`d so machine-local facts are never accidentally committed.
- **Privacy-safe hardware probing by default**: Sensitive identifiers (username, serial numbers, MACs, IPs, gateways, DNS, share paths) are replaced with `[REDACTED]` unless `-IncludeSensitive` is explicitly passed.
- **Strictly read-only**: Never modifies system settings, disks, or project files.
- **Multi-machine safe**: Hostname mismatch detection ensures a snapshot from Machine A is automatically re-probed on Machine B while preserving hand-written machine caveats.

---

## Repository Structure

```text
local-dev-env/
├── plugin.json                # Antigravity global plugin manifest
├── .claude-plugin/plugin.json # Claude Code plugin manifest
├── SKILL.md                   # Universal Agent Skill (cross-platform software & hardware workflow)
├── rules/AGENTS.md            # Compact always-on baseline template (<2 KB)
├── scripts/
│   └── hardware-probe.ps1     # Zero-dependency, privacy-safe Windows hardware JSON probe
├── .gitignore                 # Keeps generated machine-local files out of Git
├── README.md                  # English documentation (AI-first + human-friendly)
├── README.zh-CN.md            # Chinese documentation
└── LICENSE                    # MIT
```

---

## Contributing

Issues and PRs from both humans and AI agents are welcome! High-impact contribution ideas:
- Zero-dependency `scripts/hardware-probe.sh` for **macOS** and **Linux** outputting the same privacy-safe JSON schema.
- Install & verification snippets for additional AI coding agents.
- Edge-case improvements for WSL2, containers, virtual GPUs, and enterprise proxies.

Licensed under the [MIT License](LICENSE).
