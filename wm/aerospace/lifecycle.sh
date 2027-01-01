#!/usr/bin/env bash
# AeroSpace lifecycle hooks for omacosy-wm.
# Stock /bin/bash 3.2 compatible.
set -uo pipefail
export PATH="/opt/homebrew/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
STATE_DIR="$HOME/.local/state/omacosy"
A="$(command -v aerospace || echo /opt/homebrew/bin/aerospace)"
hook="${1:-}"
shift || true

case "$hook" in
  is-installed)
    [ -d /Applications/AeroSpace.app ]
    ;;

  install)
    if [ ! -d /Applications/AeroSpace.app ]; then
      brew install --cask nikitabobko/tap/aerospace || exit 1
      mkdir -p "$STATE_DIR"
      grep -qxF "brew-cask aerospace" "$STATE_DIR/manifest" 2>/dev/null \
        || echo "brew-cask aerospace" >> "$STATE_DIR/manifest"
    fi
    ;;

  start)
    osascript -e 'tell application "System Events"
      if not (exists login item "AeroSpace") then make new login item at end with properties {path:"/Applications/AeroSpace.app", hidden:false}
    end tell' >/dev/null 2>&1 || true
    if pgrep -x AeroSpace >/dev/null; then
      "$A" enable on 2>/dev/null || true
    else
      open -a AeroSpace 2>/dev/null || true
    fi
    "$A" reload-config 2>/dev/null || true
    ;;

  stop)
    osascript -e 'tell application "System Events"
      if exists login item "AeroSpace" then delete login item "AeroSpace"
    end tell' >/dev/null 2>&1 || true
    osascript -e 'quit app "AeroSpace"' 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      pgrep -x AeroSpace >/dev/null || break
      sleep 0.5
    done
    ;;

  pause)
    "$A" enable off 2>/dev/null || true
    ;;

  resume)
    if pgrep -x AeroSpace >/dev/null; then
      "$A" enable on 2>/dev/null || true
    else
      open -a AeroSpace 2>/dev/null || true
    fi
    ;;

  wait-ready)
    for _ in $(seq 1 30); do
      "$A" list-workspaces --focused >/dev/null 2>&1 && exit 0
      sleep 0.5
    done
    exit 1
    ;;

  apply-theme)
    # AeroSpace uses omacosy-borders + omacosy-bar, which watch the theme symlink directly.
    exit 0
    ;;

  *)
    echo "usage: wm/aerospace/lifecycle.sh <is-installed|install|start|stop|pause|resume|wait-ready|apply-theme>" >&2
    exit 2
    ;;
esac
