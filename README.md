<div align="center">

<img src="docs/img/banner.svg" alt="Furry Niri Rice" width="100%">

**Русский** · [English](README.en.md)

<a href="https://github.com/Hwe123/furry-niri-rice/releases"><img alt="release" src="https://img.shields.io/github/v/release/Hwe123/furry-niri-rice?style=flat-square&labelColor=1a0f1f&color=ff3d7f"></a>
<img alt="niri 26.04" src="https://img.shields.io/badge/niri-26.04-b46bff?style=flat-square&labelColor=1a0f1f">
<img alt="Quickshell" src="https://img.shields.io/badge/Quickshell-QML-7ad7ff?style=flat-square&labelColor=1a0f1f">
<img alt="CachyOS / Arch" src="https://img.shields.io/badge/CachyOS%20%2F%20Arch-3dffb0?style=flat-square&labelColor=1a0f1f">

</div>

Мой рабочий стол на [niri](https://github.com/YaLTeR/niri) для CachyOS и Arch. Панель и меню написаны на QML (Quickshell), цвета подстраиваются под обои, KDE не нужен.

<img src="docs/img/hub.jpg" alt="Hub: обои, режимы и настройки" width="100%">

## Установка

```bash
git clone https://github.com/Hwe123/furry-niri-rice.git
cd furry-niri-rice
./install.sh
```

Или одной командой:

```bash
curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-niri-rice/main/bootstrap.sh | bash
```

Нужен CachyOS или Arch и пользователь с `sudo`. Установщик спросит, что ставить, и ничего не поменяет без подтверждения. Старые конфиги сохраняются в бэкап. Можно запускать из TTY: если нет экрана входа, niri будет стартовать на tty1.

<details><summary>Флаги</summary>

| Флаг | Что делает |
|---|---|
| `--qml` / `--no-qml` | своя панель на QML или панель Noctalia |
| `--eac` / `--no-eac` | ставить ли ядро CachyOS EAC |
| `--laptop` / `--no-laptop` | включить или выключить настройки для ноутбука |
| `--no-roblox`, `--sober` | без песочницы Roblox / сразу поставить Sober |
| `--no-live`, `--no-autoupdate`, `--no-packages` | без живых обоев / без автообновлений / только конфиги |
| `--yes` | без вопросов, всё по умолчанию |
| `--dry-run` | показать, что будет сделано |

С curl: `... | bash -s -- --eac --no-roblox`.
</details>

## Что есть

- **Оболочка на Quickshell**: панель, Hub, лаунчер, меню питания, центр управления, Wi-Fi, буфер обмена, уведомления, OSD громкости, виджеты на столе (двигать: Mod+Ctrl+E) и экран блокировки (включить: `furry-niri-lock qml on`).
- **Живые обои**: анимация поверх картинки (дождь, снег, искры и т.д.). Ставятся на паузу, когда стол закрыт окнами, и выгружаются в играх.
- **Цвета из обоев**: панель, рамки окон, терминал и Alt+Tab берут цвет с обоев. Свой цвет: `furry-niri-color '#ff3d7f'` или `furry-niri-color pick`.
- **Игры**: ядро CachyOS EAC с ключами Secure Boot, игровой режим (включается сам при запуске игры), песочница для Roblox (Sober).
- **Ноутбуки**: батарея, яркость и профиль питания на панели, жесты тачпада, автоблокировка и сон, `prime-run` для гибридной графики NVIDIA.
- **Мелочи**: голосовой ввод через локальный Whisper, история буфера с картинками, загрузчик видео, проверка системы (`Mod + Ctrl + Shift + D`).
- **Обновления**: перед применением конфиг проверяется, при падении niri откатывается назад. `display.kdl`, `user.kdl` и `keyboard.kdl` не перезаписываются. Подробнее в [docs/updates.md](docs/updates.md).

<img src="docs/img/live.gif" alt="Живые обои" width="100%">

## Основные клавиши

| Клавиши | Действие |
|---|---|
| `Mod + X` | Hub |
| `Mod + Space` | запуск программ |
| `Mod + T` | терминал |
| `Mod + S` | центр управления |
| `Mod + Tab` / `Alt + Tab` | обзор / переключение окон |
| `Mod + Ctrl + W` | выбор обоев |
| `Mod + Ctrl + P` | цвет системы |
| `Mod + G` | игровой режим |
| `Mod + V` | буфер обмена |
| `Mod + /` | все клавиши |

Полный список в [docs/keys.md](docs/keys.md). Раскладка основана на [AngelOS](https://github.com/MixaDoDs/AngelOS-Dotfiles).

## Структура

```
install.sh, bootstrap.sh   установка
config/                    niri, quickshell, noctalia, kitty, fish, fastfetch и др.
bin/                       скрипты: Hub, обои, обновления, голос, проверка системы
wallpapers/                обои
docs/                      клавиши, обновления, картинки
```

Обои: [wallpapers/CREDITS.md](wallpapers/CREDITS.md). Аниме-обои только для личного некоммерческого использования. Изменения: [CHANGELOG.md](CHANGELOG.md).
