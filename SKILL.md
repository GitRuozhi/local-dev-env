---
name: local-dev-env
description: Maintain a lightweight, per-machine development environment baseline (<2 KB compact summary + on-demand DEV_ENVIRONMENT.md) across all projects, and run a zero-dependency, privacy-safe Windows hardware & Storage Spaces JSON probe when deep system inspection is needed. Use automatically when setting up a new machine, when the local snapshot is uninitialized/stale (>30 days)/mismatched host, after installing or upgrading dev toolchains, when the user asks to inspect or refresh the local dev environment, or when diagnosing Windows hardware, GPUs, monitors, disks, or Storage Spaces topology.
---

# local-dev-env

Stop repeating `node -v`, `python --version`, `dotnet --info`, shell checks, and hardware queries in every new conversation or repository. Keep one tiny, machine-local baseline (<2 KB) for quick awareness and one on-demand reference (`DEV_ENVIRONMENT.md`) for full paths and caveats — plus a zero-dependency read-only Windows hardware/storage collector.

## Core Architecture (Two-Tier Context Budget)

1. **Compact Always-On Summary (`<2 KB`, ~300–450 tokens)**:
   - Antigravity plugin path: `<plugin-root>/rules/AGENTS.md`
   - Other agents (Codex / Claude Code / Cursor / DSH / OpenCode / ZCode): keep a 2–3 line pointer in your agent's global instructions file pointing to `<install-dir>/DEV_ENVIRONMENT.md`, or keep the compact summary in your machine-local rule file.
   - Contains only high-signal facts: hostname, OS, shell quirks, key runtime versions, CLI highlights, active GPU/browser, and critical caveats.
2. **Full On-Demand Reference (`DEV_ENVIRONMENT.md`)**:
   - Stored in `<install-dir>/DEV_ENVIRONMENT.md` (gitignored; never auto-inlined into every turn).
   - Read only when exact executable paths, installed plugins, or detailed troubleshooting caveats are needed.

## Workflow 1: Bootstrap or Refresh the Dev Environment Snapshot

Run this workflow when:
- `rules/AGENTS.md` is still `UNINITIALIZED TEMPLATE` or `DEV_ENVIRONMENT.md` does not exist yet
- The recorded hostname does not match the current machine
- The snapshot is older than 30 days
- You just installed or upgraded major toolchains/runtimes
- The user explicitly asks to inspect or refresh the local dev environment

### Steps
1. **Probe the current machine directly** using native read-only commands for the host OS (Windows PowerShell / `pwsh`, macOS, or Linux):
   - **OS & Shell**: hostname, OS version/build, default shell & syntax quirks (e.g., Windows PowerShell 5.1 lacks `&&`/`||`), alternative shells (`pwsh`, `zsh`, `bash`), terminal app.
   - **Toolchains & Runtimes** (probe only what is installed): Node.js / npm / pnpm / yarn / bun; Python / pip / py launcher / uv; .NET SDKs / runtimes / global tools; Go; Rust (`rustc`/`cargo`); Java; C/C++ / Visual Studio / Xcode; Docker / WSL.
   - **Key CLIs**: `git`, `gh` (auth status without printing tokens), `7z`, `ffmpeg`, `sqlite3`, `adb`, `rg`, `fd`, `dust`, `jq`, `winapp`, etc.
   - **Hardware & Browsers** (lightweight): active GPU(s), installed browsers (Edge/Chrome/Firefox), system drive free space.
   - **Agent Plugins / Tools**: installed global plugins or MCP servers (names only — never print secrets, tokens, or API keys).
2. **Write or update both files in place**:
   - Update `<install-dir>/DEV_ENVIRONMENT.md` with structured tables of versions, exact paths, and a `## Persistent Machine Caveats` section.
   - If using Antigravity (or a global rule file), update `rules/AGENTS.md` to a compact `<2 KB` summary with `Probed YYYY-MM-DD` and a plain-text pointer to `DEV_ENVIRONMENT.md` (never use auto-expanding `@[...]` includes).
   - **Preserve existing manual caveats**: never delete human-written machine caveats (custom install directories, elevation quirks, Store-managed apps, browser debug flags) when refreshing versions.
3. **Never leak secrets or push local snapshots**:
   - Never record API keys, OAuth tokens, cookies, passwords, or private `.env` values.
   - Never `git add -f` or push machine-local `DEV_ENVIRONMENT.md` or filled-in `rules/AGENTS.md` to a public repo.

## Workflow 2: Deep Windows Hardware & Storage Spaces Probe (On Demand)

When a task on Windows needs detailed hardware, GPU/VRAM, monitor EDID, physical disk, partition, volume, network adapter, battery, or Windows Storage Spaces topology (subsystems, pools, tiers, virtual disks):

Run the bundled **zero-dependency, read-only** PowerShell 5.1 script (`scripts/hardware-probe.ps1`):

```powershell
# Default (privacy-safe): redacts disk/RAM/board serial numbers, MACs, and IP addresses
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "<install-dir>/scripts/hardware-probe.ps1"
```

To include raw local serial numbers, MAC addresses, and IP addresses (only when explicitly needed locally and never shared externally):

```powershell
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "<install-dir>/scripts/hardware-probe.ps1" -IncludeSensitive
```

### Properties of `scripts/hardware-probe.ps1`
- **Zero dependencies**: uses built-in Windows PowerShell 5.1 CIM/WMI/Storage/Net cmdlets only (no Python, no pip packages, no external binaries).
- **Strictly read-only**: performs zero system or storage mutations and writes zero files to the workspace.
- **Structured JSON output**: prints a single valid JSON object to stdout covering `Computer`, `StorageSubsystems`, `PhysicalDisks`, `StoragePools`, `StorageTiers`, `VirtualDisks`, `OsDisks`, `Partitions`, `NetworkDisks`, `LogicalVolumes`, `DiskDrives`, and `Hardware` (`ComputerSystem`, `OperatingSystem`, `Bios`, `BaseBoard`, `Processors`, `CpuCaches`, `MemoryArrays`, `MemoryDevices`, `PageFileSettings`, `PageFileUsages`, `VideoControllers` with registry 64-bit VRAM fix, `Monitors`, `NetworkAdapters`, `Batteries`).
- **Privacy-safe by default**: redacts serial numbers, volume serials, MAC addresses, IPs, gateways, and DNS servers unless `-IncludeSensitive` is explicitly passed.

> On macOS / Linux, skip `scripts/hardware-probe.ps1` and use native read-only commands (`uname`, `sw_vers`, `system_profiler`, `lscpu`, `lsblk`, `df -h`).
