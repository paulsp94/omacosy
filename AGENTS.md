# AGENTS.md — omacosy Codebase Guide

Quick orientation for AI agents and contributors working in `omacosy`.

## What This Repo Is

`omacosy` brings an Omarchy-style tiling desktop to macOS (window manager + bar + focus borders + trackpad gestures + workspace overview + unified theming).

## Where to Find What

| Area | Path | Notes |
|---|---|---|
| **Contributing rules & doctrines** | `CONTRIBUTING.md` | **Read first.** Stock `/bin/bash` 3.2, single-file `swiftc` builds, events-over-polling, signing identity, manifest honesty. |
| **WM adapter interface & PR guide** | `docs/wm-adapter.md` | How multi-WM support works and how to add a new WM. |
| **WM adapters** | `wm/<id>/` | Each WM has `manifest.sh`, `adapter`, `lifecycle.sh`. Currently `wm/aerospace/`, `wm/defi/` and `wm/omniwm/`. |
| **WM router & switcher** | `bin/omacosy-wm`, `bin/omacosy-wm-switch` | `omacosy-wm` detects active WM and dispatches verbs/capabilities/lifecycle. `omacosy-wm-switch <id>` handles lazy install + guarded handover. |
| **Installer / Uninstaller** | `install.sh`, `uninstall.sh`, `Brewfile`, `macos-defaults.sh` | Idempotent; records everything added in `~/.local/state/omacosy/manifest`. |
| **Workspace & app scripts** | `bin/omacosy-*` | `omacosy-ws`, `omacosy-spawn`, `omacosy-cycle`, `omacosy-float`, `omacosy-layout`, `omacosy-toggle`, `omacosy-ws-collapse`, `omacosy-focus-guard`. |
| **Theming** | `bin/theme-set`, `themes/<name>/` | Swaps `~/.config/omarchy/current/theme`, updates wallpaper, Korren, Herdr, and calls `omacosy-wm apply-theme`. |
| **Swift daemons** | `helper/` | Single-file `swiftc` builds: `bar.swift` (status bar + popups), `borders.swift` (focus ring + notch shroud), `ffm.swift` (focus-follows-mouse), `overview.swift` (workspace overview), `main.swift` (`omacosy-helper` CLI). |
| **Trackpad gesture engine** | `helper/gesture/` | C/ObjC daemon (`omacosy-gesture`) + ~3 ms OmniWM C IPC client (`omacosy-omni` from `omniwm.c` + `omnicli.c`). |
| **Default configs** | `config/` | `aerospace/`, `defi/`, `omniwm/`, `gesture/`, `karabiner/`, `borders.conf`, `apps.conf`. |
| **Tests** | `tests/` | Run `./tests/wm-adapter-test.sh` (`--live` for active WM checks). |
| **Deep-dive docs** | `docs/` | `wm-adapter.md`, `omniwm-port.md`, `omniwm-capabilities-*.md`, `why-aerospace.md`, `probes/`. |

## Non-Negotiable Conventions

1. **Shell scripts must run on macOS stock `/bin/bash` 3.2:** No `declare -A`, no `${var,,}`, always export `PATH="/opt/homebrew/bin:$PATH"`, quote all expansions. Check with `/bin/bash -n <script>`.
2. **Swift helpers are single-file `swiftc` builds:** Compile-check changes with the exact flags in `install.sh` (e.g. `swiftc -O -F /System/Library/PrivateFrameworks -framework SkyLight ...`).
3. **Capabilities, not WM names:** When adding behavior that depends on whether a WM draws its own borders/FFM/etc., add or read a `CAP_*` flag in `wm/<id>/manifest.sh` instead of checking a hardcoded WM name or bundle ID.
4. **Debug logs live in `/tmp/omacosy-*.log`:** Daemons write timestamped diagnostics via `tlog(...)` there.
5. **Never touch unrelated user files in `~/.config/` or `~/.local/`** unless explicitly asked; test scripts against temp copies or `--live` read-only queries first.
