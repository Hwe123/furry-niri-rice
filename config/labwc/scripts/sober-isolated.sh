#!/usr/bin/env bash
# Starts an isolated nested labwc session (with its own dedicated XWayland display)
# containing ONLY Sober + Revolution Macro + bidirectional clipboard sync.
set -euo pipefail

UID_NUM="$(id -u)"
HOST_RUNTIME="/run/user/${UID_NUM}"
# Host compositor socket (niri = wayland-1, labwc = wayland-0); absolute path is kept as is
HOST_WL="${WAYLAND_DISPLAY:-}"
if [ -z "$HOST_WL" ]; then
    for s in "${HOST_RUNTIME}"/wayland-[0-9]; do [ -S "$s" ] && { HOST_WL="$(basename "$s")"; break; }; done
fi
case "$HOST_WL" in /*) PARENT_SOCK="$HOST_WL" ;; *) PARENT_SOCK="${HOST_RUNTIME}/${HOST_WL:-wayland-1}" ;; esac
SANDBOX_DIR="${HOST_RUNTIME}/sober-sandbox"
SANDBOX_LINK="${HOST_RUNTIME}/wayland-sober"
LOCK_FILE="${HOST_RUNTIME}/sober-sandbox.lock"

# Prevent concurrent or duplicate sandbox launches
exec 9>"$LOCK_FILE"
if ! flock -n 9 || pgrep -f "labwc -C @HOME@/.config/labwc/sober-sandbox" >/dev/null 2>&1; then
    if command -v notify-send >/dev/null 2>&1; then
        timeout 2 notify-send -a "Sober Sandbox" "Sober + Macro уже запущен" "Переключитесь на окно «Sober + Macro Sandbox»" >/dev/null 2>&1 &
    fi
    exit 0
fi

kill_flatpak_app() {
    local app_id="$1"
    local inst
    while IFS=$'\t' read -r inst app; do
        if [ "$app" = "$app_id" ] && [ -n "$inst" ]; then
            flatpak kill "$inst" 2>/dev/null || true
        fi
    done < <(flatpak ps --columns=instance,application 2>/dev/null || true)
}

stop_sandbox_apps() {
    pkill -f "sober-sandbox/clip-sync.py" 2>/dev/null || true
    kill_flatpak_app "com.revolutionmacro.RevolutionMacro"
    kill_flatpak_app "org.vinegarhq.Sober"

    # Wait briefly for Flatpak apps and supervisor processes to exit cleanly
    for _ in $(seq 1 30); do
        if ! grep -qxE 'com\.revolutionmacro\.RevolutionMacro|org\.vinegarhq\.Sober' <<<"$(flatpak ps --columns=application 2>/dev/null)"; then
            break
        fi
        sleep 0.1
    done

    # Fallback: terminate any lingering Revolution Macro supervisor (e.g. if it survived an XWayland close)
    pkill -TERM -x "revolution-macro.bin" 2>/dev/null || true
    sleep 0.2
    pkill -KILL -x "revolution-macro.bin" 2>/dev/null || true
}

# Clean up any leftover zombie processes from a previous sandbox session before starting a new one
stop_sandbox_apps

rm -rf "$SANDBOX_DIR" "$SANDBOX_LINK"
mkdir -p "$SANDBOX_DIR"
chmod 700 "$SANDBOX_DIR"

export WLR_BACKENDS=wayland
export XDG_RUNTIME_DIR="$SANDBOX_DIR"
export WAYLAND_DISPLAY="$PARENT_SOCK"
export SOBER_SANDBOX=1
export SOBER_HOST_WAYLAND="$PARENT_SOCK"
# niri's xwayland-satellite DISPLAY must not leak in: nested labwc starts its own XWayland
unset DISPLAY

cleanup() {
    # Restore host XDG_RUNTIME_DIR so flatpak ps / kill can reach the host user runtime
    export XDG_RUNTIME_DIR="$HOST_RUNTIME"
    stop_sandbox_apps
    rm -rf "$SANDBOX_DIR" "$SANDBOX_LINK"
}
trap cleanup EXIT INT TERM HUP

labwc \
    -C @HOME@/.config/labwc/sober-sandbox \
    -t "Sober + Macro Sandbox"
