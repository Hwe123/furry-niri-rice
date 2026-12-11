#!/usr/bin/env bash
# started as `sh install.sh` / from fish: re-run under bash (the script needs bash)
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
# 🐾 FURRY RICE — installer for CachyOS / Arch
# Niri 26.04 + Noctalia v5, binds from AngelOS-Dotfiles, wallpaper-driven colors.
#
#   ./install.sh               interactive (choose components)
#   ./install.sh --furry       no questions about the look
#   ./install.sh --no-packages only copy configs
#   ./install.sh --dry-run     show what would happen, change nothing
#   ./install.sh --update      used by furry-rice-update: keeps display.kdl/user.kdl
#   ./install.sh --no-autoupdate  don't enable the hourly update check
#   ./install.sh --eac         also set up the CachyOS EAC kernel (games with Easy Anti-Cheat), no question
#   ./install.sh --no-eac      don't touch the kernel
#   ./install.sh --no-roblox   without the Roblox sandbox (Sober + macro in a nested labwc)
#   ./install.sh --sober       also install Sober (Roblox) from Flathub
#   ./install.sh --no-live     don't make live (video) versions of the wallpapers
#   ./install.sh --laptop      laptop extras even if no battery is seen (--no-laptop: never)
#   (the shell is always the own QML one on Quickshell since v2.7; --qml / --no-qml are accepted and do nothing)
#   ./install.sh --yes         no menu: defaults for everything not given as a flag
# With no flags on a terminal: a menu (arrows, Space, Enter) asks which components.

set -euo pipefail
# fd 9 is furry-rice-update's lock: never hand it to the background helpers we start (Hub, game watcher, …),
# or they keep the lock forever and every later update silently skips / hangs
exec 9>&- 2>/dev/null || true

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
WALL_DIR="$HOME/Pictures/Wallpapers/Furry"
BACKUP="$HOME/.config-backup-furry-rice-$(date +%Y%m%d-%H%M%S)"
[[ " $* " == *" --update "* ]] && BACKUP="$HOME/.config-backup-furry-rice-before-update"

SKIN=""
DO_PKGS=1
DRY=0
UPDATE=0
AUTO=0
AUTOUPDATE=1
EAC=ask
ROBLOX=1
SOBER=0
LIVE=1
AUTOLOGIN=ask
YES=0
QML=1
# laptop = there is a battery (or the machine says it is a laptop / convertible)
LAPTOP=0
if compgen -G "/sys/class/power_supply/BAT*" >/dev/null \
   || [[ "$(hostnamectl chassis 2>/dev/null)" =~ ^(laptop|notebook|convertible|tablet)$ ]]; then LAPTOP=1; fi
declare -A GIVEN=()
STATE_DIR="$CFG/furry-rice"

