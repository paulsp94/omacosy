# Window Manager Adapter Interface & PR Guide

`omacosy` supports multiple macOS tiling window managers through a self-contained adapter directory under `wm/<id>/` and a thin router at `bin/omacosy-wm`.

Adding a new window manager should require **one new directory (`wm/<id>/`)** and a default config — without modifying `Brewfile`, `install.sh`, `bin/omacosy-wm-switch`, `bin/omacosy-ws`, `bin/theme-set`, `helper/borders.swift`, `helper/ffm.swift`, `helper/overview.swift`, or `helper/bar.swift`.

One gap: `helper/bar.swift` still reads workspaces from AeroSpace and OmniWM only, and treats any other WM as AeroSpace.

---

## Architecture

```text
omacosy scripts & daemons
  ├── bin/omacosy-ws, spawn, cycle, float, layout, toggle, theme-set
  ├── bin/omacosy-wm-switch, install.sh, Brewfile
  ├── helper/borders.swift, helper/ffm.swift   (reads CAP_OWN_* from wm/*/manifest.sh)
  ├── helper/overview.swift                    (uses omacosy-wm snapshot / focus-*)
  └── helper/bar.swift                         (uses omacosy-wm subscribe / snapshot / focus-ws)
            │
            ▼
      bin/omacosy-wm   (detects active WM, reads manifest, dispatches)
            │
            ├── wm/aerospace/  (manifest.sh, adapter, lifecycle.sh)
            ├── wm/defi/       (manifest.sh, adapter, lifecycle.sh)
            ├── wm/omniwm/     (manifest.sh, adapter, lifecycle.sh)
            └── wm/<your-wm>/  (manifest.sh, adapter, lifecycle.sh)
```

---

## The 3 Files Every Adapter Needs

Create `wm/<id>/` (lowercase alphanumeric id, e.g. `wm/mywm/`) with three files:

### 1. `wm/<id>/manifest.sh`

Static metadata and capability flags sourced by `/bin/bash` 3.2, `Brewfile`, and Swift daemons:

```bash
WM_ID="mywm"
WM_NAME="MyWM"
WM_BUNDLE_ID="com.example.MyWM"
WM_APP_PATH="/Applications/MyWM.app"
WM_LOGIN_ITEM="MyWM"
WM_BREW_TAP=""                         # optional Homebrew tap (empty if in homebrew/cask)
WM_BREW_CASK="mywm"                    # Homebrew cask name (empty if installed in lifecycle.sh)
WM_CONFIG_SRC="config/mywm"            # repo path to default config (informational:
WM_CONFIG_TARGET="$HOME/.config/mywm"  # nothing copies it, lifecycle.sh must seed it)
WM_GESTURE_CONFIG="config/gesture/config.json"

# Capabilities (must be literal "true" or "false")
CAP_OWN_BORDERS=false      # true -> omacosy-borders parks itself automatically
CAP_OWN_FFM=false          # true -> omacosy-ffm parks itself automatically
CAP_OWN_GESTURES=false     # true -> omacosy-gesture is disabled, also after a login
CAP_OWN_BAR=false          # true -> WM draws its own bar
CAP_EXEC_HOTKEYS=true      # false -> WM cannot run shell commands from hotkeys
CAP_PER_MONITOR_SLOTS=true # true -> WM natively maps 1-9 per display
CAP_WINDOW_MOVE_BY_ID=true # true -> supports `adapter move-window <id> <ws>`
CAP_SPLIT_HINT=false       # true -> WM runs `omacosy-helper split-hint` on focus change (AeroSpace)
CAP_PRESELECT=false        # true -> supports `adapter preselect` + spawn wait verbs
CAP_EVENT_STREAM=false     # true -> supports `adapter subscribe` NDJSON stream
CAP_SPLIT_HINT=false       # true -> omacosy-spawn waits for `omacosy-helper split-hint` (AeroSpace)
```

### 2. `wm/<id>/adapter` (executable — bash, C, or Swift)

Must be executable (`chmod +x`). Unimplemented optional verbs **must exit `126`**.

#### Required verbs

