<div align="center">

<img src="docs/img/banner.svg" alt="Furry Niri Rice" width="100%">

[Русский](README.md) · **English**

<a href="https://github.com/Hwe123/furry-niri-rice/releases"><img alt="release" src="https://img.shields.io/github/v/release/Hwe123/furry-niri-rice?style=flat-square&labelColor=1a0f1f&color=ff3d7f"></a>
<img alt="niri 26.04" src="https://img.shields.io/badge/niri-26.04-b46bff?style=flat-square&labelColor=1a0f1f">
<img alt="Quickshell" src="https://img.shields.io/badge/Quickshell-QML-7ad7ff?style=flat-square&labelColor=1a0f1f">
<img alt="CachyOS / Arch" src="https://img.shields.io/badge/CachyOS%20%2F%20Arch-3dffb0?style=flat-square&labelColor=1a0f1f">

</div>

My [niri](https://github.com/YaLTeR/niri) setup for CachyOS and Arch. The bar and menus are written in QML (Quickshell), colours follow the wallpaper, no KDE required.

<img src="docs/img/hub.jpg" alt="Hub: wallpapers, modes and settings" width="100%">

## Install

```bash
git clone https://github.com/Hwe123/furry-niri-rice.git
cd furry-niri-rice
./install.sh
```

Or in one line:

```bash
curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh | bash
```

Requires CachyOS or Arch and a user with `sudo`. The installer asks what to set up and changes nothing until you confirm. Existing configs are backed up. Works from a TTY too.

Flags: `--qml`/`--no-qml`, `--eac`/`--no-eac`, `--laptop`/`--no-laptop`, `--no-roblox`, `--sober`, `--no-live`, `--no-autoupdate`, `--no-packages`, `--yes`, `--dry-run`.

## Features

- **Quickshell shell**: bar, Hub, launcher, power menu, control center, Wi-Fi, clipboard, notifications, volume OSD, desktop widgets (move with Mod+Ctrl+E) and a lock screen (turn on: `furry-niri-lock qml on`).
- **Live wallpapers**: animated effects over the image, paused when covered and unloaded in games.
- **Wallpaper colours**: bar, window borders, terminal and Alt+Tab use the wallpaper palette.
- **Gaming**: CachyOS EAC kernel with Secure Boot keys, automatic game mode, Roblox sandbox (Sober).
- **Laptops**: battery, brightness and power profile on the bar, touchpad gestures, auto lock and sleep, `prime-run` for hybrid NVIDIA.
- **Extras**: local Whisper voice input, clipboard history with images, video downloader, system check.
- **Updates**: validated before applying, rolled back if niri crashes. `display.kdl`, `user.kdl` and `keyboard.kdl` are left alone. See [docs/updates.md](docs/updates.md) (Russian).

<img src="docs/img/live.gif" alt="Live wallpaper" width="100%">

## Keys

`Mod + X` Hub · `Mod + Space` launcher · `Mod + T` terminal · `Mod + Tab` overview · `Mod + G` game mode · `Mod + /` all keys.
Full list: [docs/keys.md](docs/keys.md).

Wallpaper credits: [wallpapers/CREDITS.md](wallpapers/CREDITS.md). Changes: [CHANGELOG.md](CHANGELOG.md).
