#!/usr/bin/env bash
# Conformance test suite for omacosy WM adapters (wm/<id>/).
# Usage:
#   ./tests/wm-adapter-test.sh            # static checks for all registered WMs
#   ./tests/wm-adapter-test.sh --live     # also probe the currently active WM
# Stock /bin/bash 3.2 compatible.
set -uo pipefail
export PATH="/opt/homebrew/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WM_BIN="$REPO_DIR/bin/omacosy-wm"
LIVE=0
[ "${1:-}" = "--live" ] && LIVE=1

pass=0
fail=0
ok()   { pass=$((pass + 1)); printf '  PASS  %s\n' "$*"; }
err()  { fail=$((fail + 1)); printf '  FAIL  %s\n' "$*" >&2; }

check_bool() {
  local name="$1" val="$2" wm="$3"
  if [ "$val" = "true" ] || [ "$val" = "false" ]; then
    ok "$wm: $name=$val"
  else
    err "$wm: $name must be true or false (got '$val')"
  fi
}

echo "=== Static adapter checks ==="
/bin/bash -n "$WM_BIN" && ok "bin/omacosy-wm syntax" || err "bin/omacosy-wm syntax"

wms="$("$WM_BIN" list)"
[ -n "$wms" ] && ok "omacosy-wm list returned: $(echo "$wms" | tr '\n' ' ')" || err "omacosy-wm list empty"

for wm in $wms; do
  dir="$REPO_DIR/wm/$wm"
  for f in manifest.sh adapter lifecycle.sh; do
    if [ -f "$dir/$f" ]; then
      ok "$wm: $f exists"
    else
      err "$wm: missing $f"
    fi
  done
  for f in adapter lifecycle.sh; do
    if [ -x "$dir/$f" ]; then
      ok "$wm: $f executable"
    else
      err "$wm: $f is not executable"
    fi
  done
  /bin/bash -n "$dir/manifest.sh" && ok "$wm: manifest.sh syntax" || err "$wm: manifest.sh syntax"
  /bin/bash -n "$dir/lifecycle.sh" && ok "$wm: lifecycle.sh syntax" || err "$wm: lifecycle.sh syntax"
  # adapter may be a compiled binary; syntax-check only if it's a bash script
  if head -1 "$dir/adapter" 2>/dev/null | grep -q 'bash'; then
    /bin/bash -n "$dir/adapter" && ok "$wm: adapter bash syntax" || err "$wm: adapter bash syntax"
  fi

  # Validate required manifest keys in a subshell
  (
    WM_ID="" WM_NAME="" WM_BUNDLE_ID="" WM_APP_PATH=""
    CAP_OWN_BORDERS="" CAP_OWN_FFM="" CAP_OWN_GESTURES="" CAP_OWN_BAR="" CAP_EXEC_HOTKEYS=""
    CAP_PER_MONITOR_SLOTS="" CAP_WINDOW_MOVE_BY_ID="" CAP_SPLIT_HINT="" CAP_PRESELECT="" CAP_EVENT_STREAM=""
    # shellcheck disable=SC1090
    . "$dir/manifest.sh"
    [ "$WM_ID" = "$wm" ] || exit 10
    [ -n "$WM_NAME" ] || exit 11
    [ -n "$WM_BUNDLE_ID" ] || exit 12
    [ -n "$WM_APP_PATH" ] || exit 13
  ) && ok "$wm: required manifest metadata" || err "$wm: missing/invalid manifest metadata"

  # Validate capability booleans
  unset CAP_OWN_GESTURES CAP_SPLIT_HINT
  # shellcheck disable=SC1090
  . "$dir/manifest.sh"
  check_bool CAP_OWN_BORDERS "${CAP_OWN_BORDERS:-}" "$wm"
  check_bool CAP_OWN_FFM "${CAP_OWN_FFM:-}" "$wm"
  check_bool CAP_OWN_GESTURES "${CAP_OWN_GESTURES:-}" "$wm"
  check_bool CAP_OWN_BAR "${CAP_OWN_BAR:-}" "$wm"
  check_bool CAP_EXEC_HOTKEYS "${CAP_EXEC_HOTKEYS:-}" "$wm"
  check_bool CAP_PER_MONITOR_SLOTS "${CAP_PER_MONITOR_SLOTS:-}" "$wm"
  check_bool CAP_WINDOW_MOVE_BY_ID "${CAP_WINDOW_MOVE_BY_ID:-}" "$wm"
  check_bool CAP_SPLIT_HINT "${CAP_SPLIT_HINT:-}" "$wm"
  check_bool CAP_PRESELECT "${CAP_PRESELECT:-}" "$wm"
  check_bool CAP_EVENT_STREAM "${CAP_EVENT_STREAM:-}" "$wm"

  # Unknown verb must exit 126 (unsupported)
  "$dir/adapter" __nonexistent_verb__ >/dev/null 2>&1
  rc=$?
  [ "$rc" -eq 126 ] && ok "$wm: unknown verb returns 126" || err "$wm: unknown verb returned $rc (expected 126)"
done

if [ "$LIVE" = 1 ]; then
  echo "=== Live active-WM checks ==="
  active="$("$WM_BIN" active 2>/dev/null || true)"
  if [ -n "$active" ]; then
    ok "live active WM: $active"
    "$WM_BIN" ping && ok "$active: ping" || err "$active: ping"
    ws="$("$WM_BIN" active-ws 2>/dev/null || true)"
    [ -n "$ws" ] && ok "$active: active-ws -> $ws" || err "$active: active-ws empty"
    snap="$("$WM_BIN" snapshot 2>/dev/null || true)"
    /usr/bin/python3 - "$snap" <<'PY' && ok "$active: snapshot JSON schema valid" || err "$active: snapshot JSON schema invalid"
import json, sys
d = json.loads(sys.argv[1])
assert isinstance(d.get("displays"), list), "displays must be list"
assert isinstance(d.get("workspaces"), list), "workspaces must be list"
assert isinstance(d.get("windows"), list), "windows must be list"
for disp in d["displays"]:
    for k in ("id", "name", "isMain", "activeWorkspace"):
        assert k in disp, f"display missing {k}"
for ws in d["workspaces"]:
    for k in ("name", "displayId", "focused", "visible"):
        assert k in ws, f"workspace missing {k}"
for w in d["windows"]:
    for k in ("id", "cgWindowId", "pid", "app", "title", "workspace", "focused", "floating", "fullscreen"):
        assert k in w, f"window missing {k}"
PY
  else
    err "no active WM responded to ping"
  fi
fi

echo
printf 'Result: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
