pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 ✨ Wallpaper & Effects Studio service (replaces the GTK4 Python GUI).
// Drives furry-rice-rs (wallfx / animate) for ffmpeg rendering while keeping UI 100% native QML.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string bin: home + "/.local/bin/furry-rice-rs"
    readonly property string wallsDir: home + "/Pictures/Wallpapers/Furry"
    readonly property string previewDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/furry-wallfx-preview"

    property var wallpapers: []
    property string selected: ""
    property string previewPath: ""
    property int previewSeq: 0

    property string fx: "rain"
    property string cam: "drift"
    property string light: "none"
    property string flt: "original"
    property string tint: "auto"
    property bool syncColors: true

    property bool busy: false
    property string status: ""
    property bool animatingAll: false

    readonly property var fxList: [
        { id: "rain",         label: "🌧  Дождь" },
        { id: "storm",        label: "⛈  Ливень / Гроза" },
        { id: "neon_rain",    label: "🌆  Кибер-дождь + Боке" },
        { id: "blood_rain",   label: "🩸  Кровавый дождь + Глитч" },
        { id: "snow",         label: "❄  Снег" },
        { id: "blizzard",     label: "🌨  Метель (быстрый снег)" },
        { id: "frost_stars",  label: "🧊  Морозное сияние" },
        { id: "winter_bokeh", label: "⛄  Зимние огни" },
        { id: "sparks",       label: "✨  Искры" },
        { id: "inferno",      label: "🔥  Инферно (искры + пепел)" },
        { id: "embers_glow",  label: "☄  Тлеющие угли + Боке" },
        { id: "fireflies",    label: "🪲  Светлячки" },
        { id: "enchanted",    label: "🧚  Магический лес" },
        { id: "glitch",       label: "⚡  Глитч" },
        { id: "rgb_glitch",   label: "📺  RGB-глитч" },
        { id: "speed_glitch", label: "💨  Гипер-глитч 2×" },
        { id: "vhs",          label: "📼  VHS-кассета 1989" },
        { id: "crt",          label: "🖥  CRT-монитор" },
        { id: "hologram",     label: "🔷  Голограмма" },
        { id: "petals",       label: "🌸  Лепестки сакуры" },
        { id: "sakura_dream", label: "💮  Сакура + Боке" },
        { id: "sakura_wind",  label: "🍃  Вихрь лепестков" },
        { id: "fireworks",    label: "🎆  Салют" },
        { id: "festival",     label: "🎇  Ночной фестиваль" },
        { id: "ash",          label: "🌋  Пепел" },
        { id: "fallout",      label: "🌫  Пепельная дымка" },
        { id: "bokeh",        label: "🫧  Боке / Огни" },
        { id: "dream_glow",   label: "☁  Сонный Bloom-ореол" },
        { id: "scan",         label: "📡  Лазерный сканер" },
        { id: "stars",        label: "⭐  Звёздное небо" },
        { id: "galaxy",       label: "🌌  Космос / Туманность" },
        { id: "aurora",       label: "🌠  Северное сияние" },
        { id: "neon_edges",   label: "⚡  Неон-контуры (шейдер)" },
        { id: "prism",        label: "💎  Призма / Хроматика" },
        { id: "film_grain",   label: "🎞  Киноплёнка 35mm" },
        { id: "spotlight",    label: "🔦  Кино-прожектор" },
        { id: "mirror",       label: "🪞  Зеркальный мир + Боке" },
        { id: "pixel_arcade", label: "👾  Ретро-пиксели + CRT" },
        { id: "none",         label: "🚫  Без частиц" }
    ]

    readonly property var camList: [
        { id: "drift",    label: "🌊  Плавный дрейф" },
        { id: "zoom",     label: "🔍  Дыхание / Зум" },
        { id: "zoom_out", label: "🔭  Отдаление / Пульс" },
        { id: "panx",     label: "↔  Панорама" },
        { id: "tilt",     label: "↕  Наклон" },
        { id: "orbit",    label: "🌀  Круговая орбита" },
        { id: "sway",     label: "🍃  Покачивание" },
        { id: "shake",    label: "📳  Экшен-дрожь" },
        { id: "still",    label: "📷  Без движения" }
    ]

    readonly property var lightList: [
        { id: "none",       label: "🚫  Без света" },
        { id: "flicker",    label: "💡  Неон-мерцание" },
        { id: "pulse",      label: "💓  Пульсация цвета" },
        { id: "hue",        label: "🌈  Мягкий перелив" },
        { id: "rainbow",    label: "🦄  Полная радуга 360°" },
        { id: "breathe",    label: "🌬  Дыхание яркости" },
        { id: "strobe",     label: "⚡  Клубный строб" },
        { id: "cyber_glow", label: "✨  Контрастный перелив" }
    ]

    readonly property var filterList: [
        { id: "original",    label: "🖼  Оригинал" },
        { id: "neon",        label: "🔥  Неон / Сочные" },
        { id: "crimson",     label: "🩸  Алый" },
        { id: "blood_noir",  label: "🧛  Кровавый Нуар" },
        { id: "cyber",       label: "🧊  Киберпанк" },
        { id: "synthwave",   label: "🌆  Синтвейв" },
        { id: "vaporwave",   label: "🌴  Вейпорвейв" },
        { id: "matrix",      label: "🟢  Изумруд" },
        { id: "toxic",       label: "☣  Токсик Лайм" },
        { id: "sunset",      label: "🌅  Закат / Янтарь" },
        { id: "golden",      label: "✨  Золотой час" },
        { id: "sakura",      label: "🌸  Сакура" },
        { id: "amethyst",    label: "💜  Аметист" },
        { id: "arctic",      label: "❄  Арктика" },
        { id: "emerald",     label: "🐉  Нефрит" },
        { id: "noir",        label: "🖤  Нуар Ч/Б" },
        { id: "silver",      label: "🤍  Серебро Ч/Б" },
        { id: "vintage",     label: "🎞  Винтаж / Сепия" },
        { id: "polaroid",    label: "📸  Полароид / Ретро" },
        { id: "thermal",     label: "🌡  Тепловизор" },
        { id: "nightvision", label: "🕶  Ночное видение" },
        { id: "invert",      label: "🌀  Негатив / Инверсия" },
        { id: "rgb_split",   label: "📺  Хроматика RGB" },
        { id: "comic_edge",  label: "🖍  Неоновая обводка" },
        { id: "dream_soft",  label: "☁  Мягкий сон" },
        { id: "blur",        label: "🌫  Мягкий блюр" },
        { id: "heavy_blur",  label: "💨  Сильный блюр" },
        { id: "dark",        label: "🌑  Приглушённые" },
        { id: "vignette",    label: "🎬  Кино-виньетка" },
        { id: "pixel",       label: "👾  Пиксель-арт" }
    ]

    readonly property var tintList: [
        { id: "auto",    label: "🎨  Авто (обои)",     hex: "" },
        { id: "#ff1f3d", label: "🩸  Алый",            hex: "#ff1f3d" },
        { id: "#3ee8ff", label: "🧊  Неон-циан",       hex: "#3ee8ff" },
        { id: "#22ff66", label: "🟢  Матрица",         hex: "#22ff66" },
        { id: "#ffb000", label: "🔥  Золото",          hex: "#ffb000" },
        { id: "#ff7eb6", label: "🌸  Сакура",          hex: "#ff7eb6" },
        { id: "#b44bff", label: "💜  Фиолетовый",      hex: "#b44bff" },
        { id: "#ff6b1a", label: "🦊  Оранжевый",       hex: "#ff6b1a" },
        { id: "#b6ff3b", label: "☣  Токсик-лайм",     hex: "#b6ff3b" },
        { id: "#2f9bff", label: "🌊  Ледяной синий",   hex: "#2f9bff" },
        { id: "#2ef2b8", label: "💎  Мятный неон",     hex: "#2ef2b8" },
        { id: "#ff2ec4", label: "🌆  Маджента",        hex: "#ff2ec4" },
        { id: "#ff5e5b", label: "🪸  Коралловый",      hex: "#ff5e5b" },
        { id: "#ffffff", label: "🤍  Белый",           hex: "#ffffff" }
    ]

    readonly property var presets: [
        { label: "🩸 Алый глитч",     fx: "rgb_glitch",   cam: "drift",    light: "flicker",    flt: "crimson",    tint: "#ff1f3d" },
        { label: "🌆 Кибер-ливень",   fx: "neon_rain",    cam: "panx",     light: "cyber_glow", flt: "cyber",      tint: "#3ee8ff" },
        { label: "🌸 Сакура",         fx: "sakura_dream", cam: "zoom",     light: "breathe",    flt: "sakura",     tint: "#ff7eb6" },
        { label: "🔥 Инферно",        fx: "inferno",      cam: "shake",    light: "flicker",    flt: "blood_noir", tint: "#ff6b1a" },
        { label: "🌌 Космос",         fx: "galaxy",       cam: "orbit",    light: "hue",        flt: "amethyst",   tint: "#b44bff" },
        { label: "📼 VHS 1989",       fx: "vhs",          cam: "sway",     light: "flicker",    flt: "synthwave",  tint: "#ff2ec4" },
        { label: "🧚 Магия леса",     fx: "enchanted",    cam: "drift",    light: "breathe",    flt: "matrix",     tint: "#22ff66" },
        { label: "❄ Метель",          fx: "blizzard",     cam: "panx",     light: "breathe",    flt: "arctic",     tint: "#ffffff" },
        { label: "🌫 Пепел",          fx: "fallout",      cam: "drift",    light: "flicker",    flt: "toxic",      tint: "#b6ff3b" },
        { label: "🌈 Призма",         fx: "prism",        cam: "zoom_out", light: "rainbow",    flt: "neon",       tint: "auto" },
        { label: "🖤 Нуар дождь",     fx: "storm",        cam: "tilt",     light: "none",       flt: "noir",       tint: "#ffffff" },
        { label: "🎇 Салют",          fx: "festival",     cam: "zoom",     light: "pulse",      flt: "golden",     tint: "#ffb000" }
    ]

    function pretty(path) {
        if (!path) return "Не выбрано"
        const base = path.split("/").pop().replace(/\.[^.]+$/, "")
        return base.replace(/^(live|my|fx)-/, "").replace(/-/g, " ").replace(/^[0-9\s]+/, "") || base
    }

    function openWith(path) {
        if (path && path.startsWith("/")) {
            selected = path
            updatePreview()
        }
        Ui.show("wallfx")
    }

    function refresh() {
        if (!listProc.running) listProc.running = true
    }

    function selectWallpaper(path) {
        if (!path || selected === path) return
        selected = path
        updatePreview()
    }

    function pickRandom() {
        if (!wallpapers.length) return
        const idx = Math.floor(Math.random() * wallpapers.length)
        selected = wallpapers[idx]
        updatePreview()
    }

    function applyPreset(p) {
        if (!p) return
        fx = p.fx; cam = p.cam; light = p.light; flt = p.flt; tint = p.tint
        status = "Пресет: " + p.label
        updatePreview()
    }

    function updatePreview() {
        if (!selected) { previewPath = ""; return }
        if (flt === "original") {
            previewPath = "file://" + selected
            return
        }
        previewTimer.restart()
    }

    Timer {
        id: previewTimer
        interval: 120
        onTriggered: {
            if (!root.selected) return
            if (prevProc.running) prevProc.running = false
            root.previewSeq += 1
            const out = root.previewDir + "/prev-" + root.previewSeq + ".png"
            prevProc.outPath = out
            prevProc.command = [root.bin, "wallfx", "preview", root.selected, root.flt, out]
            prevProc.running = true
        }
    }

    Process {
        id: prevProc
        property string outPath: ""
        onExited: code => {
            if (code === 0 && outPath) root.previewPath = "file://" + outPath
            else if (root.selected) root.previewPath = "file://" + root.selected
        }
    }

    function pickCustomFile() {
        if (fileProc.running) return
        fileProc.running = true
    }

    Process {
        id: fileProc
        command: ["sh", "-c", `
            if command -v zenity >/dev/null 2>&1; then
                zenity --file-selection --title="Выбрать обои" --file-filter="Картинки | *.png *.jpg *.jpeg *.webp *.bmp" 2>/dev/null
            elif command -v kdialog >/dev/null 2>&1; then
                kdialog --getopenfilename "$HOME/Pictures" "*.png *.jpg *.jpeg *.webp *.bmp" 2>/dev/null
            fi
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim()
                if (p && p.startsWith("/")) {
                    root.selected = p
                    root.updatePreview()
                }
            }
        }
    }

    function applyStatic() {
        if (!selected || busy) return
        busy = true
        status = "Применяю обои…"
        const args = [bin, "wallfx", "static", selected, flt]
        if (!syncColors) args.push("--no-sync")
        actionProc.command = args
        actionProc.running = true
    }

    function applyLive() {
        if (!selected || busy) return
        busy = true
        status = "Рендерю живые обои (8 сек, 30 fps)…"
        const args = [bin, "wallfx", "live", selected, fx, cam, light, flt, tint]
        if (!syncColors) args.push("--no-sync")
        actionProc.command = args
        actionProc.running = true
    }

    function animateAll(force) {
        if (animatingAll) return
        animatingAll = true
        status = "Запущена пакетная анимация всех обоев в фоне…"
        const args = [bin, "animate"]
        if (force) args.push("--force")
        animProc.command = args
        animProc.running = true
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                const msg = text.trim()
                if (msg) root.status = msg
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const err = text.trim()
                if (err) root.status = "Ошибка: " + err.split("\n")[0]
            }
        }
        onExited: code => {
            root.busy = false
            if (code === 0) {
                if (!root.status || root.status.endsWith("…")) root.status = "Готово!"
                RiceState.refresh()
            } else if (!root.status.startsWith("Ошибка")) {
                root.status = "Ошибка выполнения (код " + code + ")"
            }
        }
    }

    Process {
        id: animProc
        onExited: code => {
            root.animatingAll = false
            root.status = code === 0 ? "Пакетная анимация завершена!" : "Анимация остановлена"
        }
    }

    Process {
        id: listProc
        command: ["sh", "-c", `
            cur=$(noctalia msg wallpaper-get 2>/dev/null || cat "$HOME/.config/furry-rice/last-wallpaper" 2>/dev/null)
            echo "CUR|$cur"
            [ -d "$HOME/Pictures/Wallpapers/Furry" ] && find "$HOME/Pictures/Wallpapers/Furry" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' \\) | sort | sed 's/^/WALL|/'
            true
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                let cur = ""
                const list = []
                for (const raw of text.split("\n")) {
                    if (raw.startsWith("CUR|")) cur = raw.slice(4).trim()
                    else if (raw.startsWith("WALL|")) list.push(raw.slice(5).trim())
                }
                root.wallpapers = list
                if (!root.selected) {
                    root.selected = (cur && list.includes(cur)) ? cur : (cur || list[0] || "")
                    root.updatePreview()
                }
            }
        }
    }
}
