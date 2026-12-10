#!/usr/bin/env bash
# Auto-selects the Sober / Roblox window from xdg-desktop-portal-wlr's dmenu list.
# Logs candidates to /tmp/sober-xdpw-chooser.log for debugging.
INPUT="$(cat)"
printf '%s\n' "$INPUT" > /tmp/sober-xdpw-chooser.log

# Prefer window matching Sober or Roblox (excluding Revolution Macro itself)
MATCH=$(printf '%s\n' "$INPUT" | grep -iE 'sober|roblox' | grep -iv 'revolution' | head -n1 || true)
if [ -n "$MATCH" ]; then
    printf '%s\n' "$MATCH"
    exit 0
fi

# Fallback: pick first Window: entry that is not Revolution Macro
MATCH=$(printf '%s\n' "$INPUT" | grep -i '^Window:' | grep -iv 'revolution' | head -n1 || true)
if [ -n "$MATCH" ]; then
    printf '%s\n' "$MATCH"
    exit 0
fi

# Final fallback: show bemenu inside the sandbox so user can choose manually
printf '%s\n' "$INPUT" | bemenu -i -p 'Выбор окна Sober:' --fn 'Cantarell 11' --tb '#000000' --tf '#89b4fa' --fb '#000000' --ff '#e6e6e6' --nb '#000000' --nf '#e6e6e6' --hb '#161616' --hf '#89b4fa'
