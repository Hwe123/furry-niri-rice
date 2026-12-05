#!/usr/bin/env bash
# ✝ Furry Niri Rice — one-command installer
#   curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh | bash
#   with flags:  curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh | bash -s -- --hacker
set -euo pipefail
REPO="https://github.com/Hwe123/furry-niri-rice.git"
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/furry-niri-rice"
command -v git >/dev/null || sudo pacman -S --needed --noconfirm git
if [[ -d "$DIR/.git" ]]; then
  git -C "$DIR" fetch -q origin main
  git -C "$DIR" reset -q --hard origin/main
else
  rm -rf "$DIR"
  git clone --depth 1 "$REPO" "$DIR"
fi
exec "$DIR/install.sh" "$@"
