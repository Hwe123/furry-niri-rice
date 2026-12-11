#!/usr/bin/env bash
# Smart Sober dispatcher:
# - Converts https://www.roblox.com/share?code=...&type=Server links to roblox://navigation/share_links?...
# - If a roblox:// / roblox-player: URI is passed while Sober is already running, restarts Sober into that server
#   (prevents Sober's "An instance of Sober is already running" crash).
# - While Sober + Macro Sandbox is running, routes Sober inside the sandbox (XWayland, gamepad blocked).
# - Otherwise launches normal Sober.
set -euo pipefail

UID_NUM="$(id -u)"
export XDG_RUNTIME_DIR="/run/user/${UID_NUM}"
SANDBOX_DIR="${XDG_RUNTIME_DIR}/sober-sandbox"
SANDBOX_XDISP_FILE="${SANDBOX_DIR}/xdisplay"
SANDBOX_XDISP=""
[ -f "$SANDBOX_XDISP_FILE" ] && SANDBOX_XDISP="$(cat "$SANDBOX_XDISP_FILE" 2>/dev/null || true)"

# Normalize arguments: convert roblox.com/share?... links into roblox://navigation/share_links?...
ARGS=()
HAS_URI=0
for arg in "$@"; do
    if [[ "$arg" =~ ^https?://(www\.)?roblox\.com/share\?(.+)$ ]]; then
        arg="roblox://navigation/share_links?${BASH_REMATCH[2]}"
    fi
    if [[ "$arg" == roblox://* ]] || [[ "$arg" == roblox-player:* ]]; then
        HAS_URI=1
    fi
    ARGS+=("$arg")
done

# Serialize concurrent Sober launches/restarts (e.g. URI dispatch + manual click)
LOCK_FILE="${XDG_RUNTIME_DIR}/sober-dispatch.lock"
exec 9>"$LOCK_FILE"
flock -x 9

kill_all_sober() {
    local inst app
    while IFS=$'\t' read -r inst app; do
        if [ "$app" = "org.vinegarhq.Sober" ] && [ -n "$inst" ]; then
            flatpak kill "$inst" 2>/dev/null || true
        fi
    done < <(flatpak ps --columns=instance,application 2>/dev/null || true)
}

if grep -qx "org.vinegarhq.Sober" <<<"$(flatpak ps --columns=application 2>/dev/null)"; then
    if [ "$HAS_URI" -eq 1 ]; then
        # If joining a specific server URI and Sober is already running, stop old Sober first so it doesn't crash
        kill_all_sober
        for _ in $(seq 1 50); do
            grep -qx "org.vinegarhq.Sober" <<<"$(flatpak ps --columns=application 2>/dev/null)" || break
            sleep 0.1
        done
    else
        # Sober is already running and no specific server URI was requested — avoid duplicate launch error
        exit 0
    fi
fi

USE_SANDBOX=0
if [ "${SOBER_SANDBOX:-0}" = "1" ]; then
    USE_SANDBOX=1
elif [ -n "$SANDBOX_XDISP" ] && pgrep -f "labwc -C @HOME@/.config/labwc/sober-sandbox" >/dev/null 2>&1; then
    USE_SANDBOX=1
fi

disable_roblox_shiftlock() {
    local cfg="${HOME}/.var/app/org.vinegarhq.Sober/data/sober/appData/GlobalBasicSettings_13.xml"
    [ -f "$cfg" ] || return 0
    if grep -q '<token name="ControlMode">1</token>' "$cfg" 2>/dev/null; then
        sed -i 's|<token name="ControlMode">1</token>|<token name="ControlMode">0</token>|g' "$cfg" 2>/dev/null || true
    fi
}

if [ "$USE_SANDBOX" -eq 1 ] && [ -n "$SANDBOX_XDISP" ]; then
    # Force Roblox Shift Lock Switch OFF (ControlMode=0 / Classic) inside the macro sandbox
    # so Shift / Alt+Shift can never accidentally lock the cursor and break macro movement/UI clicks.
    disable_roblox_shiftlock

    # Close lock FD before exec so future URI launches are not blocked while Sober is running
    exec 9>&-

    exec env WAYLAND_DISPLAY=none DISPLAY="$SANDBOX_XDISP" \
        flatpak run \
        --branch=stable --arch=x86_64 \
        --socket=wayland --socket=fallback-x11 \
        --nodevice=all --nodevice=input --device=dri \
        --env=SDL_VIDEODRIVER=x11 \
        --env=GDK_BACKEND=x11 \
        --env=SDL_JOYSTICK_HIDAPI=0 \
        --env=SDL_GAMECONTROLLER_IGNORE_DEVICES=0x0000/0x0000 \
        --command=sober --file-forwarding \
        org.vinegarhq.Sober -- "${ARGS[@]}"
else
    exec 9>&-

    exec /usr/bin/flatpak run \
        --branch=stable --arch=x86_64 \
        --command=sober --file-forwarding \
        org.vinegarhq.Sober -- "${ARGS[@]}"
fi
