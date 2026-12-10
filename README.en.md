<div align="center">

<img src="docs/img/banner.svg" alt="A night broadcast screen: LIVE blinks, a timecode runs, FURRY NIRI RICE jumps in a red and cyan glitch, paw prints fall" width="100%">

[Русский](README.md) · **English**

<a href="https://github.com/Hwe123/furry-niri-rice/releases"><img alt="release" src="https://img.shields.io/github/v/release/Hwe123/furry-niri-rice?style=flat-square&label=on%20air&labelColor=1a0f1f&color=ff3d7f"></a>
<img alt="niri 26.04" src="https://img.shields.io/badge/niri-26.04-b46bff?style=flat-square&labelColor=1a0f1f">
<img alt="QML" src="https://img.shields.io/badge/shell-QML%20%C2%B7%20Quickshell-7ad7ff?style=flat-square&labelColor=1a0f1f">
<img alt="CachyOS / Arch" src="https://img.shields.io/badge/CachyOS%20%C2%B7%20Arch-%F0%9F%90%BE-3dffb0?style=flat-square&labelColor=1a0f1f">
<img alt="EAC kernel" src="https://img.shields.io/badge/kernel-EAC-ff5555?style=flat-square&labelColor=1a0f1f">
<img alt="no KDE" src="https://img.shields.io/badge/KDE-not%20needed-ffd23d?style=flat-square&labelColor=1a0f1f">

</div>

```
BROADCAST ........ #FUR-3112
FREQUENCY ........ channel 05, night broadcast, 23:00–00:00
HOST ............. a fox. ginger, ears up, tail always in shot
EQUIPMENT ........ CachyOS, niri 26.04, a QML bar, -eac kernel
                   own shell: Hub, menus, notifications — all QML
                   a mug of cocoa, gone cold
                   a laptop with a 🐾 sticker (battery holds, tail keeps it warm)
CONDITION ........ signal clean. colours follow every wallpaper
```

> **OPERATOR.** Every night of the last week of December someone goes on air and shows their desktop:
> **CachyOS / Arch**, windows on a [niri](https://github.com/YaLTeR/niri) strip, a bar of their own in **QML**.
> The host is a ginger fox. We recorded all of it.

## Install

> **◉ NOW** hi. i'm the guide. three lines into a terminal, then it asks the rest with arrows and space:
> which skin, what to install, whether you want the gaming kernel. nothing changes until you say "Yes".

```bash
git clone https://github.com/Hwe123/furry-niri-rice.git
cd furry-niri-rice
./install.sh
```

Or in one line: `curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh | bash`

Needs CachyOS or Arch, internet and a normal user with `sudo`. Works from fish, bash and a **TTY**.
Flags: `--qml` / `--no-qml` · `--eac` / `--no-eac` · `--laptop` / `--no-laptop` · `--no-roblox` `--sober` ·
`--no-live` `--no-autoupdate` `--no-packages` · `--yes` (no menu) · `--dry-run`.

## What you get

<img src="docs/img/hub.jpg" alt="Furry Hub: wallpaper, CPU load, modes and tiles of every setting" width="100%">

- **Own QML shell** (Quickshell) — bar, 🐾 Hub, launcher, power menu, control center, wallpaper picker, notifications and OSD. Panel, window borders, terminal, Alt+Tab and fastfetch follow the wallpaper colours.
- **Own QML bar** ([Quickshell](https://quickshell.org)) — glass in the wallpaper colours, workspaces, tray, volume on the wheel, battery on laptops. Menus, Hub and the lock screen move to QML next.
- **Live wallpapers** — every picture gets its own motion (rain, snow, fireflies, fireworks, petals, ash, sparks…). Frozen when covered, unloaded in games.
- **🐾 Hub** (`Mod + X`) — wallpapers, widgets, game mode, colour, panel, weather, languages, keys and updates in one window.
- **niri** — scrollable tiling, `Mod + Tab` overview, AngelOS-style keys. Full list: [docs/keys.md](docs/keys.md) or `Mod + /` in the system.
- **Gaming** — CachyOS EAC kernel from the installer (Secure Boot keys, own boot entry), automatic game mode, a Roblox sandbox (Sober + macro in a nested labwc).
- **Laptops** — battery, power profile and brightness on the panel, touchpad (tap, two-finger right click, off while typing), keyboard backlight keys, lock after 5 min / screen off after 6 / sleep after 15, `prime-run` on hybrid NVIDIA.
- **No KDE** — GTK + Papirus icons, Qt apps through qt6ct.
- **Voice input** (Whisper, local), clipboard history with images, video downloader, a **system check** (`Mod + Ctrl + Shift + D`).
- **Safe updates** — checked before applying, automatic rollback if niri crashes, three versions kept. Your `display.kdl`, `user.kdl`, `keyboard.kdl` are never touched. See [docs/updates.md](docs/updates.md) (Russian) and the [CHANGELOG](CHANGELOG.md).

<img src="docs/img/live.gif" alt="Live wallpaper: foxes by a campfire, sparks rising" width="49%"> <img src="docs/img/wallpapers.jpg" alt="The rice's wallpapers" width="49%">

Wallpaper credits: [wallpapers/CREDITS.md](wallpapers/CREDITS.md). Anime wallpapers are for personal, non-commercial use.

<div align="center">

```
00:00:00  ░░░░░░░░░░░░░░░░  NO SIGNAL
```

**🐾 END OF BROADCAST 🐾**

</div>