# 🐾 v3.0: the rice is called Furry Rice now. Its folders, programs and units move over to the new name, once.
# A link stays at each old place for the old updater that may be running this very update; furry-rice-update
# removes those links on its next run.
OLD=furry-niri
if ((!DRY)); then
  _D="${XDG_DATA_HOME:-$HOME/.local/share}" _S="${XDG_STATE_HOME:-$HOME/.local/state}" _K="${XDG_CACHE_HOME:-$HOME/.cache}"
  for _p in "$CFG/$OLD|$CFG/furry-rice" "$_S/$OLD|$_S/furry-rice" "$_K/$OLD|$_K/furry-rice" \
            "$_D/$OLD|$_D/furry-rice-updates" "$_D/$OLD-rice|$_D/furry-rice"; do
    _o=${_p%%|*} _n=${_p#*|}
    if [[ -d "$_o" && ! -L "$_o" && ! -e "$_n" ]]; then mv "$_o" "$_n" && ln -s "$_n" "$_o"; fi
  done
  for _f in "$BIN/$OLD"-*; do
    [[ -e "$_f" && ! -L "$_f" ]] || continue
    rm -f "$_f"; ln -s "$BIN/furry-rice-${_f##*/$OLD-}" "$_f"
  done
  for _u in update autopublish; do
    if [[ -e "$CFG/systemd/user/$OLD-$_u.timer" ]]; then
      systemctl --user disable --now "$OLD-$_u.timer" >/dev/null 2>&1 || true
      rm -f "$CFG/systemd/user/$OLD-$_u".{service,timer}
      [[ $_u == autopublish && -d "$SRC/tools/autopublish" ]] && \
        cp "$SRC"/tools/autopublish/furry-rice-autopublish.{service,timer} "$CFG/systemd/user/" && _PUB=1
    fi
  done
  rm -f "$_D/applications/io.${OLD/-/}."*.desktop "$_D/icons/hicolor/256x256/apps/$OLD.png" "$CFG/fish/conf.d/$OLD.fish"
  [[ -f "$CFG/fish/conf.d/$OLD-autostart.fish" ]] && mv "$CFG/fish/conf.d/$OLD-autostart.fish" "$CFG/fish/conf.d/furry-rice-autostart.fish"
  # your own files that call the old programs (own keys in user.kdl, panel buttons, login snippet)
  for _f in "$CFG"/niri/cfg/*.kdl "$CFG"/noctalia/*.toml "$CFG/fish/conf.d/furry-rice-autostart.fish" "$HOME"/.{profile,bash_profile,zprofile}; do
    [[ -f "$_f" ]] && grep -q "$OLD\|${OLD/-/}" "$_f" && sed -i "s/$OLD-rice/furry-rice/g; s/$OLD/furry-rice/g; s/${OLD/-/}/furryrice/g" "$_f"
  done
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi
for a in "$@"; do
  case "$a" in
    --furry) SKIN=furry; SKIN_FROM_FLAG=1 ;;
    --nuclear) SKIN=furry; SKIN_FROM_FLAG=1 ;;   # old flag: the Nuclear Red skin is gone (v2.5)
    --no-packages) DO_PKGS=0; GIVEN[pkgs]=1 ;;
    --no-roblox) ROBLOX=0; GIVEN[roblox]=1 ;;
    --sober) SOBER=1; GIVEN[sober]=1 ;;
    --no-live) LIVE=0; GIVEN[live]=1 ;;
    --laptop) LAPTOP=1; GIVEN[laptop]=1 ;;
    --qml) QML=1; GIVEN[qml]=1 ;;
    --no-qml) QML=1; GIVEN[qml]=1; echo "🐾 --no-qml больше не нужен: вся оболочка теперь на QML (Quickshell)" ;;
    --no-laptop) LAPTOP=0; GIVEN[laptop]=1 ;;
    --yes|-y) YES=1 ;;
    --dry-run) DRY=1 ;;
    --update) UPDATE=1 ;;
    --auto) AUTO=1; DO_PKGS=0 ;;
    --no-autoupdate) AUTOUPDATE=0; GIVEN[autoupdate]=1 ;;
    --eac) EAC=1; GIVEN[eac]=1 ;;
    --no-eac) EAC=0; GIVEN[eac]=1 ;;
    -h|--help) sed -n '4,24p' "$0"; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
  esac
done

# ── furry style ─────────────────────────────────────────────
G=$'\e[1;35m'; g=$'\e[0;35m'; R=$'\e[1;31m'; W=$'\e[1;37m'; D=$'\e[2;35m'; N=$'\e[0m'
# TTY (text console, no desktop): its font has no emoji, and no Cyrillic at all by default
TTY_MODE=0; X="🐾"; BAR="█"
if [[ "${TERM:-}" == linux ]]; then
  TTY_MODE=1; X="+"; BAR="#"
  setfont cyr-sun16 2>/dev/null || true   # Russian letters readable right now (this console only)
fi

banner() {
  clear 2>/dev/null || true
  if ((TTY_MODE)); then
    printf '%s\n   +---------------------------------------------+\n   |   F U R R Y   R I C E   (TTY)               |\n   |   niri + noctalia v5 . AngelOS binds        |\n   +---------------------------------------------+%s\n\n' "$G" "$N"
    return
  fi
  cat <<EOF
${G}
     🐾          ███████╗██╗   ██╗██████╗ ██████╗ ██╗   ██╗          🐾
                 ██╔════╝██║   ██║██╔══██╗██╔══██╗╚██╗ ██╔╝
       🐾        █████╗  ██║   ██║██████╔╝██████╔╝ ╚████╔╝        🐾
                 ██╔══╝  ██║   ██║██╔══██╗██╔══██╗  ╚██╔╝
     🐾          ██║     ╚██████╔╝██║  ██║██║  ██║   ██║          🐾
                 ╚═╝      ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝   ╚═╝
${W}      ♥ ━━━━━━━━━━━━━━━━━━━━  R I C E  ━━━━━━━━━━━━━━━━━━━━ ♥${N}
${g}          niri · QML · AngelOS binds · wallpaper colors${N}

EOF
}

log()  { printf '%s[ %s ]%s %s\n' "$G" "$X" "$N" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$G" "$N" "$*"; }
warn() { printf '%s[ !! ]%s %s\n' "$R" "$N" "$*"; }
run()  { if ((DRY)); then printf '%s  > %s%s\n' "$D" "$*" "$N"; else "$@"; fi; }

paw_progress() {
  local msg="$1" i bar=""
  [[ -t 1 ]] && ((!DRY)) || { log "$msg"; return; }
  for ((i = 0; i <= 20; i++)); do
    bar=$(printf '%*s' "$i" '' | tr ' ' "$BAR")
    printf '\r%s[ '"$X"' ]%s %-34s %s[%-20s]%s %3d%%' "$G" "$N" "$msg" "$g" "$bar" "$N" $((i * 5))
    sleep 0.015
  done
  printf '\n'
}

# ── menu: arrows / j k move, Space ticks, Enter goes on (plain bash, works in a TTY too) ──
UI=0
if ((!UPDATE && !AUTO && !DRY && !YES)) && { : </dev/tty; } 2>/dev/null && [[ -t 1 ]]; then UI=1; fi
UI_CUR="🐾"; UI_AR="↑↓"; ((TTY_MODE)) && { UI_CUR=">"; UI_AR="стрелки"; }
_ui_key() {  # one key from the keyboard: up down space enter a or a digit
  local k rest
  IFS= read -rsn1 k </dev/tty || { echo enter; return; }
  case "$k" in
    $'\e') read -rsn2 -t 0.05 rest </dev/tty || true
           case "$rest" in '[A'|'OA') echo up ;; '[B'|'OB') echo down ;; *) echo esc ;; esac ;;
    '') echo enter ;;
    ' ') echo space ;;
    k|K) echo up ;; j|J) echo down ;;
    [0-9a]) echo "$k" ;;
    *) echo other ;;
  esac
}
# ui_one "question" default_index "label|hint" … → UI_PICK (0-based)
ui_one() {
  local q="$1" i n key; UI_PICK="$2"; shift 2
  local -a opts=("$@"); n=${#opts[@]}
  ((UI)) || return 0
  printf '\e[?25l' >/dev/tty
  while :; do
    printf '%s%s%s\n' "$W" "$q" "$N" >/dev/tty
    for ((i = 0; i < n; i++)); do
      if ((i == UI_PICK)); then printf '  %s%s %s%s  %s%s%s\n' "$G" "$UI_CUR" "${opts[i]%%|*}" "$N" "$D" "${opts[i]#*|}" "$N"
      else printf '    %s  %s%s%s\n' "${opts[i]%%|*}" "$D" "${opts[i]#*|}" "$N"; fi
    done >/dev/tty
    printf '%s  '"$UI_AR"' выбрать · Enter — дальше%s\n' "$D" "$N" >/dev/tty
    key="$(_ui_key)"
    case "$key" in
      up) ((UI_PICK = (UI_PICK + n - 1) % n)) ;;
      down) ((UI_PICK = (UI_PICK + 1) % n)) ;;
      [1-9]) ((key <= n)) && UI_PICK=$((key - 1)) ;;
      enter) printf '\e[%dA\e[J%s%s%s %s%s%s\n' $((n + 2)) "$W" "$q" "$N" "$G" "${opts[UI_PICK]%%|*}" "$N" >/dev/tty; break ;;
    esac
    printf '\e[%dA\e[J' $((n + 2)) >/dev/tty
  done
  printf '\e[?25h' >/dev/tty
}
# ui_many "question" "id|label|hint|0/1" … → UI_ON[id]=1 for ticked ones
declare -A UI_ON=()
ui_many() {
  local q="$1" i n key cur=0 id; shift
  local -a opts=("$@") ids=(); n=${#opts[@]}
  for ((i = 0; i < n; i++)); do
    IFS='|' read -r id _ _ on <<<"${opts[i]}"; ids+=("$id"); UI_ON[$id]=$on
  done
  ((UI)) || return 0
  printf '\e[?25l' >/dev/tty
  while :; do
    printf '%s%s%s\n' "$W" "$q" "$N" >/dev/tty
    for ((i = 0; i < n; i++)); do
      IFS='|' read -r id label hint _ <<<"${opts[i]}"
      local box="[ ]"; ((UI_ON[$id])) && box="[x]"
      if ((i == cur)); then printf '  %s%s %s %s%s  %s%s%s\n' "$G" "$UI_CUR" "$box" "$label" "$N" "$D" "$hint" "$N"
      else printf '    %s %s  %s%s%s\n' "$box" "$label" "$D" "$hint" "$N"; fi
    done >/dev/tty
    printf '%s  '"$UI_AR"' двигать · Пробел — вкл/выкл · a — всё · Enter — дальше%s\n' "$D" "$N" >/dev/tty
    key="$(_ui_key)"
    case "$key" in
      up) ((cur = (cur + n - 1) % n)) ;;
      down) ((cur = (cur + 1) % n)) ;;
      space) id="${ids[cur]}"; UI_ON[$id]=$((1 - UI_ON[$id])) ;;
      [1-9]) ((key <= n)) && { id="${ids[key - 1]}"; UI_ON[$id]=$((1 - UI_ON[$id])); cur=$((key - 1)); } ;;
      a) local all=1; for id in "${ids[@]}"; do ((UI_ON[$id])) || all=0; done
         for id in "${ids[@]}"; do UI_ON[$id]=$((1 - all)); done ;;
      enter) printf '\e[%dA\e[J%s%s%s\n' $((n + 2)) "$W" "$q" "$N" >/dev/tty
             for ((i = 0; i < n; i++)); do IFS='|' read -r id label _ _ <<<"${opts[i]}"
               ((UI_ON[$id])) && printf '  %s[x]%s %s\n' "$G" "$N" "$label" >/dev/tty; done
             break ;;
    esac
    printf '\e[%dA\e[J' $((n + 2)) >/dev/tty
  done
  printf '\e[?25h' >/dev/tty
}
trap 'printf "\e[?25h" >/dev/tty 2>/dev/null || true' EXIT

# ── checks ──────────────────────────────────────────────────
if ((UPDATE)); then
  if ((TTY_MODE)); then printf '%s+ ---- FURRY RICE . UPDATE ---- +%s\n\n' "$R" "$N"
  else printf '%s✚ ━━━━━━━━  FURRY RICE · UPDATE  ━━━━━━━━ ✚%s\n\n' "$R" "$N"; fi
  [[ -z "$SKIN" && -f "$STATE_DIR/skin" ]] && SKIN="$(cat "$STATE_DIR/skin")"
  SKIN=furry   # one skin since v2.5 (Hacker and Nuclear Red are gone)
else
  banner
fi
if [[ $EUID -eq 0 ]]; then warn "Запускай НЕ от root (без sudo) — пароль спросят сами."; exit 1; fi
command -v pacman >/dev/null || { warn "Нужен CachyOS / Arch (pacman)."; exit 1; }

SKIN=furry

# what to install: one screen with checkboxes (flags given on the command line are not asked)
if ((!UPDATE && !AUTO)); then
  DM_ON=0; systemctl is-enabled -q display-manager.service 2>/dev/null && DM_ON=1
  ITEMS=()
  [[ -z "${GIVEN[pkgs]:-}" ]] && ITEMS+=("pkgs|Программы райса|niri, Noctalia, kitty, шрифты… (нужен пароль)|1")
  [[ -z "${GIVEN[eac]:-}" && "$(uname -r)" != *-eac ]] && ITEMS+=("eac|Ядро CachyOS EAC|игры с Easy Anti-Cheat, компьютер грузится в него|1")
  [[ -z "${GIVEN[roblox]:-}" ]] && ITEMS+=("roblox|Песочница Roblox|Sober + макрос в отдельном окне (Mod+Ctrl+G)|1")
  if [[ -z "${GIVEN[sober]:-}" ]] && ! flatpak info org.vinegarhq.Sober >/dev/null 2>&1; then
    ITEMS+=("sober|Sober (Roblox) из Flathub|скачает ≈1 ГБ|0")
  fi
  [[ -z "${GIVEN[laptop]:-}" ]] && ITEMS+=("laptop|Режим ноутбука|батарея на панели, энергосбережение, сон по таймеру|$LAPTOP")
  [[ -z "${GIVEN[live]:-}" ]] && ITEMS+=("live|Живые обои|видео из каждой картинки, в фоне ≈2 мин|1")
  [[ -z "${GIVEN[autoupdate]:-}" ]] && ITEMS+=("autoupdate|Автообновления райса|проверка раз в час, откат одной кнопкой|1")
  ((DM_ON)) || ITEMS+=("autologin|Запуск niri на tty1|экрана входа нет: войди на tty1 — и сразу niri|1")
  if ((${#ITEMS[@]})); then
    ui_many "Что поставить:" "${ITEMS[@]}"
    [[ -n "${UI_ON[pkgs]+x}" ]] && DO_PKGS=${UI_ON[pkgs]}
    ((UI)) && [[ -n "${UI_ON[eac]+x}" ]] && EAC=${UI_ON[eac]}   # the kernel only when asked on screen or with --eac
    [[ -n "${UI_ON[roblox]+x}" ]] && ROBLOX=${UI_ON[roblox]}
    [[ -n "${UI_ON[sober]+x}" ]] && SOBER=${UI_ON[sober]}
    [[ -n "${UI_ON[live]+x}" ]] && LIVE=${UI_ON[live]}
    [[ -n "${UI_ON[laptop]+x}" ]] && LAPTOP=${UI_ON[laptop]}
    [[ -n "${UI_ON[qml]+x}" ]] && QML=${UI_ON[qml]}
    [[ -n "${UI_ON[autoupdate]+x}" ]] && AUTOUPDATE=${UI_ON[autoupdate]}
    [[ -n "${UI_ON[autologin]+x}" ]] && AUTOLOGIN=${UI_ON[autologin]}
    if ((UI)); then
      echo; ui_one "Начать установку?" 0 "Да|поехали" "Нет|выйти, ничего не меняя"
      ((UI_PICK == 0)) || { warn "Отменено — ничего не изменено"; exit 0; }
      echo
    fi
  fi
fi
[[ "$EAC" == ask ]] && EAC=0
# remember the picks: updates keep them (no Roblox sandbox back after an update, …)
if ((UPDATE)) && [[ -f "$STATE_DIR/choices" ]]; then
  # shellcheck disable=SC1091
  source "$STATE_DIR/choices"
elif ((!UPDATE && !DRY)); then
  mkdir -p "$STATE_DIR"; printf 'ROBLOX=%s\nLIVE=%s\nLAPTOP=%s\nQML=%s\n' "$ROBLOX" "$LIVE" "$LAPTOP" "$QML" > "$STATE_DIR/choices"
fi
if ((DRY)); then warn "DRY-RUN: ничего не меняется"; fi

# ── packages ────────────────────────────────────────────────
PKGS=(
  niri noctalia xwayland-satellite xdg-desktop-portal-gnome xdg-desktop-portal-gtk
  kitty alacritty fuzzel fastfetch btop cava nautilus firefox qt6ct
  ttf-jetbrains-mono-nerd noto-fonts-cjk noto-fonts-emoji papirus-icon-theme adw-gtk-theme wl-clipboard wtype
  imagemagick yt-dlp ffmpeg python-gobject python-cairo gtk4 gtk4-layer-shell libadwaita libnotify
  zenity hyprpicker mpvpaper wf-recorder slurp grim cliphist brightnessctl playerctl
  labwc flatpak python-pillow
)
((QML)) && PKGS+=(quickshell)
if ((LAPTOP)); then
  PKGS+=(upower)
  # power profiles (Noctalia's ⚡ button) — unless TLP / auto-cpufreq already run power, they fight each other
  pacman -Q tlp auto-cpufreq >/dev/null 2>&1 || PKGS+=(power-profiles-daemon)
  # NVIDIA + built-in GPU: `prime-run game` starts a program on the NVIDIA card
  if grep -qi nvidia <<<"$(grep -iE 'vga|3d|display' <<<"$(lspci 2>/dev/null)")" \
     && grep -qiE 'intel|amd|ati' <<<"$(grep -iE 'vga|3d|display' <<<"$(lspci 2>/dev/null)")"; then PKGS+=(nvidia-prime); fi
fi
if ((DO_PKGS)); then
  mapfile -t MISSING < <(pacman -T "${PKGS[@]}" || true)
  if ((${#MISSING[@]})); then
    log "Ставлю пакеты: ${MISSING[*]} (pacman спросит пароль)…"
    # a package problem (no password, cancelled, not in repos) must never stop the update: wallpapers & configs still go on
    if ! run sudo pacman -S --needed --noconfirm "${MISSING[@]}"; then
      for p in "${MISSING[@]}"; do run sudo pacman -S --needed --noconfirm "$p" || warn "Не удалось поставить $p — пропускаю"; done
    fi
  fi
  ok "Пакеты: готово"
fi
# niri / Noctalia at least as new as the rice owner's: older ones don't know the newer effects and settings
# (niri even ignores the whole config then). Full system upgrade = the safe way on Arch (no partial upgrades).
if ((!DRY)) && ((!AUTO)) && [[ -t 0 ]] && [[ -f "$SRC/state/current.env" ]]; then
  NEED_UP=()
  for pk in niri noctalia; do
    want="$(sed -n "s/^OWNER_${pk^^}=\"\(.*\)\"/\1/p" "$SRC/state/current.env")"
    have="$(pacman -Q "$pk" 2>/dev/null | awk '{print $2}')"
    if [[ -n "$want" && -n "$have" ]] && (( $(vercmp "$have" "$want") < 0 )); then NEED_UP+=("$pk $have → $want"); fi
  done
  if ((${#NEED_UP[@]})); then
    log "Устарели: ${NEED_UP[*]} — обновляю систему (sudo pacman -Syu), иначе не все эффекты заработают…"
    sudo pacman -Syu --noconfirm || warn "Обновление системы не прошло. Сделай вручную: sudo pacman -Syu — и потом furry-rice-update --force"
  fi
fi

# the paw intro covers the screen at once as a layer above everything with gtk4-layer-shell (without it: a window)
if ((!DRY)) && ((!AUTO)) && [[ -t 0 ]] && [[ ! -e /usr/lib/libgtk4-layer-shell.so ]]; then
  log "Ставлю gtk4-layer-shell для V-интро (нужен пароль)…"
  sudo pacman -S --needed --noconfirm gtk4-layer-shell || warn "gtk4-layer-shell не поставился — интро будет обычным окном"
fi
# live wallpapers need mpvpaper: always make sure it's there (even with --no-packages)
if ((!DRY)) && ((!AUTO)) && [[ -t 0 ]] && ! command -v mpvpaper >/dev/null; then
  log "Ставлю mpvpaper для живых обоев (нужен пароль)…"
  # CachyOS has it in its repo; on plain Arch / EndeavourOS it's in the AUR
  sudo pacman -S --needed --noconfirm mpvpaper \
    || { command -v paru >/dev/null && paru -S --needed --noconfirm mpvpaper; } \
    || { command -v yay >/dev/null && yay -S --needed --noconfirm mpvpaper; } \
    || warn "mpvpaper не поставился — живые обои не будут работать. Вручную: sudo pacman -S --needed --noconfirm mpvpaper (или paru -S mpvpaper)"
fi

# NVIDIA: niri keeps ~1 GiB of free video memory without this driver profile (niri wiki → Nvidia).
# The game gets that VRAM back. Needs root once; updates in the background never ask.
NV_PROFILE=/etc/nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json
if ((!DRY)) && ((!AUTO)) && [[ -t 0 && -d /proc/driver/nvidia && ! -f "$NV_PROFILE" ]]; then
  log "NVIDIA: профиль драйвера для niri (возвращает играм ~1 ГБ видеопамяти, нужен пароль)…"
  sudo install -Dm644 "$SRC/config/nvidia/$(basename "$NV_PROFILE")" "$NV_PROFILE" \
    && ok "NVIDIA-профиль для niri установлен (заработает после перезахода)" \
    || warn "NVIDIA-профиль не поставился. Вручную: sudo install -Dm644 $SRC/config/nvidia/$(basename "$NV_PROFILE") $NV_PROFILE"
fi

# ── 🛡 CachyOS EAC kernel (Easy Anti-Cheat games) ─────────
# Official CachyOS tool eac-setup (cachyos-settings): linux-cachyos-eac + driver NVIDIA, Secure Boot keys,
# its own «CachyOS EAC» boot entry. We then put that entry first, so the PC boots straight into it.
if ((UPDATE || AUTO)); then EAC=0; fi
if [[ "$EAC" == 1 && "$(uname -r)" == *-eac ]]; then EAC=0; ok "Ядро EAC уже работает ($(uname -r))"; fi
if [[ "$EAC" == 1 ]]; then
  paw_progress "Ядро CachyOS EAC"
  if [[ ! -d /sys/firmware/efi ]]; then
    warn "Ядро EAC: нужен UEFI (система загружена в режиме Legacy/BIOS) — пропускаю"
  elif ! command -v eac-setup >/dev/null && ! run sudo pacman -S --needed --noconfirm cachyos-settings; then
    warn "Ядро EAC: нет eac-setup (он есть только в CachyOS) — пропускаю"
  elif ((DRY)); then
    run sudo eac-setup -y
  elif sudo eac-setup -y; then
    EAC_NUM="$(efibootmgr 2>/dev/null | grep -iF '\EFI\cachyos-eac\systemd-bootx64.efi' | sed -n 's/^Boot\([0-9A-F]\{4\}\)\*.*/\1/p' | head -n1)"
    if [[ -n "$EAC_NUM" ]]; then
      REST="$(efibootmgr | sed -n 's/^BootOrder: //p' | tr ',' '\n' | grep -vx "$EAC_NUM" | paste -sd, -)"
      if sudo efibootmgr --quiet --bootorder "$EAC_NUM${REST:+,$REST}"; then
        ok "Ядро EAC стоит и грузится первым (обычное ядро осталось в меню загрузки)"
      else
        warn "Ядро EAC стоит, но порядок загрузки не поменялся: выбирай «CachyOS EAC» при старте или sudo eac-setup boot"
      fi
    else
      warn "Ядро EAC стоит, но запись «CachyOS EAC» не найдена: запусти sudo eac-setup ещё раз"
    fi
    EAC_DONE=1
  else
    warn "eac-setup не закончил (часто нужен Setup Mode в BIOS). Повтори позже: sudo eac-setup"
  fi
fi

# ── backup ──────────────────────────────────────────────────
paw_progress "Бэкап старых конфигов"
if ((UPDATE)) && ((!DRY)); then rm -rf "$BACKUP"; fi
run mkdir -p "$BACKUP"
for d in niri noctalia quickshell kitty alacritty fastfetch fuzzel; do
  if [[ -e "$CFG/$d" ]]; then run cp -a "$CFG/$d" "$BACKUP/"; fi
done
ok "Бэкап: $BACKUP"

# Save the current wallpaper before Noctalia sees the new configuration.
LOCAL_WALL=""
if ((UPDATE)); then
  LOCAL_WALL="$(noctalia msg wallpaper-get 2>/dev/null || true)"
  if [[ ! -f "$LOCAL_WALL" ]]; then
    LOCAL_WALL="$(cat "$STATE_DIR/last-wallpaper" 2>/dev/null || true)"
  fi
fi

# ── configs ─────────────────────────────────────────────────
paw_progress "Внедряю конфиги"
run mkdir -p "$CFG" "$BIN" "$APPS" "$WALL_DIR"
# personal files survive updates: monitor setup, own binds
KEEP=(niri/cfg/display.kdl niri/cfg/user.kdl niri/cfg/keyboard.kdl)
KEEP_TMP="$(mktemp -d)"
# your weather city / °C°F live in noctalia/config.toml: carry them over too
OLD_PLACE="$(awk '/^\[/{p=($0=="[location]"||$0=="[weather]")} p' "$CFG/noctalia/config.toml" 2>/dev/null || true)"
for k in "${KEEP[@]}"; do
  if [[ -f "$CFG/$k" ]]; then mkdir -p "$KEEP_TMP/$(dirname "$k")"; cp -a "$CFG/$k" "$KEEP_TMP/$k"; fi
done
# fresh install: clean folders. Update: copy OVER them — your own extra files there (themes, includes, scripts) stay;
# only files an older rice version shipped and this one doesn't are removed
SHIPPED="$STATE_DIR/shipped-config-files"
NEW_SHIPPED="$(cd "$SRC/config" && find niri noctalia quickshell kitty alacritty fastfetch fuzzel -type f 2>/dev/null | sort)"
if ((UPDATE)) && [[ -f "$SHIPPED" ]]; then
  while IFS= read -r old_f; do
    [[ -n "$old_f" && "$old_f" != *..* ]] || continue
    grep -qxF "$old_f" <<<"$NEW_SHIPPED" || run rm -f "$CFG/$old_f"
  done < "$SHIPPED"
fi
for d in niri noctalia quickshell kitty alacritty fastfetch fuzzel; do
  if ((UPDATE)) && [[ -d "$CFG/$d" && -f "$SHIPPED" ]]; then
    run cp -a "$SRC/config/$d/." "$CFG/$d/"
  else
    run rm -rf "$CFG/$d"
    run cp -a "$SRC/config/$d" "$CFG/$d"
  fi
done
if ((!DRY)); then mkdir -p "$STATE_DIR"; printf '%s\n' "$NEW_SHIPPED" > "$SHIPPED"; fi
if ((!DRY)); then
  cp -a "$KEEP_TMP/." "$CFG/" 2>/dev/null || true
fi
rm -rf "$KEEP_TMP"
# 🦀 Build native Rust CLI backend (furry-rice-rs) if cargo is available
_CARGO="$(command -v cargo || true)"
[[ -z "$_CARGO" && -x "$HOME/.cargo/bin/cargo" ]] && _CARGO="$HOME/.cargo/bin/cargo"
if ((!DRY)) && [[ -n "$_CARGO" && -f "$SRC/rust/Cargo.toml" ]]; then
  if "$_CARGO" build --release --manifest-path "$SRC/rust/Cargo.toml" >/dev/null 2>&1; then
    install -m755 "$SRC/rust/target/release/furry-rice-rs" "$BIN/furry-rice-rs"
  fi
fi
# Let the bundled widgets and bar take effect while retaining the local theme on update.
if ((!DRY)) && [[ -x "$BIN/furry-rice-rs" ]]; then
  if ((UPDATE)); then
    "$BIN/furry-rice-rs" state-clean --all --keep-theme --keep-widgets >/dev/null 2>&1 || true
    if [[ -d "$BACKUP/noctalia/palettes" ]]; then
      cp -r --update=none "$BACKUP/noctalia/palettes/." "$CFG/noctalia/palettes/"
    fi
  else
    "$BIN/furry-rice-rs" state-clean --all >/dev/null 2>&1 || true
  fi
fi
# desktop widgets: put this machine's monitor name and $HOME in (or drop the file if we can't tell)
if [[ -z "${NIRI_SOCKET:-}" ]]; then
  for _s in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/niri.*.sock; do
    [[ -S "$_s" ]] && { export NIRI_SOCKET="$_s"; break; }
  done
fi
MON="$(niri msg -j outputs 2>/dev/null | python3 -c 'import json,sys; o=json.load(sys.stdin); print(next(iter(o)) if o else "")' 2>/dev/null || true)"
if [[ -z "$MON" ]]; then
  for _st in /sys/class/drm/card*-*/status; do
    if [[ -r "$_st" && "$(cat "$_st" 2>/dev/null || true)" == connected ]]; then
      MON="$(basename "$(dirname "$_st")" | sed 's/^card[0-9]*-//')"
      break
    fi
  done
fi
for DW in "$CFG/noctalia/desktop-widgets.toml" "$CFG/noctalia/owner-settings.toml"; do
  if ((!DRY)) && [[ -f "$DW" ]]; then
    sed -i "s#@HOME@#$HOME#g" "$DW"
    if grep -q "@OUTPUT@" "$DW"; then
      if [[ -n "$MON" ]]; then sed -i "s/@OUTPUT@/$MON/g" "$DW"
      else rm -f "$DW"; fi
    fi
  fi
done
# v2.10: Noctalia's own desktop widgets stay off (they were drawn on top of the shell's, with square corners);
# the shell keeps its on/off in shell_enabled
DW="$CFG/noctalia/desktop-widgets.toml"
if ((!DRY)) && [[ -f "$DW" ]] && ! grep -q '^shell_enabled' "$DW"; then
  sed -i -E '0,/^enabled = (true|false)/s//enabled = false   # Noctalia'"'"'s own widgets stay off: the QML shell draws them\nshell_enabled = \1/' "$DW"
fi
if ((!DRY)) && [[ -n "$OLD_PLACE" ]]; then
  printf '\n%s\n' "$OLD_PLACE" >> "$CFG/noctalia/config.toml"
fi
run mkdir -p "$CFG/kitty/themes" "$CFG/alacritty/themes"
# empty theme stubs so kitty/alacritty start before noctalia generates colors
((DRY)) || { [[ -f "$CFG/kitty/themes/noctalia.conf" ]] || : > "$CFG/kitty/themes/noctalia.conf"
             [[ -f "$CFG/alacritty/themes/noctalia.toml" ]] || : > "$CFG/alacritty/themes/noctalia.toml"; }

paw_progress "Скрипты и программы"
for f in "$SRC"/bin/*; do if [[ -f "$f" ]]; then run install -m755 "$f" "$BIN/"; fi; done
if [[ -e "$CFG/systemd/user/furry-rice-autopublish.timer" && -f "$SRC/tools/furry-rice-publish" ]]; then
  run install -m755 "$SRC/tools/furry-rice-publish" "$BIN/furry-rice-publish"
  ((${_PUB:-0})) && systemctl --user daemon-reload >/dev/null 2>&1 && systemctl --user enable --now furry-rice-autopublish.timer >/dev/null 2>&1 || true
fi
# 🐾 notifications are Noctalia's own (animated, wallpaper colors): mako must not grab them at login
run install -Dm644 "$SRC/config/dbus/fr.emersion.mako.service" "$HOME/.local/share/dbus-1/services/fr.emersion.mako.service"
if ((!DRY)) && pgrep -x mako >/dev/null 2>&1; then pkill -x mako || true; fi
# empty mode files, so niri never warns about its optional includes
if ((!DRY)); then
  "$BIN/furry-rice-glass" init >/dev/null 2>&1 || true
  [[ -f "$CFG/niri/cfg/gamemode.kdl" ]] || echo "// 🎮 Furry Rice game mode is off" > "$CFG/niri/cfg/gamemode.kdl"
fi
# Qt apps without KDE: qt6ct, colored by Noctalia's "qt" template, Papirus-Dark icons
if ((!DRY)) && [[ ! -f "$CFG/qt6ct/qt6ct.conf" ]]; then
  mkdir -p "$CFG/qt6ct"
  printf '[Appearance]\ncolor_scheme_path=%s\ncustom_palette=true\nicon_theme=Papirus-Dark\nstandard_dialogs=xdgdesktopportal\nstyle=Fusion\n' \
    "$CFG/qt6ct/colors/noctalia.conf" > "$CFG/qt6ct/qt6ct.conf"
fi
# 📞 Telegram calls crash on niri's Wayland (OpenGL/EGL): Telegram starts through XWayland (furry-rice-telegram off = undo)
if ((!DRY)); then "$BIN/furry-rice-telegram" --quiet || true; fi
# 🐾 the paw: icon of every rice notification
run install -Dm644 "$SRC/assets/icons/furry-rice.png" "$HOME/.local/share/icons/hicolor/256x256/apps/furry-rice.png"
for f in "$SRC"/applications/*.desktop; do
  ((ROBLOX)) || [[ "$(basename "$f")" != sober-* ]] || continue
  ((DRY)) || sed "s#@HOME@#$HOME#g" "$f" > "$APPS/$(basename "$f")"
done

# fish: fastfetch with the wallpaper photo right when a terminal opens
if ((!DRY)); then
  mkdir -p "$CFG/fish/functions" "$CFG/fish/conf.d"
  install -m644 "$SRC/config/fish/functions/fastfetch.fish" "$CFG/fish/functions/fastfetch.fish"
  install -m644 "$SRC/config/fish/conf.d/furry-rice.fish" "$CFG/fish/conf.d/furry-rice.fish"
fi
# 🎮 Roblox sandbox: Sober + macro inside a nested labwc with its own XWayland (Mod+Ctrl+G)
if ((!DRY)) && ((!ROBLOX)) && ((!UPDATE)); then
  # fresh install without it: drop its keys too (they would point to missing scripts)
  sed -i '/labwc\/scripts\/sober-\|labwc\/sober-sandbox\//d' "$CFG/niri/cfg/user.kdl"
fi
if ((!DRY)) && ((ROBLOX)); then
  mkdir -p "$CFG/labwc/sober-sandbox" "$CFG/labwc/scripts"
  for f in "$SRC"/config/labwc/sober-sandbox/*; do sed "s#@HOME@#$HOME#g" "$f" > "$CFG/labwc/sober-sandbox/$(basename "$f")"; done
  for f in "$SRC"/config/labwc/scripts/*; do sed "s#@HOME@#$HOME#g" "$f" > "$CFG/labwc/scripts/$(basename "$f")"; done
  chmod +x "$CFG"/labwc/sober-sandbox/*.sh "$CFG"/labwc/sober-sandbox/*.py "$CFG"/labwc/sober-sandbox/autostart "$CFG"/labwc/scripts/sober-*.sh
fi
if ((!DRY)) && ((SOBER)) && command -v flatpak >/dev/null; then
  log "Sober (Roblox) из Flathub…"
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo \
    && flatpak install --user -y --noninteractive flathub org.vinegarhq.Sober \
    && ok "Sober установлен" || warn "Sober не поставился. Вручную: flatpak install --user flathub org.vinegarhq.Sober"
fi

# Nautilus: right click → Scripts → «Скопировать изображение» (the same as the old Dolphin menu)
if ((!DRY)); then
  mkdir -p "$HOME/.local/share/nautilus/scripts"
  printf '#!/bin/sh\n# Furry Rice: copy the picture itself into the clipboard (paste with Ctrl+V anywhere)\nset -f\nIFS=\x27\n\x27\nfor f in $NAUTILUS_SCRIPT_SELECTED_FILE_PATHS; do exec "%s/.local/bin/copy-image" "$f"; done\n' "$HOME" \
    > "$HOME/.local/share/nautilus/scripts/Скопировать изображение"
  chmod +x "$HOME/.local/share/nautilus/scripts/Скопировать изображение"
fi
# no KDE: the old Dolphin menu from earlier versions goes away
((DRY)) || rm -f "$HOME/.local/share/kio/servicemenus/copy-image.desktop"

paw_progress "Загружаю обои"
# wallpapers older versions shipped and this one doesn't (old skins): away from the wallpaper folder too
if ((!DRY)); then
  for _o in 07-hacker-cross-matrix.png 08-hacker-triple-cross.png 09-blood-code-cross.png 10-circuit-cross.png \
            11-trinity-glitch.png 12-halo-cross.png 13-red-mask.jpg 14-vendetta-cross.png 15-vendetta-matrix.png \
            16-vendetta-glitch.png 17-vendetta-halo.png 18-nuclear-core.png 19-nuclear-cross.png 20-nuclear-hazard.png 21-nuclear-fallout.png 22-v-sigil.png 23-v-fireworks.png \
            24-v-roses.png 25-v-matrix.png 26-v-smoke.png 27-v-smoke-ii.png 28-v-profile.png 29-v-relic.png \
            30-v-neon.png 31-v-exhibit.png 32-v-closeup.png 33-v-daggers.png 34-v-glance.png 35-v-subway.png 36-v-alley.png; do
    rm -f "$WALL_DIR/$_o"
  done
  rm -f "$HOME/Pictures/Wallpapers/Live/live-cross-rain."* "$HOME/Pictures/Wallpapers/Live/live-v-sigil."* "$HOME/Pictures/Wallpapers/Live/live-nuclear."* 2>/dev/null || true
fi
for _w in "$SRC"/wallpapers/*.{png,jpg,jpeg,webp}; do
  if [[ -f "$_w" ]]; then run cp --update=none "$_w" "$WALL_DIR/"; fi
done
# every picture shows in the picker: forget a wallpaper folder the GUI may have saved over ours
ST="${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml"
if ((!DRY)) && [[ -f "$ST" ]]; then
  awk '/^\[/{w=($0=="[wallpaper]")} !(w && /^[ \t]*directory[ \t]*=/)' "$ST" > "$ST.tmp" && mv "$ST.tmp" "$ST"
fi
echo "  обоев: $(find "$WALL_DIR" -maxdepth 1 -type f \( -name '*.png' -o -name '*.jpg' \) | wc -l)"

DEFAULT_WALL="$WALL_DIR/01-twilight-furry-street.png"
if ((!DRY)); then
  sed -i "s#@HOME@#$HOME#g" "$CFG/noctalia/config.toml"
  # 🔄 wallpaper rotation every 10 min: on, unless THIS PC plays a live video wallpaper (it would change colors under it)
  python3 - "$CFG/noctalia/config.toml" "$([[ -f "$STATE_DIR/live" ]] && echo false || echo true)" <<'PYTHON' || true
import re, sys
p, on = sys.argv[1], sys.argv[2]
s = open(p).read()
m = re.search(r"(?ms)^\[wallpaper\.automation\][ \t]*\n(.*?)(?=^\[|\Z)", s)
if m:
    body = re.sub(r"(?m)^enabled\s*=.*$", f"enabled            = {on}", m.group(1), count=1)
    open(p, "w").write(s[: m.start(1)] + body + s[m.end(1):])
PYTHON
  mkdir -p "$STATE_DIR"; echo "$SKIN" > "$STATE_DIR/skin"
fi
# ── same look as the rice owner: wallpaper + color style (state/current.env) ──
OWNER_STYLE=""
if [[ -f "$SRC/state/current.env" ]]; then
  # shellcheck disable=SC1091
  source "$SRC/state/current.env"
  if ((!UPDATE)) && [[ -z "${SKIN_FROM_FLAG:-}" ]]; then
    if [[ -n "${OWNER_WALLPAPER:-}" && -f "$WALL_DIR/$OWNER_WALLPAPER" ]]; then
      DEFAULT_WALL="$WALL_DIR/$OWNER_WALLPAPER"
    fi
    OWNER_STYLE="${OWNER_STYLE_VALUE:-}"
    OWNER_LIVE_FILE="${OWNER_LIVE:-}"
  fi
fi
if [[ -f "$LOCAL_WALL" ]]; then DEFAULT_WALL="$LOCAL_WALL"; fi
if ((!DRY)); then
  python3 - "$CFG/noctalia/config.toml" "$DEFAULT_WALL" <<'PYTHON'
import json
import re
import sys
from pathlib import Path

config = Path(sys.argv[1])
path = json.dumps(sys.argv[2], ensure_ascii=False)
config.write_text(re.sub(r'(?m)^path = ".*"$', lambda _: f"path = {path}", config.read_text()))
PYTHON
fi
ok "Обои: $(basename "$DEFAULT_WALL")"

# ── cava: Noctalia colors it, but its hook fails when cava has no config yet ──
if ((!DRY)) && [[ ! -f "$CFG/cava/config" ]]; then
  mkdir -p "$CFG/cava"
  printf '[general]\nbars = 0\n\n[color]\ntheme = "noctalia"\n' > "$CFG/cava/config"
fi

# ── live (video) wallpapers ──
if [[ -d "$SRC/wallpapers-live" ]]; then
  run mkdir -p "$HOME/Pictures/Wallpapers/Live"
  ((DRY)) || cp -r --update=none "$SRC/wallpapers-live/." "$HOME/Pictures/Wallpapers/Live/"
fi

# ── system color style ──────────────────────────────────
if ((!DRY)); then
  mkdir -p "$STATE_DIR"
  # the wallpaper hook must not treat the installer's own wallpaper-set as "user changed the wallpaper"
  echo "$DEFAULT_WALL" > "$STATE_DIR/last-wallpaper"
  [[ "$(head -c7 "$STATE_DIR/style" 2>/dev/null)" == nuclear ]] && echo wallpaper > "$STATE_DIR/style"   # Nuclear Red is gone (v2.5)
  rm -f "$HOME/.local/bin/furry-rice-skin" "$CFG/noctalia/palettes/NuclearRed.json"
  # v2.7: Hub, Wi-Fi and the weather city moved from Python (GTK) into the QML shell
  pkill -f "bin/furry-rice-h[u]b" >/dev/null 2>&1 || true
  rm -f "$HOME/.local/bin/furry-rice-hub" "$HOME/.local/bin/furry-rice-wifi" "$HOME/.local/bin/furry-rice-weather"
  # v2.8: the dictation bubble moved into the QML shell too
  rm -f "$HOME/.local/bin/furry-rice-voice-ui"
  if ((UPDATE)) && [[ -s "$STATE_DIR/style" ]]; then
    "$BIN/furry-rice-color" apply >/dev/null 2>&1 || true
  elif [[ -n "$OWNER_STYLE" ]]; then
    echo "$OWNER_STYLE" > "$STATE_DIR/style"
    "$BIN/furry-rice-color" apply >/dev/null 2>&1 || true
  else "$BIN/furry-rice-color" wallpaper >/dev/null 2>&1 || true; fi
fi

# ── fastfetch picture right away (otherwise fastfetch shows the plain distro logo) ──
if ((!DRY)); then
  mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}"
  if bash "$BIN/noctalia-fastfetch-sync" >/dev/null 2>&1; then ok "Картинка для fastfetch готова"; fi
fi

# ── auto-update ────────────────────────────────────────────
REAL_HOME="$(getent passwd "$(id -un)" | cut -d: -f6)"
if ((AUTOUPDATE)) && ((!DRY)) && [[ "$HOME" == "$REAL_HOME" ]] && command -v systemctl >/dev/null; then
  UNIT_DIR="$CFG/systemd/user"; mkdir -p "$UNIT_DIR"
  cp "$SRC"/systemd/furry-rice-update.{service,timer} "$UNIT_DIR/"
  # keep a git copy of the rice for updates
  DATA="${XDG_DATA_HOME:-$HOME/.local/share}/furry-rice"
  if [[ "$SRC" != "$DATA" && ! -d "$DATA/.git" ]]; then
    # installed from `git clone … && ./install.sh`: reuse that clone (no second download), point it at GitHub
    if [[ -d "$SRC/.git" ]] && git clone -q "$SRC" "$DATA" 2>/dev/null; then
      git -C "$DATA" remote set-url origin https://github.com/Hwe123/furry-rice.git
    else
      git clone -q --depth 1 https://github.com/Hwe123/furry-rice.git "$DATA" 2>/dev/null || true
    fi
  fi
  systemctl --user daemon-reload 2>/dev/null || true
  if systemctl --user enable --now furry-rice-update.timer >/dev/null 2>&1; then
    ok "Обновления: лёгкая проверка раз в час + при входе (канал: $("$BIN/furry-rice-update" --version 2>/dev/null | sed 's/.*· //'))"
  fi
  # first install: remember what is installed now as a release (rollback base); updates do this themselves
  if ((!UPDATE)) && [[ -d "$DATA/.git" ]]; then "$BIN/furry-rice-update" --status >/dev/null 2>&1 || true; fi
fi

# ── 🐾 QML shell (Quickshell) ───────────────────────────────
if ((QML)) && ((!DRY)) && command -v qs >/dev/null; then
  mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/furry-rice"
  printf '// 🐾 written by install.sh (--no-qml removes it): the QML shell, ~/.config/quickshell/furry\nspawn-at-startup "qs" "-c" "furry"\n' \
    > "$CFG/niri/cfg/shell.kdl"
  # Noctalia keeps the wallpaper, colors and lock screen for now; the rest is drawn by the QML shell
  printf '# 🐾 written by install.sh: the QML shell draws the bar, notifications, OSD, clipboard and desktop widgets\n[bar.default]\nenabled = false\n\n[shell]\nclipboard_enabled = false\n\n[notification]\nenable_daemon = false\n\n[osd]\nenabled = false\n\n[desktop_widgets]\nenabled = false\n' > "$CFG/noctalia/zz-qml-shell.toml"
  if [[ -n "${NIRI_SOCKET:-}" ]] && ! pgrep -f 'qs -c furry' >/dev/null; then (setsid qs -c furry >/dev/null 2>&1 &); fi
  ok "Панель на QML (Quickshell)"
elif ((!DRY)); then
  ((QML)) && warn "Quickshell не установлен — остаётся панель Noctalia (sudo pacman -S quickshell, потом furry-rice-update --force)"
  rm -f "$CFG/niri/cfg/shell.kdl" "$CFG/noctalia/zz-qml-shell.toml"
  pkill -f 'qs -c furry' 2>/dev/null || true
fi

# grp_led:scroll (layout shown on the Scroll Lock LED) makes the OSD say "Scroll Lock on" at every language switch
((DRY)) || sed -i -E 's/,?grp_led:[a-z]+//; s/options ",/options "/' "$CFG/niri/cfg/keyboard.kdl" 2>/dev/null || true

# ── laptop ─────────────────────────────────────────────────
LAPTOP_TOML="$CFG/noctalia/laptop.toml"
if ((LAPTOP)) && ((!DRY)); then
  # extra Noctalia settings in their own file (Noctalia reads every *.toml in its folder): your config stays as is
  cat > "$LAPTOP_TOML" <<'TOML'
# 🐾 Furry Rice — laptop mode (install.sh --no-laptop removes this file)
[battery]
warning_threshold = 15

# idle: lock after 5 min, screen off after 6, sleep after 15 (Noctalia locks before every sleep, lid too)
[idle.behavior.lock]
enabled = true
timeout = 300.0

[idle.behavior.screen-off]
enabled = true
timeout = 360.0

[idle.behavior.lock-and-suspend]
enabled = true
timeout = 900.0
TOML
  if systemctl list-unit-files power-profiles-daemon.service >/dev/null 2>&1 \
     && ! systemctl is-enabled -q power-profiles-daemon.service 2>/dev/null; then
    sudo systemctl enable --now power-profiles-daemon.service >/dev/null 2>&1 \
      || warn "Профили питания не включились. Вручную: sudo systemctl enable --now power-profiles-daemon"
  fi
  ok "Ноутбук: батарея и профиль питания на панели, тачпад, яркость, сон по таймеру"
elif ((!DRY)) && [[ -f "$LAPTOP_TOML" ]]; then
  rm -f "$LAPTOP_TOML"
fi

# ── validate / reload ──────────────────────────────────────
if ((!DRY)) && command -v niri >/dev/null; then
  if niri validate -c "$CFG/niri/config.kdl" >/dev/null 2>&1; then
    ok "niri validate: конфиг без ошибок"
  else
    warn "niri validate нашёл ошибку:"; niri validate -c "$CFG/niri/config.kdl" || true
  fi
  if [[ -n "${NIRI_SOCKET:-}" ]] && pgrep -x noctalia >/dev/null; then
    # the config folder was replaced, so make Noctalia re-read everything now
    noctalia msg config-reload >/dev/null 2>&1 || true
    sleep 1
    noctalia msg wallpaper-set "$DEFAULT_WALL" >/dev/null 2>&1 || true
    [[ -f "$STATE_DIR/style" ]] && "$BIN/furry-rice-color" apply >/dev/null 2>&1 || true
    noctalia msg templates-apply >/dev/null 2>&1 || true
    pkill -USR1 -x kitty 2>/dev/null || true
    # same live wallpaper as the owner (or none)
    LIVE="$HOME/Pictures/Wallpapers/Live"
    if [[ "${OWNER_LIVE_FILE:-}" == anim/* && ! -f "$LIVE/$OWNER_LIVE_FILE" ]]; then  # make the owner's one first (~3 s)
      "$BIN/furry-rice-animate" --quiet --only "$(basename "$OWNER_LIVE_FILE" .mp4)" >/dev/null 2>&1 || true
    fi
    if [[ "${OWNER_LIVE_FILE:-}" == shuffle ]]; then
      "$BIN/furry-rice-live" shuffle >/dev/null 2>&1 || true
    elif [[ -n "${OWNER_LIVE_FILE:-}" && -f "$LIVE/$OWNER_LIVE_FILE" ]]; then
      "$BIN/furry-rice-live" "$LIVE/$OWNER_LIVE_FILE" >/dev/null 2>&1 || true
    fi
    ok "Изменения применены сразу — перезаходить не нужно"
  fi
fi

# owner's live wallpaper also when installing outside a running session: started at the next login
if ((!DRY)) && [[ -n "${OWNER_LIVE_FILE:-}" && ! -f "$STATE_DIR/live" ]]; then
  mkdir -p "$STATE_DIR"
  if [[ "$OWNER_LIVE_FILE" == shuffle ]]; then echo shuffle; else echo "$HOME/Pictures/Wallpapers/Live/$OWNER_LIVE_FILE"; fi > "$STATE_DIR/live"
fi

# every wallpaper -> live version, in the background at low priority (≈2 min, only once)
if ((!DRY)) && ((LIVE)); then setsid -f "$BIN/furry-rice-animate" >/dev/null 2>&1 < /dev/null || true; fi
# 🐾 updating inside a running session: the shell reloads, but the login intro must not play now
((DRY)) || { [[ -S "${NIRI_SOCKET:-}" ]] && : > "${XDG_RUNTIME_DIR:-/tmp}/furry-rice-intro.shown"; } || true
# 🎮 v2.8: the QML shell watches for games itself; stop the old Python watcher
((DRY)) || pkill -f "furry-rice-game [w]atch" >/dev/null 2>&1 || true
# 🎞 v2.9: the QML shell guards the live wallpaper itself; stop the old Python guard and shuffle loop
((DRY)) || pkill -f "furry-rice-live (guard|shuffle-loop)" >/dev/null 2>&1 || true

# ── login into niri when there is no login screen (installed from a TTY / minimal CachyOS) ──
DM_ON=0
systemctl is-enabled -q display-manager.service 2>/dev/null && DM_ON=1
AUTOLOGIN_SET=0
if ((!DRY)) && ((!UPDATE)) && ((!DM_ON)); then
  if [[ "$AUTOLOGIN" != 0 ]]; then
    mkdir -p "$CFG/fish/conf.d"
    cat > "$CFG/fish/conf.d/furry-rice-autostart.fish" <<'FISH'
# Furry Rice: login on tty1 starts niri (delete this file to turn it off)
if status is-login; and test (tty) = /dev/tty1; and not set -q WAYLAND_DISPLAY; and not set -q DISPLAY
    exec niri-session
end
FISH
    SNIP='# furry-rice-autostart: login on tty1 starts niri
if [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${DISPLAY:-}" ]; then exec niri-session; fi'
    for prof in "$HOME/.bash_profile" "$HOME/.zprofile"; do
      case "$prof" in
        *bash_profile) [[ -f "$prof" || "$(getent passwd "$(id -un)" | cut -d: -f7)" == */bash ]] || continue ;;
        *zprofile) [[ -f "$prof" || "$(getent passwd "$(id -un)" | cut -d: -f7)" == */zsh ]] || continue ;;
      esac
      grep -q furry-rice-autostart "$prof" 2>/dev/null || printf '\n%s\n' "$SNIP" >> "$prof"
    done
    AUTOLOGIN_SET=1
    ok "Вход на tty1 сразу запускает niri (выключить: удали ~/.config/fish/conf.d/furry-rice-autostart.fish)"
  fi
