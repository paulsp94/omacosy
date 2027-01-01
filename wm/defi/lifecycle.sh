#!/usr/bin/env bash
# Defi lifecycle & theme hooks for omacosy-wm.
# Stock /bin/bash 3.2 compatible.
set -uo pipefail
export PATH="/opt/homebrew/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MANIFEST="$HOME/.local/state/omacosy/manifest"
CONFIG="$HOME/.config/defi/config.toml"
D=/Applications/Defi.app/Contents/MacOS/defi
hook="${1:-}"
shift || true

mark() {
  mkdir -p "$(dirname "$MANIFEST")"
  grep -qxF "$1" "$MANIFEST" 2>/dev/null || printf '%s\n' "$1" >> "$MANIFEST"
}
config_is_ours() { [ -f "$CONFIG" ] && grep -qxF "copied-config $CONFIG" "$MANIFEST" 2>/dev/null; }

# A COPY, made once: Defi's Settings writes to this file, and through a symlink
# those writes would land in the clone and block omacosy-update. A config the
# user already had is backed up, and uninstall.sh restores it.
seed_config() {
  config_is_ours && return 0
  mkdir -p "$(dirname "$CONFIG")"
  if [ -e "$CONFIG" ] || [ -L "$CONFIG" ]; then
    mv "$CONFIG" "$CONFIG.bak.$(date +%Y%m%d%H%M%S)" || return 1
  fi
  cp "$REPO_DIR/config/defi/config.toml" "$CONFIG" || return 1
  mark "copied-config $CONFIG"
  "$0" apply-theme "$HOME/.config/omarchy/current/theme"
}

case "$hook" in
  is-installed)
    [ -d /Applications/Defi.app ]
    ;;

  install)
    if [ ! -d /Applications/Defi.app ]; then
      brew trust qeude/tap 2>/dev/null || true
      brew install --cask qeude/tap/defi || exit 1
      mark "brew-cask defi"
    fi
    ;;

  is-configured)
    # Defi registers itself (SMAppService), which a login item check cannot see
    [ -x "$D" ] || exit 1
    "$D" service status 2>/dev/null | grep -q 'launch-at-login=enabled'
    ;;

  start)
    # A re-run leaves the login item alone: enabling one that was turned off
    # in System Settings opens System Settings.
    config_is_ours && pgrep -qx defi-daemon && exit 0
    seed_config || { echo "could not write $CONFIG" >&2; exit 1; }
    pgrep -qx defi-daemon || "$D" service start >/dev/null || exit 1
    "$D" service enable >/dev/null 2>&1 \
      || echo "Allow Defi in System Settings -> General -> Login Items to start it at login"
    ;;

  stop)
    [ -x "$D" ] || exit 0
    "$D" service disable >/dev/null 2>&1 || true
    # puts every parked window back on screen, and returns once Defi is gone
    "$D" service stop >/dev/null 2>&1 || true
    ;;

  pause)
    "$D" service stop >/dev/null 2>&1 || true
    ;;

  resume)
    "$D" service start >/dev/null 2>&1 || true
    ;;

  wait-ready)
    # Defi answers its socket before it manages anything: it waits for its
    # permission, and for its first-launch welcome window to close.
    for i in $(seq 1 120); do
      case "$("$D" status --json 2>/dev/null)" in
        *'"windowManagement":true'*) exit 0 ;;
      esac
      if [ "$i" -eq 5 ]; then
        echo
        echo "  Waiting for Defi. It starts when its welcome window is closed and"
        echo "  it has this permission:"
        echo "    - Accessibility        (macOS 27.3 and later call it"
        echo "                            System & App Protection Override)"
        echo "  Up to 2 minutes. Ctrl-C reverts."
        echo
      fi
      sleep 1
    done
    exit 1
    ;;

  apply-theme)
    # the inner quotes are for TOML, which reads a bare 0x value as a number
    config_is_ours && [ -x "$D" ] || exit 0
    active="$(grep -o 'ACTIVE_COLOR=0x[0-9a-fA-F]*' "${1:-}/borders.sh" 2>/dev/null | head -1 | cut -d= -f2)"
    [ -z "$active" ] || "$D" config set decorations.borders.color "\"$active\"" >/dev/null || true
    ;;

  *)
    echo "usage: wm/defi/lifecycle.sh <is-installed|install|is-configured|start|stop|pause|resume|wait-ready|apply-theme>" >&2
    exit 2
    ;;
esac
