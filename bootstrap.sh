#!/usr/bin/env bash
# ✝ Furry Niri Rice — one-command installer
#   bash <(curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh)
#   (any install.sh flags can be appended, e.g. ... ) --hacker
set -euo pipefail
REPO="https://github.com/Hwe123/furry-niri-rice.git"
DIR="${XDG_CACHE_HOME:-$HOME/.cache}/furry-niri-rice"
command -v git >/dev/null || sudo pacman -S --needed --noconfirm git
if [[ -d "$DIR/.git" ]]; then
  git -C "$DIR" pull --ff-only
else
  rm -rf "$DIR"
  git clone --depth 1 "$REPO" "$DIR"
fi
exec "$DIR/install.sh" "$@"
