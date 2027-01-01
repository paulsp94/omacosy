#!/usr/bin/env bash
# OmniWM lifecycle & theme hooks for omacosy-wm.
# Stock /bin/bash 3.2 compatible.
set -uo pipefail
export PATH="/opt/homebrew/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
STATE_DIR="$HOME/.local/state/omacosy"
OMNI="$HOME/.local/bin/omacosy-omni"
hook="${1:-}"
shift || true

case "$hook" in
  is-installed)
    [ -d /Applications/OmniWM.app ]
    ;;

  install)
    if [ ! -d /Applications/OmniWM.app ]; then
      brew install --cask omniwm || exit 1
      mkdir -p "$STATE_DIR"
      grep -qxF "brew-cask omniwm" "$STATE_DIR/manifest" 2>/dev/null \
        || echo "brew-cask omniwm" >> "$STATE_DIR/manifest"
    fi
    ;;

  start)
    # No quit here: install.sh (so every omacosy-update) calls start on a
    # running session, and a restart would throw its layout away. A switch
    # that needs a fresh process calls stop first.
    open -a OmniWM
    "$HOME/.local/bin/omacosy-karabiner-omniwm" install 2>/dev/null || true
    osascript -e 'tell application "System Events"
      if not (exists login item "OmniWM") then make new login item at end with properties {path:"/Applications/OmniWM.app", hidden:false}
    end tell' >/dev/null 2>&1 || true
    ;;

  stop)
    osascript -e 'tell application "System Events"
      if exists login item "OmniWM" then delete login item "OmniWM"
    end tell' >/dev/null 2>&1 || true
    "$HOME/.local/bin/omacosy-karabiner-omniwm" remove 2>/dev/null || true
    osascript -e 'quit app "OmniWM"' 2>/dev/null || true
    pkill -x OmniWM 2>/dev/null || true
    # `open -a` on a process still exiting would not start a new one
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      pgrep -x OmniWM >/dev/null || break
      sleep 0.5
    done
    ;;

  pause)
    osascript -e 'quit app "OmniWM"' 2>/dev/null || true
    pkill -x OmniWM 2>/dev/null || true
    ;;

  resume)
    open -a OmniWM 2>/dev/null || true
    ;;

  wait-ready)
    want="${1:-0}"
    for i in $(seq 1 120); do
      n="$("$OMNI" window-count 2>/dev/null)" || n=-1
      if [ "${n:--1}" -ge "$want" ] 2>/dev/null; then
        exit 0
      fi
      if [ "$i" -eq 5 ]; then
        echo
        echo "  Waiting for OmniWM. If macOS asks, grant OmniWM:"
        echo "    - Accessibility        (required — nothing works without it)"
        echo "    - Input Monitoring     (workspace swipes)"
        echo "  Up to 2 minutes. Ctrl-C reverts."
        echo
      fi
      sleep 1
    done
    exit 1
    ;;

  apply-theme)
    theme_dir="${1:-}"
    [ -d "$theme_dir" ] || exit 0
    # 1. Focus border color in settings.luau (0.9+) or settings.toml (0.8)
    OMNIWM_SETTINGS="$HOME/.config/omniwm/settings.luau"
    [ -f "$OMNIWM_SETTINGS" ] || OMNIWM_SETTINGS="$HOME/.config/omniwm/settings.toml"
    if [ -f "$OMNIWM_SETTINGS" ] && [ -f "$theme_dir/borders.sh" ]; then
      ACTIVE="$(grep -o 'ACTIVE_COLOR=0x[0-9a-fA-F]*' "$theme_dir/borders.sh" | head -1 | cut -d= -f2)"
      if [ -n "$ACTIVE" ]; then
        /usr/bin/python3 - "$OMNIWM_SETTINGS" "$ACTIVE" <<'PY'
import re, sys
path, argb = sys.argv[1], sys.argv[2]
v = int(argb, 16)
r, g, b = (v >> 16 & 0xFF) / 255, (v >> 8 & 0xFF) / 255, (v & 0xFF) / 255
t = open(path).read()
def num(x):
    return str(int(x)) if x == int(x) else repr(x)
if path.endswith('.luau'):
    sec = re.search(r'(borders\s*=\s*\{.*?\bcolor\s*=\s*\{)(.*?)(\n\s*\},)', t, re.S)
    if sec:
        body = sec.group(2)
        for key, val in (('alpha', 1.0), ('blue', b), ('green', g), ('red', r)):
            body = re.sub(rf'(\b{key}\s*=\s*)[0-9.]+',
                          lambda m, val=val: m.group(1) + num(val), body)
        t = t[:sec.start(2)] + body + t[sec.end(2):]
        open(path, 'w').write(t)
else:
    sec = re.search(r'\[borders\.color\]\n(?:[a-z]+ = [0-9.]+\n)+', t)
    if sec:
        new = f"[borders.color]\nalpha = 1.0\nblue = {b}\ngreen = {g}\nred = {r}\n"
        t = t[:sec.start()] + new + t[sec.end():]
        open(path, 'w').write(t)
PY
      fi
    fi

    # 2. OmniShell bar theme (~/.config/omniwm/shell/themes/omacosy.luau)
    if [ -d "$HOME/.config/omniwm" ] && [ -f "$theme_dir/sketchybar.sh" ]; then
      mkdir -p "$HOME/.config/omniwm/shell/themes"
      /usr/bin/python3 - "$theme_dir/sketchybar.sh" "$HOME/.config/omniwm/shell/themes/omacosy.luau" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
vals = {}
for m in re.finditer(r'export\s+([A-Z0-9_]+)=0x([0-9a-fA-F]{8})', open(src).read()):
    vals[m.group(1)] = "#" + m.group(2)[2:].upper()
if not vals:
    sys.exit(0)
bg = vals.get("BAR_BG_SOLID", "#111C18")
surface = vals.get("ITEM_BG", "#23372B")
fg = vals.get("LABEL_COLOR", "#C1C497")
muted = vals.get("MUTED", "#53685B")
accent = vals.get("ACCENT", "#509475")
red = vals.get("RED", "#FF5345")
green = vals.get("GREEN", "#63B07A")
yellow = vals.get("YELLOW", "#E5C736")
palette = f"""        background = "{bg}",
        surface = "{surface}",
        elevatedSurface = "{surface}",
        foreground = "{fg}",
        secondaryForeground = "{muted}",
        mutedForeground = "{muted}",
        border = "{muted}",
        accent = "{accent}",
        accentForeground = "{bg}",
        success = "{green}",
        warning = "{yellow}",
        error = "{red}",
        focus = "{accent}",
        badge = "{red}",
        red = "{red}",
        yellow = "{yellow}",
        green = "{green}",
"""
out = f"-- Generated by omacosy theme-set\nreturn {{\n    light = {{\n{palette}    }},\n    dark = {{\n{palette}    }},\n}}\n"
open(dst, "w").write(out)
PY
    fi
    ;;

  *)
    echo "usage: wm/omniwm/lifecycle.sh <is-installed|install|start|stop|pause|resume|wait-ready|apply-theme>" >&2
    exit 2
    ;;
esac
