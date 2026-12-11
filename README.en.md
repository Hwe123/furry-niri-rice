<div align="center">

<img src="docs/img/banner.svg" alt="Furry Rice" width="100%">

[Русский](README.md) · **English**

<a href="https://github.com/Hwe123/furry-rice/releases"><img alt="release" src="https://img.shields.io/github/v/release/Hwe123/furry-rice?style=flat-square&labelColor=1a0f1f&color=ff3d7f"></a>
<img alt="niri 26.04" src="https://img.shields.io/badge/niri-26.04-b46bff?style=flat-square&labelColor=1a0f1f">
<img alt="Quickshell" src="https://img.shields.io/badge/shell-QML%20·%20Quickshell-7ad7ff?style=flat-square&labelColor=1a0f1f">
<img alt="Rust CLI" src="https://img.shields.io/badge/backend-Rust%20·%200%25%20Python-ff7a45?style=flat-square&labelColor=1a0f1f">
<img alt="CachyOS / Arch" src="https://img.shields.io/badge/CachyOS%20%2F%20Arch-3dffb0?style=flat-square&labelColor=1a0f1f">
<img alt="4K" src="https://img.shields.io/badge/wallpapers-4K-ffb03d?style=flat-square&labelColor=1a0f1f">

### 🐾 A cozy niri desktop. Its own shell, written in QML. Everything in the wallpaper's colours.

</div>

<img src="docs/img/desktop.jpg" alt="Desktop: bar, clock, weather, calendar, CPU and GPU graphs, player, volume" width="100%">

<div align="center">

**glass · live wallpapers · 26 wallpapers in 4K · widgets · own lock screen · game mode · no KDE**

</div>

## ⚡ Install

```bash
curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-rice/main/bootstrap.sh | bash
```

<details><summary>Or with git, and all flags</summary>

```bash
git clone https://github.com/Hwe123/furry-rice.git
cd furry-rice
./install.sh
```

| Flag | What it does |
|---|---|
| `--eac` / `--no-eac` | install the CachyOS EAC kernel (anti-cheat, Secure Boot) or not |
| `--laptop` / `--no-laptop` | laptop settings on or off |
| `--no-roblox`, `--sober` | no Roblox sandbox / install Sober right away |
| `--no-live`, `--no-autoupdate`, `--no-packages` | no live wallpapers / no auto-updates / configs only |
| `--yes` | no questions, all defaults |
| `--dry-run` | show what would be done |

With curl: `... | bash -s -- --eac --no-roblox`.
</details>

Needs CachyOS or Arch and a user with `sudo`. The installer asks what to install and changes nothing without confirmation; old configs go to a backup. You can install from a TTY: without a login screen, niri starts on tty1.

## 🐾 The QML shell

