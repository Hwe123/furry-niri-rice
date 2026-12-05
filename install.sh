#!/usr/bin/env bash
# ✝ FURRY NIRI RICE — installer for CachyOS / Arch
# Niri 26.04 + Noctalia v5, binds from AngelOS-Dotfiles, wallpaper-driven colors.
#
#   ./install.sh               interactive (choose skin)
#   ./install.sh --hacker      hacker skin (matrix crosses), no questions
#   ./install.sh --furry       furry skin, no questions
#   ./install.sh --no-packages only copy configs
#   ./install.sh --dry-run     show what would happen, change nothing

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
WALL_DIR="$HOME/Pictures/Wallpapers/Furry"
BACKUP="$HOME/.config-backup-furry-niri-$(date +%Y%m%d-%H%M%S)"

SKIN=""
DO_PKGS=1
DRY=0
for a in "$@"; do
  case "$a" in
    --hacker) SKIN=hacker ;;
    --furry) SKIN=furry ;;
    --no-packages) DO_PKGS=0 ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
  esac
done

# ── hacker style ────────────────────────────────────────────
G=$'\e[1;32m'; g=$'\e[0;32m'; R=$'\e[1;31m'; W=$'\e[1;37m'; D=$'\e[2;32m'; N=$'\e[0m'

matrix_rain() {
  [[ -t 1 ]] || return 0
  local cols chars="01アイウエオカキク†ケコサシスセソ✝" i j line
  cols=$(tput cols 2>/dev/null || echo 80)
  for ((i = 0; i < 6; i++)); do
    line=""
    for ((j = 0; j < cols; j++)); do
      if ((RANDOM % 4 == 0)); then line+="${chars:RANDOM%${#chars}:1}"; else line+=" "; fi
    done
    printf '%s%s%s\n' "$D" "$line" "$N"
    sleep 0.04
  done
}

banner() {
  clear 2>/dev/null || true
  matrix_rain
  cat <<EOF
${G}
        ✝                 ███╗   ██╗██╗██████╗ ██╗                 ✝
       ✝✝✝                ████╗  ██║██║██╔══██╗██║                ✝✝✝
        ✝     ${W}┌──────┐${G}    ██╔██╗ ██║██║██████╔╝██║    ${W}┌──────┐${G}     ✝
        ✝     ${W}│ root │${G}    ██║╚██╗██║██║██╔══██╗██║    ${W}│ 0xFF │${G}     ✝
        ✝     ${W}└──────┘${G}    ██║ ╚████║██║██║  ██║██║    ${W}└──────┘${G}     ✝
                          ╚═╝  ╚═══╝╚═╝╚═╝  ╚═╝╚═╝
${R}      ✚ ━━━━━━━━━━━━  F U R R Y   N I R I   R I C E  ━━━━━━━━━━━━ ✚${N}
${g}          niri + noctalia v5 · AngelOS binds · wallpaper colors${N}

EOF
}