| Verb | Arguments | Contract |
|---|---|---|
| `ping` | — | Exit `0` iff WM is running and answering IPC |
| `active-ws` | — | Print focused workspace name |
| `switch` | `<slot>` | Switch focused monitor to slot `1–9` |
| `move` | `<slot>` | Move focused window to slot `1–9` |
| `cycle` | `next \| prev` | Cycle workspaces on the current monitor (wrapping) |
| `focus-ws` | `<ws-name>` | Focus workspace by exact name |
| `focus-window` | `<wm-window-id>` | Focus window (switching workspace if needed) |
| `snapshot` | — | Print normalized JSON matching the schema below |

#### Normalized `snapshot` JSON schema

```json
{
  "displays": [
    { "id": "display:1", "name": "Built-in Retina Display", "isMain": true, "activeWorkspace": "1" }
  ],
  "workspaces": [
    { "name": "1", "displayId": "display:1", "focused": true, "visible": true }
  ],
  "windows": [
    {
      "id": "wm-window-id",
      "cgWindowId": 12345,
      "pid": 6789,
      "app": "Ghostty",
      "title": "zsh",
      "workspace": "1",
      "focused": true,
      "floating": false,
      "fullscreen": false
    }
  ]
}
```

For the bar, a display `id` must be `display:<CGDirectDisplayID>`.

#### Optional verbs (exit `126` if unsupported)

`move-window <id> <ws>`, `throw`, `throw-all`, `cycle-windows [next|prev]`, `surface-float`, `resize <±N>`, `togglesplit`, `toggle-float`, `toggle-fullscreen`, `leave-fullscreen`, `preselect [mult]`, `window-count`, `focused-id`, `wait-window <count> <ms>`, `wait-settled <id> <ms>`, `subscribe`, `reserve-top <display-id> <points>`, `toggle-cheatsheet`.

The bar needs `CAP_EVENT_STREAM=true` and these:

- `subscribe` prints the `snapshot` JSON on one line, at once and then on every change.
- `reserve-top` keeps windows out of the bar's strip on a display, named by its `snapshot` id. The bar calls it at startup and when displays change. Leave it out if your config reserves the strip.
- `toggle-cheatsheet` shows the window manager's own list of bindings.

### 3. `wm/<id>/lifecycle.sh` (executable)

| Hook | Behavior |
|---|---|
| `is-installed` | Exit `0` if WM app/binary is installed |
| `install` | Install the WM lazily (and append `brew-cask <cask>` to `~/.local/state/omacosy/manifest` so `uninstall.sh` removes it) |
| `is-configured` | Optional: exit `0` if this WM is the one set to open at login, `1` if not. For a WM that registers itself (SMAppService), which the `WM_LOGIN_ITEM` check cannot see. Leave it out (any other status) to use that check |
| `start` | Launch WM if it is not running (never restart it: `install.sh` and `omacosy-update` call this on a live session), add Login Item, and install any Karabiner exec chords if `CAP_EXEC_HOTKEYS=false` |
| `stop` | Quit WM and wait for it to exit (`omacosy-wm-switch` calls this on the target too, for a fresh process), remove Login Item, and remove any Karabiner chords |
| `pause` / `resume` | Used by `omacosy-toggle off` / `on` (disable keybinds or quit/relaunch) |
| `wait-ready [min-windows]` | Wait until WM is accepting IPC (and managing windows if `min-windows > 0`); non-zero triggers `omacosy-wm-switch` auto-revert |
| `apply-theme <theme-dir>` | Optional: update WM border/bar colors from `<theme-dir>` (`borders.sh`, `sketchybar.sh`); exit `0` if unused |

---

## PR Checklist for Adding a New WM

1. Add `wm/<id>/manifest.sh`, `wm/<id>/adapter`, and `wm/<id>/lifecycle.sh` (`chmod +x`).
2. Add default config under `config/<id>/` (and keep `config/<id>/` clean in `.gitignore` if the WM writes live state there).
3. Respect `CONTRIBUTING.md` doctrines:
   - Stock `/bin/bash` 3.2 (no `declare -A`, no `${var,,}`), `export PATH="/opt/homebrew/bin:$PATH"`.
   - Lazy install only — never force users of other WMs to download your WM.
   - Manifest-honest — anything installed is recorded in `~/.local/state/omacosy/manifest`.
4. Run the conformance suite:
   ```bash
   ./tests/wm-adapter-test.sh
   ./tests/wm-adapter-test.sh --live   # while your WM is active
   ```
5. Verify round-trip switching:
   ```bash
   omacosy-wm-switch <id>
   omacosy-wm-switch aerospace   # or omniwm
   ```
6. Include macOS version, display setup, and live test output in your PR description.