Bar, menus, windows and widgets are written from scratch in [Quickshell](https://quickshell.org) (QML). Colours come from the wallpaper and change with it.

<table>
<tr>
<td width="50%"><img src="docs/img/hub.jpg" alt="Hub"><br><b>Hub</b> <code>Mod+X</code> — live search across all features, wallpapers, modes, tile menu</td>
<td width="50%"><img src="docs/img/control.jpg" alt="Control center"><br><b>Control center</b> — compact furry style with fox ears, night light (2500K–5500K), DND, media</td>
</tr>
<tr>
<td><img src="docs/img/keybinds.jpg" alt="Keybinds"><br><b>Keybinds Explorer</b> — all hotkeys across 8 categories with styled keycaps &amp; live search</td>
<td><img src="docs/img/wallfx.jpg" alt="Wallpaper &amp; Effects Studio"><br><b>Wallpaper Studio</b> <code>Mod+Ctrl+A</code> — 39 live effects, 30 filters with instant preview, 12 presets (QML + Rust)</td>
</tr>
<tr>
<td><img src="docs/img/sysmon.jpg" alt="System Monitor"><br><b>System Monitor</b> — compact bar pill &amp; live CPU, NVIDIA GPU/VRAM, RAM and network graphs</td>
<td><img src="docs/img/downloader.jpg" alt="Video Downloader"><br><b>Video Downloader</b> <code>Mod+Alt+D</code> — YouTube, Twitch, HLS streams &amp; pasted ffmpeg commands in QML</td>
</tr>
<tr>
<td><img src="docs/img/syscheck.jpg" alt="System Check"><br><b>System Check</b> <code>Mod+Ctrl+Shift+D</code> — native Rust diagnostics with category filters</td>
<td><img src="docs/img/defaults.jpg" alt="Default Applications"><br><b>Default Apps</b> — switch browser, terminal, file manager, media &amp; editor in one click</td>
</tr>
<tr>
<td><img src="docs/img/launcher.jpg" alt="Launcher"><br><b>Launcher</b> <code>Mod+Space</code> — type right away, Enter starts</td>
<td><img src="docs/img/walls.jpg" alt="Wallpaper picker"><br><b>Wallpapers</b> <code>Mod+Ctrl+W</code> — search, previews, shuffle</td>
</tr>
<tr>
<td><img src="docs/img/weather.jpg" alt="Weather"><br><b>Weather</b> <code>Mod+Ctrl+O</code> — city with suggestions, °C / °F, forecast</td>
<td><img src="docs/img/lock.jpg" alt="Lock screen"><br><b>Lock screen</b> — blurred wallpaper, clock, password, layout</td>
</tr>
</table>

Also QML: power menu, Wi-Fi with password, clipboard with images (`Mod+V`), notifications and volume / brightness / layout popups, tray icon menus (right click: open, quit…), the update center with progress and "What's new", system colour (any colour, eyedropper, `Mod+Ctrl+P`), languages (`Mod+Ctrl+I`), minimized windows (`Mod+Z`, `Mod+Shift+N`), modes and game mode, wallpaper of the day, the paw intro at login and the dictation bubble.

## 🧩 Desktop widgets

Analog and digital clock, weather with forecast, calendar, player with a blurred cover, equalizer, volume, live CPU, GPU (NVIDIA), RAM and network graphs. Pick a set with `Mod+Ctrl+D`; `Mod+Ctrl+E` lets you drag cards and resize them by the corner. In games and in the Film and Focus modes widgets hide themselves.

## 🎞 Live wallpapers &amp; demo video

<img src="docs/img/live.webp" alt="Furry Rice live showcase: animated wallpaper, Hub, keybinds, WallFX studio, furry control center and system monitor" width="100%">

<p align="center"><a href="docs/img/furry-rice-demo.mp4">▶ Download / open full 1080p 30fps demo video (MP4)</a></p>

Every picture has its own motion: rain, snow, fireflies, sparks, petals, ash. Cover the desktop with windows and the animation pauses at 0 % CPU; start a game and the video is unloaded. Wallpapers change by themselves every 10 minutes.

<img src="docs/img/wallpapers.jpg" alt="Furry wallpapers in 4K" width="100%">

All 26 wallpapers are 4K (3840×2160). Your own pictures and videos: 🐾 Hub → ➕.

## 🎮 Gaming

- CachyOS EAC kernel with Secure Boot keys — anti-cheat games work.
- Game mode (`Mod+G`) turns on by itself when a game starts: no animations, blur, widgets or live wallpapers.
- Roblox sandbox (Sober).

## 💻 Laptops

Battery, brightness and power profile on the bar, touchpad gestures, auto lock and sleep, `prime-run` for hybrid NVIDIA graphics.

## ⌨ Keys

| Keys | Action | Keys | Action |
|---|---|---|---|
| `Mod + X` | 🐾 Hub | `Mod + V` | clipboard |
| `Mod + Space` | launcher | `Mod + Ctrl + W` | wallpapers |
| `Mod + T` | terminal | `Mod + Ctrl + P` | system colour |
| `Mod + S` | control center | `Mod + Ctrl + E` | move widgets |
| `Mod + Tab` / `Alt + Tab` | overview / windows | `Mod + G` | game mode |
| `Mod + Shift + Q` | power | `Mod + /` | all keys |

Full list: [docs/keys.md](docs/keys.md). Layout based on [AngelOS](https://github.com/MixaDoDs/AngelOS-Dotfiles).

## 🔒 New lock screen

For now `Mod+Alt+L` locks with Noctalia's lock screen. Try the new one, unlock with your password:

```bash
furry-rice-lock test
```

Like it? Put it on `Mod+Alt+L` and the power menu:

```bash
furry-rice-lock qml on
```

Wrong passwords never lock the account. If the shell ever crashes on a locked screen: `Ctrl+Alt+F3`, log in, run `noctalia msg session lock`, switch back and unlock.

## 🔄 Updates

The new config is checked before it is applied, and if niri does not start, everything rolls back. Your `display.kdl`, `user.kdl` and `keyboard.kdl` are never overwritten. More: [docs/updates.md](docs/updates.md).

## 📁 Layout

```
install.sh, bootstrap.sh     install
config/quickshell/furry/     the QML shell: bar, windows, widgets, lock screen
config/niri/                 niri: keys, window rules, glass
config/                      noctalia (wallpaper and colours), kitty, fish, fastfetch and more
bin/                         update engine, live wallpapers, speech recognition, system check
wallpapers/                  4K wallpapers
docs/                        keys, updates, pictures
```

Noctalia still draws the wallpaper itself, makes the colours from it and opens its own settings. Everything else is the own shell.

Wallpapers: [wallpapers/CREDITS.md](wallpapers/CREDITS.md) (02, 03, 04, 06 and the anime ones were upscaled to 4K with Real-ESRGAN). Anime wallpapers are for personal, non-commercial use only. Changes: [CHANGELOG.md](CHANGELOG.md).