log()  { printf '%s[ ✝ ]%s %s\n' "$G" "$N" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$G" "$N" "$*"; }
warn() { printf '%s[ !! ]%s %s\n' "$R" "$N" "$*"; }
run()  { if ((DRY)); then printf '%s  > %s%s\n' "$D" "$*" "$N"; else "$@"; fi; }

hack_progress() {
  local msg="$1" i bar=""
  [[ -t 1 ]] && ((!DRY)) || { log "$msg"; return; }
  for ((i = 0; i <= 20; i++)); do
    bar=$(printf '%*s' "$i" '' | tr ' ' '█')
    printf '\r%s[ ✝ ]%s %-34s %s[%-20s]%s %3d%%' "$G" "$N" "$msg" "$g" "$bar" "$N" $((i * 5))
    sleep 0.015
  done
  printf '\n'
}

# ── checks ──────────────────────────────────────────────────
banner
if [[ $EUID -eq 0 ]]; then warn "Запускай НЕ от root (без sudo) — пароль спросят сами."; exit 1; fi
command -v pacman >/dev/null || { warn "Нужен CachyOS / Arch (pacman)."; exit 1; }

if [[ -z "$SKIN" ]]; then
  printf '%sВыбери скин:%s\n' "$W" "$N"
  printf '  %s1)%s 🐾 Furry   — фурри-обои, неон-сакура\n' "$G" "$N"
  printf '  %s2)%s ✝  Hacker  — матрица, светящиеся кресты, зелёный/красный неон\n' "$G" "$N"
  read -rp "$(printf '%sroot@niri:~# %s' "$G" "$N")" choice </dev/tty || choice=1
  [[ "$choice" == 2 ]] && SKIN=hacker || SKIN=furry
fi
ok "Скин: $SKIN"
if ((DRY)); then warn "DRY-RUN: ничего не меняется"; fi

# ── packages ────────────────────────────────────────────────
PKGS=(
  niri noctalia xwayland-satellite xdg-desktop-portal-gnome xdg-desktop-portal-gtk
  kitty alacritty fuzzel fastfetch btop cava dolphin firefox
  ttf-jetbrains-mono-nerd noto-fonts-cjk breeze-icons adw-gtk-theme
  imagemagick yt-dlp ffmpeg python-gobject gtk4 libadwaita libnotify
  hyprpicker wf-recorder slurp grim wl-clipboard cliphist brightnessctl playerctl
)
if ((DO_PKGS)); then
  log "Ставлю пакеты (pacman спросит пароль)…"
  run sudo pacman -S --needed --noconfirm "${PKGS[@]}"
  ok "Пакеты на месте"
fi

# ── backup ──────────────────────────────────────────────────
hack_progress "Бэкап старых конфигов"
run mkdir -p "$BACKUP"
for d in niri noctalia kitty alacritty fastfetch fuzzel; do
  if [[ -e "$CFG/$d" ]]; then run cp -a "$CFG/$d" "$BACKUP/"; fi
done
ok "Бэкап: $BACKUP"

# ── configs ─────────────────────────────────────────────────
hack_progress "Внедряю конфиги"
run mkdir -p "$CFG" "$BIN" "$APPS" "$WALL_DIR"
for d in niri noctalia kitty alacritty fastfetch fuzzel; do
  run rm -rf "$CFG/$d"
  run cp -a "$SRC/config/$d" "$CFG/$d"
done
run mkdir -p "$CFG/kitty/themes" "$CFG/alacritty/themes"
# empty theme stubs so kitty/alacritty start before noctalia generates colors
((DRY)) || { [[ -f "$CFG/kitty/themes/noctalia.conf" ]] || : > "$CFG/kitty/themes/noctalia.conf"
             [[ -f "$CFG/alacritty/themes/noctalia.toml" ]] || : > "$CFG/alacritty/themes/noctalia.toml"; }

hack_progress "Скрипты и программы"
for f in "$SRC"/bin/*; do run install -m755 "$f" "$BIN/"; done
for f in "$SRC"/applications/*.desktop; do
  ((DRY)) || sed "s#@HOME@#$HOME#g" "$f" > "$APPS/$(basename "$f")"
done

run mkdir -p "$HOME/.local/share/kio/servicemenus"
for f in "$SRC"/servicemenus/*.desktop; do
  if ((!DRY)); then
    d="$HOME/.local/share/kio/servicemenus/$(basename "$f")"
    sed "s#@HOME@#$HOME#g" "$f" > "$d"; chmod +x "$d"
  fi
done

hack_progress "Загружаю обои"
run cp --update=none "$SRC"/wallpapers/* "$WALL_DIR/"
run cp --update=none "$SRC"/wallpapers-hacker/* "$WALL_DIR/"

if [[ "$SKIN" == hacker ]]; then
  DEFAULT_WALL="$WALL_DIR/09-blood-code-cross.png"
else
  DEFAULT_WALL="$WALL_DIR/01-twilight-furry-street.png"
fi
if ((!DRY)); then
  sed -i "s#@HOME@#$HOME#g" "$CFG/noctalia/config.toml"
  sed -i "s#^path = \".*\"#path = \"$DEFAULT_WALL\"#" "$CFG/noctalia/config.toml"
fi
ok "Обои по умолчанию: $(basename "$DEFAULT_WALL")"

# ── validate / reload ──────────────────────────────────────
if ((!DRY)) && command -v niri >/dev/null; then
  if niri validate -c "$CFG/niri/config.kdl" >/dev/null 2>&1; then
    ok "niri validate: конфиг без ошибок"
  else
    warn "niri validate нашёл ошибку:"; niri validate -c "$CFG/niri/config.kdl" || true
  fi
  if [[ -n "${NIRI_SOCKET:-}" ]] && pgrep -x noctalia >/dev/null; then
    noctalia msg wallpaper-set "$DEFAULT_WALL" >/dev/null 2>&1 || true
  fi
fi

cat <<EOF

${R}      ✚ ━━━━━━━━━━━━━━━━━━━━  ACCESS GRANTED  ━━━━━━━━━━━━━━━━━━━━ ✚${N}

${W}Дальше:${N} выйди из сессии → на экране входа выбери ${G}Niri${N} → войди.
Монитор (частота/разрешение): ${g}~/.config/niri/cfg/display.kdl${N}  (смотри ${g}niri msg outputs${N})

${W}Главные клавиши${N} (Mod = Win):
  ${G}Mod+Space${N}  лаунчер          ${G}Mod+T${N}  терминал        ${G}Mod+B${N} браузер
  ${G}Mod+E${N}      файлы            ${G}Mod+Q${N}  закрыть окно    ${G}Mod+Tab${N} обзор
  ${G}Mod+Ctrl+W${N} выбор обоев (цвета системы подстроятся)  ${G}Mod+V${N} буфер обмена
  ${G}Mod+S${N}      центр управления ${G}Mod+Shift+S${N} скриншот  ${G}Mod+Alt+L${N} блокировка
  ${G}Mod+/${N}      все клавиши
  Картинки: ПКМ по файлу в Dolphin → «Скопировать изображение», ${G}Mod+V${N} — история (и картинки)
  Загрузчик видео: в лаунчере ищи «${G}FFmpeg Загрузчик${N}»
EOF