fi
# Russian letters in every TTY from now on (the default console font has no Cyrillic)
if ((!DRY)) && ((TTY_MODE)) && ! grep -q '^FONT=' /etc/vconsole.conf 2>/dev/null; then
  echo FONT=cyr-sun16 | sudo tee -a /etc/vconsole.conf >/dev/null && ok "Шрифт консоли с русскими буквами: cyr-sun16" || true
fi

# 🩺 quick health check of the fresh install (report: ~/.cache/system-check/)
if ((!DRY)) && ((!UPDATE)) && [[ -x "$BIN/system-check" ]]; then
  log "Проверка системы после установки…"
  "$BIN/system-check" --quick | tail -n 4 || true
fi
if [[ -n "${EAC_DONE:-}" ]]; then
  printf '\n%s🛡 Ядро EAC:%s после перезагрузки включи в BIOS Secure Boot (systemctl reboot --firmware-setup →\n   Secure Boot → Enabled → F10). Проверка: sudo eac-status\n' "$W" "$N"
fi

DONE_LINE="      🐾 ━━━━━━━━━━━━━━━━━━━━  ГОТОВО, ЛАПКИ!  ━━━━━━━━━━━━━━━━━━━━ 🐾"
((TTY_MODE)) && DONE_LINE="      + -------------------  ГОТОВО  ------------------- +"
# the TTY font has no emoji: drop them from the final text there
tty_clean() { if ((TTY_MODE)); then sed -e 's/🩺 //g; s/🎮 //g; s/🎨 //g; s/🌐 //g; s/⬆ //g; s/↔/<->/g'; else cat; fi; }
cat <<EOF | tty_clean

