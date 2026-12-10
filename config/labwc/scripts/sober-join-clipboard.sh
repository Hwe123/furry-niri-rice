#!/usr/bin/env bash
# Reads a Roblox server link from the Wayland clipboard and opens it in Sober
# (supports https://www.roblox.com/share?code=...&type=Server, roblox://..., roblox-player:...).
set -euo pipefail

UID_NUM="$(id -u)"
export XDG_RUNTIME_DIR="/run/user/${UID_NUM}"

HOST_WL="${SOBER_HOST_WAYLAND:-${WAYLAND_DISPLAY:-}}"
if [ -z "$HOST_WL" ]; then
    for s in "${XDG_RUNTIME_DIR}"/wayland-[0-9]; do [ -S "$s" ] && { HOST_WL="$(basename "$s")"; break; }; done
fi
URL="$(WAYLAND_DISPLAY="${HOST_WL:-wayland-1}" wl-paste --no-newline 2>/dev/null || true)"
URL="$(printf '%s' "$URL" | tr -d '\r\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"

if [[ "$URL" =~ ^https?://(www\.)?roblox\.com/share\? ]] || [[ "$URL" == roblox://* ]] || [[ "$URL" == roblox-player:* ]]; then
    exec @HOME@/.config/labwc/scripts/sober-dispatch.sh "$URL"
else
    if command -v notify-send >/dev/null 2>&1; then
        timeout 2 notify-send -a "Sober" "В буфере нет ссылки Roblox" "Скопируйте ссылку вида https://www.roblox.com/share?code=...&type=Server" >/dev/null 2>&1 &
    fi
    exit 1
fi
