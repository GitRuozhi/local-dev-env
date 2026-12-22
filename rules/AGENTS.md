# Local Machine Snapshot (UNINITIALIZED TEMPLATE)

Baseline to avoid redundant environment probing across projects.
- **On-demand details**: Read `DEV_ENVIRONMENT.md` beside this plugin/skill when full paths, plugin info, extra caveats, or deep Windows hardware/storage inspection (`scripts/hardware-probe.ps1`) are needed.
- **Auto / manual refresh**: If this file still says `UNINITIALIZED TEMPLATE`, or if you install/upgrade toolchains, detect a hostname mismatch (new machine), the snapshot is >30 days old, or the user asks to refresh the dev environment, follow `SKILL.md` in this plugin/skill directory to probe the current machine and update both this file (keep compact <2 KB) and `DEV_ENVIRONMENT.md` in place while preserving manual caveats.
- **Privacy rule**: Never commit generated machine-local facts (`DEV_ENVIRONMENT.md`, hostnames, usernames, serial numbers, IPs, tokens) back to a shared Git repository.
