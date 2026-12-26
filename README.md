# local-dev-env

[English](README.md) | [简体中文](README.zh-CN.md)

**Cross-platform (`Windows` / `macOS` / `Linux`) AI Agent Skill & Plugin that inspects both software toolchains and hardware to keep a tiny (`< 2 KB`) per-machine baseline across all projects — zero redundant probing, privacy-safe by default.**

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-blue.svg)](#what-it-inspects)
[![Read-Only](https://img.shields.io/badge/safety-read--only-success.svg)](#privacy--safety)

## How It Works (Two-Tier Context)

| File | Always-On Cost | Purpose |
| :--- | :--- | :--- |
| `rules/AGENTS.md` | `< 2 KB` (~350 tokens) | Compact **software + hardware** baseline (auto-refreshes on upgrades, host change, or >30 days) |
| `DEV_ENVIRONMENT.md` | **0 tokens** (on demand) | Exact binary paths, full hardware summary, installed plugins, and machine caveats (gitignored) |
| `scripts/hardware-probe.ps1` | **0 tokens** (on demand) | Zero-dependency Windows PowerShell 5.1 read-only hardware JSON probe (macOS/Linux use native commands in [`SKILL.md`](SKILL.md)) |

## What It Inspects

- **Software**: OS & shell quirks (`PowerShell 5.1`, `pwsh`, `bash`, `zsh`), package managers, runtimes (Node/pnpm, Python/pip/uv, .NET, Go, Rust, Java, C/C++, Docker, WSL), CLIs (`git`, `gh`, `7z`, `ffmpeg`, `adb`, etc.), browsers, and global agent plugins (names only).
- **Hardware**: CPU & caches, motherboard/BIOS, RAM, GPUs & VRAM (with 64-bit registry VRAM fix on Windows), monitors/EDID, disks/volumes, network adapters, and battery.

## Install (For AI Agents & Humans)

```powershell
# Antigravity (native global plugin)
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.gemini\config\plugins\local-dev-env"

# DeepSeek Harness (DSH)
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.dsh\skills\local-dev-env"

# Codex / Claude Code / ZCode / Grok / OpenCode (any SKILL.md agent)
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.codex\skills\local-dev-env"
# macOS / Linux example (Antigravity or Claude Code):
# git clone https://github.com/GitRuozhi/local-dev-env.git ~/.claude/skills/local-dev-env
```

**Verify & Bootstrap**: Start or refresh a session, confirm `local-dev-env` appears in your agent's skill/plugin list, then ask the agent to initialize/refresh the local dev environment (follows [`SKILL.md`](SKILL.md)). To share one baseline across multiple agents on the same machine, point other agents' global rules (`AGENTS.md` / `CLAUDE.md`) to your single installed copy.

## Deep Hardware Probe (Windows)

```powershell
# Default (privacy-safe): redacts username, serial numbers, MACs, and IPs
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1

# Local-only raw identifiers (optional):
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1 -IncludeSensitive
```

Emits one valid JSON object to stdout (`Hardware` includes `ComputerSystem`, `OperatingSystem`, `Bios`, `BaseBoard`, `Processors`, `CpuCaches`, `MemoryArrays`, `MemoryDevices`, `PageFileSettings`/`PageFileUsages`, `VideoControllers`, `Monitors`, `NetworkAdapters`, `Batteries`, alongside top-level `PhysicalDisks`, `Partitions`, `LogicalVolumes`, `DiskDrives`).

**Default `[REDACTED]` paths** (when non-empty):
`Hardware.ComputerSystem.UserName`, `Hardware.BaseBoard.SerialNumber`, `PhysicalDisks[*].SerialNumber`, `Hardware.MemoryDevices[*].SerialNumber`, `LogicalVolumes[*].VolumeSerialNumber`, `LogicalVolumes[*].ProviderName`, `NetworkDisks[*].ProviderName`, `Hardware.NetworkAdapters[*].MacAddress`, `Hardware.NetworkAdapters[*].IPv4Addresses` / `IPv6Addresses` / `DnsServers` / `DefaultGateways`.

## Privacy & Safety

- **Zero personal data shipped**: Templates only; `DEV_ENVIRONMENT.md` and snapshots are `.gitignore`d.
- **Read-only & redacted by default**: No system mutations, no workspace files created, sensitive hardware/network IDs redacted automatically.
- **Multi-machine safe**: Hostname mismatch triggers a clean re-probe while preserving hand-written caveats.

## Contributing

Licensed under [MITNC-1.1](LICENSE). PRs from humans and AI agents welcome — especially a zero-dependency `scripts/hardware-probe.sh` for macOS/Linux matching the same privacy-safe JSON schema.
