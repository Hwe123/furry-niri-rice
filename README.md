<div align="center">

<img src="docs/img/banner.svg" alt="Furry Rice" width="100%">

**Русский** · [English](README.en.md)

<a href="https://github.com/Hwe123/furry-rice/releases"><img alt="release" src="https://img.shields.io/github/v/release/Hwe123/furry-rice?style=flat-square&labelColor=1a0f1f&color=ff3d7f"></a>
<img alt="niri 26.04" src="https://img.shields.io/badge/niri-26.04-b46bff?style=flat-square&labelColor=1a0f1f">
<img alt="Quickshell" src="https://img.shields.io/badge/оболочка-QML%20·%20Quickshell-7ad7ff?style=flat-square&labelColor=1a0f1f">
<img alt="Rust CLI" src="https://img.shields.io/badge/бэкенд-Rust%20·%200%25%20Python-ff7a45?style=flat-square&labelColor=1a0f1f">
<img alt="CachyOS / Arch" src="https://img.shields.io/badge/CachyOS%20%2F%20Arch-3dffb0?style=flat-square&labelColor=1a0f1f">
<img alt="4K" src="https://img.shields.io/badge/обои-4K-ffb03d?style=flat-square&labelColor=1a0f1f">

### 🐾 Уютный рабочий стол на niri. Вся оболочка своя, на QML. Всё в цвет обоев.

</div>

<img src="docs/img/desktop.jpg" alt="Рабочий стол: панель, часы, погода, календарь, графики CPU и GPU, плеер, громкость" width="100%">

<div align="center">

**стекло · живые обои · 26 обоев в 4K · виджеты · свой экран блокировки · игровой режим · без KDE**

</div>

## ⚡ Установка

```bash
curl -fsSL https://raw.githubusercontent.com/Hwe123/furry-rice/main/bootstrap.sh | bash
```

<details><summary>Или через git, и все флаги</summary>

```bash
git clone https://github.com/Hwe123/furry-rice.git
cd furry-rice
./install.sh
```

| Флаг | Что делает |
|---|---|
| `--eac` / `--no-eac` | ставить ли ядро CachyOS EAC (античит, Secure Boot) |
| `--laptop` / `--no-laptop` | включить или выключить настройки для ноутбука |
| `--no-roblox`, `--sober` | без песочницы Roblox / сразу поставить Sober |
| `--no-live`, `--no-autoupdate`, `--no-packages` | без живых обоев / без автообновлений / только конфиги |
| `--yes` | без вопросов, всё по умолчанию |
| `--dry-run` | показать, что будет сделано |

С curl: `... | bash -s -- --eac --no-roblox`.
</details>

Нужен CachyOS или Arch и пользователь с `sudo`. Установщик спрашивает, что ставить, и ничего не меняет без подтверждения, старые конфиги уходят в бэкап. Можно ставить прямо из TTY: если нет экрана входа, niri запустится на tty1.

## 🐾 Оболочка на QML

