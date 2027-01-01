# Defi window manager manifest (sourced by /bin/bash 3.2)
WM_ID="defi"
WM_NAME="Defi"
WM_BUNDLE_ID="com.qeude.defi"
WM_APP_PATH="/Applications/Defi.app"
WM_LOGIN_ITEM="Defi"
WM_BREW_TAP="qeude/tap"
WM_BREW_CASK="qeude/tap/defi"
WM_CONFIG_SRC="config/defi"
WM_CONFIG_TARGET="$HOME/.config/defi"
# Defi has its own trackpad swipes: every omacosy-gesture direction is off
WM_GESTURE_CONFIG="config/gesture/config.defi.json"

# Capabilities
CAP_OWN_BORDERS=true
CAP_OWN_FFM=true
CAP_OWN_BAR=false
CAP_EXEC_HOTKEYS=true
CAP_PER_MONITOR_SLOTS=true
CAP_WINDOW_MOVE_BY_ID=true
CAP_PRESELECT=false
CAP_EVENT_STREAM=true