${R}${DONE_LINE}${N}

$(if ((DM_ON)); then echo "${W}Дальше:${N} выйди из сессии → на экране входа выбери ${G}Niri${N} → войди."
elif ((AUTOLOGIN_SET)); then echo "${W}Дальше:${N} войди на ${G}tty1${N} (Ctrl+Alt+F1) — niri запустится сам. Или прямо сейчас: ${G}niri-session${N}"
else echo "${W}Дальше:${N} запусти ${G}niri-session${N} из консоли."; fi)
Монитор (частота/разрешение): ${g}~/.config/niri/cfg/display.kdl${N}  (смотри ${g}niri msg outputs${N})

${W}Главные клавиши${N} (Mod = Win):
  ${G}Mod+Space${N}  лаунчер          ${G}Mod+T${N}  терминал        ${G}Mod+B${N} браузер
  ${G}Mod+E${N}      файлы            ${G}Mod+Q${N}  закрыть окно    ${G}Mod+Tab${N} обзор
  ${G}Mod+Ctrl+W${N} выбор обоев (цвета системы подстроятся)  ${G}Mod+V${N} буфер обмена
  ${G}Mod+S${N}      настройки        ${G}Mod+Shift+S${N} скриншот  ${G}Mod+Alt+L${N} блокировка
  ${G}Mod+/${N}      все клавиши
  ${G}Mod+Ctrl+Shift+D${N} 🩺 проверка всей системы   ${G}Mod+Ctrl+G${N} 🎮 песочница Roblox (Sober + макрос)
  Картинки: ПКМ по файлу в Nautilus → Сценарии → «Скопировать изображение», ${G}Mod+V${N} — история (и картинки)
  ${G}Mod+Ctrl+P${N} / кнопка 🎨 на панели — цвет системы (любой, пипетка с обоев)
  ${G}🌐 на панели${N} — языки: переключить, добавить любой, убрать (Alt+Shift — переключение)
  Обновления: ${G}⬆ на панели${N} / Hub → «Обновления», «Обновить всё», «Откатить»; в терминале ${G}furry-rice-update --help${N}
  Загрузчик видео: в лаунчере ищи «${G}FFmpeg Загрузчик${N}»
EOF

# started from a TTY: go straight into the new desktop
if ((!DRY)) && ((TTY_MODE)) && [[ -z "${WAYLAND_DISPLAY:-}" ]] && command -v niri-session >/dev/null && [[ -r /dev/tty ]]; then
  echo; UI=1; ui_one "Запустить niri прямо сейчас?" 0 "Да|сразу в новый рабочий стол" "Нет|остаться в консоли"
  ((UI_PICK == 0)) && exec niri-session </dev/tty >/dev/tty 2>&1
fi
