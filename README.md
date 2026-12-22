# local-dev-env

[English](README.md) | [简体中文](README.zh-CN.md)

**A lightweight, cross-agent Skill & Plugin that eliminates redundant local environment probing across projects — plus a zero-dependency, privacy-safe Windows hardware & Storage Spaces JSON probe.**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Zero Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen.svg)](#windows-hardware--storage-spaces-probe)
[![Read-Only](https://img.shields.io/badge/safety-read--only-success.svg)](#privacy--safety-by-design)

---

## Why This Exists

Every time an AI coding agent opens a new conversation or switches repositories, it burns turns and tokens re-running `node -v`, `python --version`, `dotnet --info`, shell checks, GPU checks, and rediscovering machine-specific caveats (like Windows PowerShell 5.1 syntax limits, custom install paths, or elevated vs. non-elevated package managers).

**`local-dev-env`** solves this with a minimal **two-tier context design**:

| Layer | Size | Context Cost | Purpose |
| :--- | :--- | :--- | :--- |
| **Compact Baseline** (`rules/AGENTS.md`) | `< 2 KB` | ~300–450 tokens | Always-on snapshot of OS, shell quirks, toolchains, GPUs, browsers, and critical caveats |
| **Full Profile** (`DEV_ENVIRONMENT.md`) | ~3–5 KB | **0 tokens until read** | Exact binary paths, plugins, and detailed notes (plain-text pointer — never auto-inlined) |
| **Hardware Probe** (`scripts/hardware-probe.ps1`) | 32 KB | **0 tokens until run** | Zero-dependency, read-only Windows PowerShell 5.1 collector returning structured JSON for 13 hardware categories + Storage Spaces topology |

---

## For AI Agents: Direct Install & Bootstrap

If you are an AI agent (Antigravity, Claude Code, Codex, DeepSeek Harness, ZCode, OpenCode, Cursor, Gemini CLI) installing this repository for a user, run the matching command below and then follow [`SKILL.md`](SKILL.md) to probe the local machine:

### Antigravity (Native Global Plugin)
```bash
git clone https://github.com/GitRuozhi/local-dev-env.git ~/.gemini/config/plugins/local-dev-env
```
*Windows PowerShell:*
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.gemini\config\plugins\local-dev-env"
```
> Antigravity automatically discovers `plugin.json` and `rules/AGENTS.md`. On the next turn, the agent probes the local machine and replaces the uninitialized template in place.

### DeepSeek Harness (DSH)
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.dsh\skills\local-dev-env"
```

### Codex
```powershell
git clone https://github.com/GitRuozhi/local-dev-env.git "$env:USERPROFILE\.codex\skills\local-dev-env"
```

### Claude Code
```bash
git clone https://github.com/GitRuozhi/local-dev-env.git ~/.claude/skills/local-dev-env
```

### ZCode / Grok / OpenCode / Other `SKILL.md`-Compatible Agents
Clone into your agent's `skills/local-dev-env` directory — [`SKILL.md`](SKILL.md) sits at the repository root for zero-config discovery.

### Sharing One Local Profile Across Multiple Agents
Keep **one** local installation (for example `~/.gemini/config/plugins/local-dev-env/`) and add a 2-line pointer to other agents' global instruction files (`~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, etc.) so every agent reads and updates the exact same machine baseline.

---

## Windows Hardware & Storage Spaces Probe

Need deep system inspection on Windows (diagnosing GPU/VRAM, monitors, disks, partitions, or Storage Spaces pools/tiers/virtual disks)? Run the bundled read-only script directly — **no Python, no pip packages, no external binaries, no files written to disk**:

```powershell
# Default (privacy-safe): redacts serial numbers, MAC addresses, and IP addresses
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1

# Optional (local-only): include raw serial numbers, MACs, and IP addresses
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\scripts\hardware-probe.ps1 -IncludeSensitive
```

### What the JSON Output Covers
- **Storage & Storage Spaces**: `StorageSubsystems`, `PhysicalDisks`, `StoragePools`, `StorageTiers`, `VirtualDisks`, `OsDisks`, `Partitions`, `NetworkDisks`, `LogicalVolumes`, `DiskDrives`
- **13 Hardware Categories**: `ComputerSystem`, `OperatingSystem` (including activation, power plan, UEFI/Legacy), `Bios`, `BaseBoard`, `Processors`, `CpuCaches`, `MemoryArrays`, `MemoryDevices`, `PageFileSettings` / `PageFileUsages`, `VideoControllers` (with 64-bit registry VRAM fix beyond WMI's 4 GB cap), `Monitors` (EDID via `WmiMonitorID`), `NetworkAdapters`, `Batteries`

---

## Privacy & Safety by Design

- **Zero personal data in this repository**: Ships only clean generic templates; `DEV_ENVIRONMENT.md` and generated snapshots are `.gitignore`d so machine-local facts are never accidentally committed.
- **Privacy-safe hardware probing by default**: `scripts/hardware-probe.ps1` automatically redacts disk/RAM/motherboard serial numbers, volume serials, MAC addresses, IPv4/IPv6 addresses, gateways, and DNS servers as `[REDACTED]` unless `-IncludeSensitive` is explicitly passed.
- **Strictly read-only**: Neither the skill instructions nor `hardware-probe.ps1` mutates system settings, storage structures, or project files.
- **Multi-machine safe**: Hostname mismatch detection ensures a snapshot from Machine A is automatically re-probed when copied to Machine B, while preserving hand-written machine caveats.

---

## Repository Structure

```text
local-dev-env/
├── plugin.json                # Antigravity global plugin manifest
├── .claude-plugin/plugin.json # Claude Code plugin manifest
├── SKILL.md                   # Universal Agent Skill (root-level for 1-command skill install)
├── rules/AGENTS.md            # Compact always-on baseline template (<2 KB)
├── scripts/
│   └── hardware-probe.ps1     # Zero-dependency, privacy-safe Windows hardware & Storage Spaces probe
├── .gitignore                 # Keeps generated machine-local files out of Git
├── README.md                  # English documentation (AI-first + human-friendly)
├── README.zh-CN.md            # Chinese documentation
└── LICENSE                    # MIT
```

---

## Contributing

Issues and PRs from both humans and AI agents are welcome! Ideas for community contributions:
- Zero-dependency `scripts/hardware-probe.sh` for **macOS** (`system_profiler`, `diskutil`) and **Linux** (`lscpu`, `lsblk`, `lspci`, `ip`) matching the same privacy-safe JSON schema.
- Adapters and install snippets for additional AI coding agents.
- Better edge-case handling for WSL2, virtualized GPUs, and enterprise proxies.

Licensed under the [MIT License](LICENSE).
