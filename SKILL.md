---
name: local-dev-env
description: Cross-platform (Windows, macOS, Linux) skill that inspects both software toolchains and hardware to maintain a lightweight per-machine environment baseline (<2 KB compact summary + on-demand DEV_ENVIRONMENT.md) across all projects, with privacy-safe defaults. Use automatically when setting up a new machine, when the local snapshot is uninitialized/stale (>30 days)/mismatched host, after installing or upgrading dev tools or changing hardware, when the user asks to inspect or refresh the local environment, or when diagnosing OS, CPU, GPU, memory, monitor, disk, or network details.
---

# local-dev-env

Stop repeating `node -v`, `python --version`, `dotnet --info`, shell checks, and hardware queries in every new conversation or repository. Keep one tiny, machine-local **software + hardware** baseline (`<2 KB`) for quick awareness and one on-demand reference (`DEV_ENVIRONMENT.md`) for full paths, hardware details, and machine caveats — working across **Windows, macOS, and Linux**.

## Core Architecture (Two-Tier Context Budget)

1. **Compact Always-On Summary (`<2 KB`, ~300–450 tokens)**:
   - Antigravity plugin path: `<plugin-root>/rules/AGENTS.md`
   - Other agents (Codex / Claude Code / Cursor / DSH / OpenCode / ZCode): keep a 2–3 line pointer in your agent's global instructions file pointing to `<install-dir>/DEV_ENVIRONMENT.md`, or keep the compact summary in your machine-local rule file.
   - Contains only high-signal **software + hardware** facts: hostname, OS, shell quirks, key runtime/CLI versions, CPU/RAM/GPU summary, installed browsers, and critical caveats.
2. **Full On-Demand Reference (`DEV_ENVIRONMENT.md`)**:
   - Stored in `<install-dir>/DEV_ENVIRONMENT.md` (gitignored; never auto-inlined into every turn).
   - Read only when exact executable paths, detailed hardware inventory, installed plugins, or troubleshooting caveats are needed.

## Workflow 1: Bootstrap or Refresh Software & Hardware Snapshot (Windows / macOS / Linux)

Run this workflow when:
- `rules/AGENTS.md` is still `UNINITIALIZED TEMPLATE` or `DEV_ENVIRONMENT.md` does not exist yet
- The recorded hostname does not match the current machine
- The snapshot is older than 30 days
- You just installed/upgraded major toolchains or changed hardware
- The user explicitly asks to inspect or refresh the local dev environment

### Steps
1. **Probe both software and hardware directly** using native read-only commands for the host OS:
   - **Software — OS & Shell**: hostname, OS version/build, default shell & syntax quirks (e.g., Windows PowerShell 5.1 lacks `&&`/`||`), alternative shells (`pwsh`, `zsh`, `bash`), terminal app, package managers (`winget`, `brew`, `apt`, `dnf`, `pacman`).
   - **Software — Toolchains & Runtimes** (probe only what is installed): Node.js / npm / pnpm / yarn / bun; Python / pip / py launcher / uv; .NET SDKs / runtimes / global tools; Go; Rust (`rustc`/`cargo`); Java; C/C++ / Visual Studio / Xcode; Docker / WSL.
   - **Software — Key CLIs & Plugins**: `git`, `gh` (auth status without printing tokens), `7z`, `ffmpeg`, `sqlite3`, `adb`, `rg`, `fd`, `dust`, `jq`, `winapp`, browsers (Edge/Chrome/Firefox/Safari), and installed global agent plugins or MCP server names (never print secrets or tokens).
   - **Hardware — Cross-Platform Summary**:
     - **macOS**: `sw_vers`, `sysctl -n machdep.cpu.brand_string hw.memsize`, `system_profiler SPDisplaysDataType SPStorageDataType`, `df -h`
     - **Linux**: `uname -a`, `lscpu`, `free -h`, `lspci | grep -iE 'vga|3d|display'`, `lsblk`, `df -h`
     - **Windows**: `Get-CimInstance` (`Win32_OperatingSystem`, `Win32_Processor`, `Win32_VideoController`), `Get-PSDrive`, or run `scripts/hardware-probe.ps1` (Workflow 2) for deep structured inspection.
2. **Write or update both files in place**:
   - Update `<install-dir>/DEV_ENVIRONMENT.md` with structured software & hardware tables, exact paths, and a `## Persistent Machine Caveats` section.
   - If using Antigravity (or a global rule file), update `rules/AGENTS.md` to a compact `<2 KB` summary with `Probed YYYY-MM-DD` and a plain-text pointer to `DEV_ENVIRONMENT.md` (never use auto-expanding `@[...]` includes).
   - **Preserve existing manual caveats**: never delete human-written machine caveats (custom install directories, elevation quirks, Store-managed apps, browser debug flags) when refreshing.
3. **Privacy & Git safety**:
   - Never record API keys, OAuth tokens, cookies, passwords, serial numbers, or private `.env` values.
   - Never `git add -f` or push machine-local `DEV_ENVIRONMENT.md` or filled-in `rules/AGENTS.md` to a public repo.

## Workflow 2: Deep Hardware & System Inspection (On Demand)

### Windows — Bundled Zero-Dependency JSON Probe (`scripts/hardware-probe.ps1`)
When deep hardware inspection is needed on Windows (CPU/caches, motherboard/BIOS, RAM sticks, GPUs with 64-bit registry VRAM fix, monitor EDID, physical disks, partitions, volumes, network adapters, battery), run the bundled **zero-dependency, strictly read-only** PowerShell 5.1 script:

```powershell
# Default (privacy-safe): redacts usernames, serial numbers, MACs, and IPs
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "<install-dir>/scripts/hardware-probe.ps1"

# Optional (local-only): include raw local identifiers when explicitly needed
powershell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "<install-dir>/scripts/hardware-probe.ps1" -IncludeSensitive
```

#### Key Output Structure & Redacted Field Paths (Default Mode)
The script emits a single valid JSON object to stdout (and writes zero files to disk):
- **Top-level keys**: `ScannedAt`, `Computer`, `PhysicalDisks`, `OsDisks`, `Partitions`, `LogicalVolumes`, `DiskDrives`, `NetworkDisks`, `Hardware`, `Warnings` (plus storage topology fields when present).
- **`Hardware` sub-objects**: `ComputerSystem`, `OperatingSystem`, `Bios`, `BaseBoard`, `Processors`, `CpuCaches`, `MemoryArrays`, `MemoryDevices`, `PageFileSettings`, `PageFileUsages`, `VideoControllers`, `Monitors`, `NetworkAdapters`, `Batteries`.
- **Fields redacted to `[REDACTED]` by default** (when non-empty):
  - `Hardware.ComputerSystem.UserName`
  - `Hardware.BaseBoard.SerialNumber`
  - `PhysicalDisks[*].SerialNumber`
  - `Hardware.MemoryDevices[*].SerialNumber`
  - `LogicalVolumes[*].VolumeSerialNumber`
  - `LogicalVolumes[*].ProviderName` / `NetworkDisks[*].ProviderName`
  - `Hardware.NetworkAdapters[*].MacAddress`
  - `Hardware.NetworkAdapters[*].IPv4Addresses` / `IPv6Addresses` / `DnsServers` / `DefaultGateways`

### macOS & Linux — Native Read-Only Commands
Use native system utilities (`system_profiler`, `sysctl`, `diskutil` on macOS; `lscpu`, `free`, `lspci`, `lsblk`, `ip` on Linux) and omit serial numbers, MAC addresses, and IP addresses unless explicitly requested locally.
