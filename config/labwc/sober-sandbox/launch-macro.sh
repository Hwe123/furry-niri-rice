#!/usr/bin/env bash
set -euo pipefail

UID_NUM="$(id -u)"
export XDG_RUNTIME_DIR="/run/user/${UID_NUM}"
SANDBOX_DIR="${XDG_RUNTIME_DIR}/sober-sandbox"
SANDBOX_XDISP_FILE="${SANDBOX_DIR}/xdisplay"
SANDBOX_XDISP="${DISPLAY:-}"
if [ -f "$SANDBOX_XDISP_FILE" ]; then
    SANDBOX_XDISP="$(cat "$SANDBOX_XDISP_FILE" 2>/dev/null || echo "$SANDBOX_XDISP")"
fi

LOCK_FILE="${SANDBOX_DIR}/macro-launch.lock"
mkdir -p "$SANDBOX_DIR"
exec 9>"$LOCK_FILE"
flock -x 9

# Never start a second Revolution Macro instance (two instances fight over Sober input & hotkeys)
if grep -qx "com.revolutionmacro.RevolutionMacro" <<<"$(flatpak ps --columns=application 2>/dev/null)" \
   || pgrep -u "$USER" -x "revolution-macro.bin" >/dev/null 2>&1; then
    if command -v notify-send >/dev/null 2>&1; then
        timeout 2 notify-send -a "Revolution Macro" "Revolution Macro уже запущен" "Используйте Alt+Tab или меню «Открытые окна» внутри песочницы" >/dev/null 2>&1 &
    fi
    exit 0
fi

# Close lock FD before exec so it is not held by the Flatpak process
exec 9>&-

exec env WAYLAND_DISPLAY=none DISPLAY="$SANDBOX_XDISP" \
    flatpak run \
    --nosocket=wayland --socket=x11 \
    --nodevice=all --nodevice=input --device=dri \
    --env=XDG_SESSION_TYPE=x11 \
    com.revolutionmacro.RevolutionMacro
