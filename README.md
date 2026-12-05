# ✝ Furry Niri Rice

Niri 26.04 + Noctalia v5 для CachyOS: бинды из AngelOS-Dotfiles, цвета всей системы
подстраиваются под обои, 2 скина — 🐾 Furry и ✝ Hacker (матрица с крестами),
GUI-загрузчик видео (yt-dlp/ffmpeg без терминала).

## Установка одной командой

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh)
```

Сразу хакерский скин: добавь `--hacker` в конце (после скобки).

## Установка из архива

```bash
tar xzf furry-niri-rice.tar.gz
cd furry-niri-rice
./install.sh
```

Флаги: `--hacker`, `--furry`, `--no-packages`, `--dry-run`.
Старые конфиги сохраняются в `~/.config-backup-furry-niri-<дата>`.
После установки: выйти из сессии → выбрать **Niri** на экране входа.
Монитор настраивается в `~/.config/niri/cfg/display.kdl`.