Панель, меню, окна и виджеты написаны с нуля на [Quickshell](https://quickshell.org) (QML). Цвета берутся из обоев и меняются вместе с ними.

<table>
<tr>
<td width="50%"><img src="docs/img/hub.jpg" alt="Hub"><br><b>Hub</b> <code>Mod+X</code> — живой поиск по функциям, обои, режимы, все настройки плитками</td>
<td width="50%"><img src="docs/img/control.jpg" alt="Центр управления"><br><b>Центр управления</b> — компактный фурри-стиль с ушками, ночной свет (2500K–5500K), тишина, музыка</td>
</tr>
<tr>
<td><img src="docs/img/keybinds.jpg" alt="Бинды и клавиши"><br><b>Бинды и клавиши</b> — все горячие клавиши по 8 категориям с кейкапами и живым поиском</td>
<td><img src="docs/img/wallfx.jpg" alt="Студия обоев и эффектов"><br><b>Студия обоев</b> <code>Mod+Ctrl+A</code> — 39 живых эффектов, 30 фильтров с превью, 12 пресетов (QML + Rust)</td>
</tr>
<tr>
<td><img src="docs/img/sysmon.jpg" alt="Монитор системы"><br><b>Монитор системы</b> — мини-пилюля в баре и живые графики CPU, NVIDIA GPU/VRAM, RAM и сети</td>
<td><img src="docs/img/downloader.jpg" alt="Загрузчик видео"><br><b>Загрузчик видео</b> <code>Mod+Alt+D</code> — YouTube, Twitch, HLS и команды ffmpeg на QML</td>
</tr>
<tr>
<td><img src="docs/img/syscheck.jpg" alt="Проверка системы"><br><b>Проверка системы</b> <code>Mod+Ctrl+Shift+D</code> — нативная диагностика на Rust с фильтрами</td>
<td><img src="docs/img/defaults.jpg" alt="Приложения по умолчанию"><br><b>По умолчанию</b> — браузер, терминал, файлы, фото, видео и редактор в один клик</td>
</tr>
<tr>
<td><img src="docs/img/launcher.jpg" alt="Запуск программ"><br><b>Программы</b> <code>Mod+Space</code> — печатай сразу, Enter запускает</td>
<td><img src="docs/img/walls.jpg" alt="Выбор обоев"><br><b>Обои</b> <code>Mod+Ctrl+W</code> — поиск, превью, случайные</td>
</tr>
<tr>
<td><img src="docs/img/weather.jpg" alt="Погода"><br><b>Погода</b> <code>Mod+Ctrl+O</code> — город с подсказками, °C / °F, прогноз</td>
<td><img src="docs/img/lock.jpg" alt="Экран блокировки"><br><b>Блокировка</b> — размытые обои, часы, пароль, раскладка</td>
</tr>
</table>

Ещё на QML: меню питания, Wi-Fi с паролем, буфер обмена с картинками (`Mod+V`), уведомления и всплывашки громкости, яркости и языка, меню значков в трее (правый клик: открыть, выйти…), центр обновлений с прогрессом и «Что нового», цвет системы (любой цвет, пипетка, `Mod+Ctrl+P`), языки (`Mod+Ctrl+I`), свёрнутые окна (`Mod+Z`, `Mod+Shift+N`), режимы и игровой режим, обои дня, заставка-лапка при входе и пузырь голосового ввода.

## 🧩 Виджеты на столе

Часы стрелочные и цифровые, погода с прогнозом, календарь, плеер с размытой обложкой, эквалайзер, громкость, живые графики CPU, GPU (NVIDIA), RAM и сети. Набор выбирается в `Mod+Ctrl+D`: там картинка каждой раскладки поверх твоих обоев и переключатели по одному, а `Mod+Ctrl+E` включает режим, где карточки можно тащить мышкой и тянуть за угол. В игре и в режимах «Кино» и «Фокус» виджеты прячутся сами.

## 🎞 Живые обои и демо-видео

<img src="docs/img/live.webp" alt="Демо Furry Rice: живые обои, Hub, бинды, студия обоев, центр управления и монитор системы" width="100%">

<p align="center"><a href="docs/img/furry-rice-demo.mp4">▶ Скачать / открыть полное демо-видео 1080p 30fps (MP4)</a></p>

На каждой картинке своё движение: дождь, снег, светлячки, искры, лепестки, пепел. Закрыл стол окнами — анимация на паузе и не ест процессор, запустил игру — видео выгружается. Обои меняются сами каждые 10 минут.

<img src="docs/img/wallpapers.jpg" alt="Фурри-обои в 4K" width="100%">

Все 26 обоев в 4K (3840×2160). Свои картинки и видео: 🐾 Hub → ➕.

## 🎮 Для игр

- Ядро CachyOS EAC с ключами Secure Boot — игры с античитом.
- Игровой режим (`Mod+G`) включается сам при запуске игры: без анимаций, размытия, виджетов и живых обоев.
- Песочница для Roblox (Sober).

## 💻 Ноутбуки

Батарея, яркость и профиль питания на панели, жесты тачпада, автоблокировка и сон, `prime-run` для гибридной графики NVIDIA.

## ⌨ Клавиши

| Клавиши | Действие | Клавиши | Действие |
|---|---|---|---|
| `Mod + X` | 🐾 Hub | `Mod + V` | буфер обмена |
| `Mod + Space` | программы | `Mod + Ctrl + W` | обои |
| `Mod + T` | терминал | `Mod + Ctrl + P` | цвет системы |
| `Mod + S` | центр управления | `Mod + Ctrl + E` | двигать виджеты |
| `Mod + Tab` / `Alt + Tab` | обзор / окна | `Mod + G` | игровой режим |
| `Mod + Shift + Q` | питание | `Mod + /` | все клавиши |

Полный список: [docs/keys.md](docs/keys.md). Раскладка основана на [AngelOS](https://github.com/MixaDoDs/AngelOS-Dotfiles).

## 🔒 Новый экран блокировки

Пока `Mod+Alt+L` блокирует экраном Noctalia. Попробуй новый, разблокируешь своим паролем:

```bash
furry-rice-lock test
```

Понравился — поставь его на `Mod+Alt+L` и в меню питания:

```bash
furry-rice-lock qml on
```

Неверный пароль никогда не запирает учётную запись. Если оболочка вдруг упадёт на заблокированном экране: `Ctrl+Alt+F3`, войди, выполни `noctalia msg session lock`, вернись и разблокируй.

## 🔄 Обновления

Перед применением новый конфиг проверяется, а если niri не стартует, всё откатывается назад. Твои `display.kdl`, `user.kdl` и `keyboard.kdl` не перезаписываются. Подробнее: [docs/updates.md](docs/updates.md).

## 📁 Что где

```
install.sh, bootstrap.sh     установка
config/quickshell/furry/     оболочка на QML: панель, окна, виджеты, блокировка
config/niri/                 niri: клавиши, правила окон, стекло
config/                      noctalia (обои и цвета), kitty, fish, fastfetch и др.
bin/                         движок обновлений, живые обои, распознавание речи, проверка системы
wallpapers/                  обои в 4K
docs/                        клавиши, обновления, картинки
```

Noctalia пока рисует сами обои, делает из них цвета и открывает свои настройки. Всё остальное — своя оболочка.

Обои: [wallpapers/CREDITS.md](wallpapers/CREDITS.md) (02, 03, 04, 06 и аниме увеличены до 4K нейросетью Real-ESRGAN). Аниме-обои только для личного некоммерческого использования. Изменения: [CHANGELOG.md](CHANGELOG.md).
