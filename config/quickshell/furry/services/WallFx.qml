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
        { id: "rain",         icon: "rain", label: "Дождь" },
        { id: "storm",        icon: "storm", label: "Ливень / Гроза" },
        { id: "neon_rain",    icon: "monitor", label: "Кибер-дождь + Боке" },
        { id: "blood_rain",   icon: "gem_ruby", label: "Кровавый дождь + Глитч" },
        { id: "snow",         icon: "snow", label: "Снег" },
        { id: "blizzard",     icon: "snow", label: "Метель (быстрый снег)" },
        { id: "frost_stars",  icon: "gem_sapphire", label: "Морозное сияние" },
        { id: "winter_bokeh", icon: "snow", label: "Зимние огни" },
        { id: "sparks",       icon: "sparkle", label: "Искры" },
        { id: "inferno",      icon: "flame", label: "Инферно (искры + пепел)" },
        { id: "embers_glow",  icon: "flame", label: "Тлеющие угли + Боке" },
        { id: "fireflies",    icon: "fallen_star", label: "Светлячки" },
        { id: "enchanted",    icon: "sparkle", label: "Магический лес" },
        { id: "glitch",       icon: "lightning", label: "Глитч" },
        { id: "rgb_glitch",   icon: "monitor", label: "RGB-глитч" },
        { id: "speed_glitch", icon: "wind", label: "Гипер-глитч 2×" },
        { id: "vhs",          icon: "film", label: "VHS-кассета 1989" },
        { id: "crt",          icon: "monitor", label: "CRT-монитор" },
        { id: "hologram",     icon: "gem_sapphire", label: "Голограмма" },
        { id: "petals",       icon: "blossom", label: "Лепестки сакуры" },
        { id: "sakura_dream", icon: "blossom", label: "Сакура + Боке" },
        { id: "sakura_wind",  icon: "wind", label: "Вихрь лепестков" },
        { id: "fireworks",    icon: "firework", label: "Салют" },
        { id: "festival",     icon: "firework", label: "Ночной фестиваль" },
        { id: "ash",          icon: "flame", label: "Пепел" },
        { id: "fallout",      icon: "fog", label: "Пепельная дымка" },
        { id: "bokeh",        icon: "sparkle", label: "Боке / Огни" },
        { id: "dream_glow",   icon: "cloud", label: "Сонный Bloom-ореол" },
        { id: "scan",         icon: "crosshair", label: "Лазерный сканер" },
        { id: "stars",        icon: "fallen_star", label: "Звёздное небо" },
        { id: "galaxy",       icon: "moon", label: "Космос / Туманность" },
        { id: "aurora",       icon: "fallen_star", label: "Северное сияние" },
        { id: "neon_edges",   icon: "lightning", label: "Неон-контуры (шейдер)" },
        { id: "prism",        icon: "gem_amethyst", label: "Призма / Хроматика" },
        { id: "film_grain",   icon: "film", label: "Киноплёнка 35mm" },
        { id: "spotlight",    icon: "torch", label: "Кино-прожектор" },
        { id: "mirror",       icon: "gem_sapphire", label: "Зеркальный мир + Боке" },
        { id: "pixel_arcade", icon: "slime_mini", label: "Ретро-пиксели + CRT" },
        { id: "none",         icon: "cross", label: "Без частиц" }
    ]

    readonly property var camList: [
        { id: "drift",    icon: "wind", label: "Плавный дрейф" },
        { id: "zoom",     icon: "magnifier", label: "Дыхание / Зум" },
        { id: "zoom_out", icon: "magnifier", label: "Отдаление / Пульс" },
        { id: "panx",     icon: "arrows_h", label: "Панорама" },
        { id: "tilt",     icon: "arrows_v", label: "Наклон" },
        { id: "orbit",    icon: "refresh", label: "Круговая орбита" },
        { id: "sway",     icon: "wind", label: "Покачивание" },
        { id: "shake",    icon: "lightning", label: "Экшен-дрожь" },
        { id: "still",    icon: "camera", label: "Без движения" }
    ]

    readonly property var lightList: [
        { id: "none",       icon: "cross", label: "Без света" },
        { id: "flicker",    icon: "bulb", label: "Неон-мерцание" },
        { id: "pulse",      icon: "heart", label: "Пульсация цвета" },
        { id: "hue",        icon: "rainbow", label: "Мягкий перелив" },
        { id: "rainbow",    icon: "rainbow", label: "Полная радуга 360°" },
        { id: "breathe",    icon: "wind", label: "Дыхание яркости" },
        { id: "strobe",     icon: "lightning", label: "Клубный строб" },
        { id: "cyber_glow", icon: "sparkle", label: "Контрастный перелив" }
    ]

    readonly property var filterList: [
        { id: "original",    icon: "picture", label: "Оригинал" },
        { id: "neon",        icon: "flame", label: "Неон / Сочные" },
        { id: "crimson",     icon: "gem_ruby", label: "Алый" },
        { id: "blood_noir",  icon: "gem_ruby", label: "Кровавый Нуар" },
        { id: "cyber",       icon: "gem_sapphire", label: "Киберпанк" },
        { id: "synthwave",   icon: "monitor", label: "Синтвейв" },
        { id: "vaporwave",   icon: "tree", label: "Вейпорвейв" },
        { id: "matrix",      icon: "gem_emerald", label: "Изумруд" },
        { id: "toxic",       icon: "flame_potion", label: "Токсик Лайм" },
        { id: "sunset",      icon: "sun", label: "Закат / Янтарь" },
        { id: "golden",      icon: "sparkle", label: "Золотой час" },
        { id: "sakura",      icon: "blossom", label: "Сакура" },
        { id: "amethyst",    icon: "gem_amethyst", label: "Аметист" },
        { id: "arctic",      icon: "snow", label: "Арктика" },
        { id: "emerald",     icon: "gem_emerald", label: "Нефрит" },
        { id: "noir",        icon: "moon", label: "Нуар Ч/Б" },
        { id: "silver",      icon: "fallen_star", label: "Серебро Ч/Б" },
        { id: "vintage",     icon: "film", label: "Винтаж / Сепия" },
        { id: "polaroid",    icon: "camera", label: "Полароид / Ретро" },
        { id: "thermal",     icon: "thermometer", label: "Тепловизор" },
        { id: "nightvision", icon: "eye", label: "Ночное видение" },
        { id: "invert",      icon: "refresh", label: "Негатив / Инверсия" },
        { id: "rgb_split",   icon: "monitor", label: "Хроматика RGB" },
        { id: "comic_edge",  icon: "palette", label: "Неоновая обводка" },
        { id: "dream_soft",  icon: "cloud", label: "Мягкий сон" },
        { id: "blur",        icon: "fog", label: "Мягкий блюр" },
        { id: "heavy_blur",  icon: "wind", label: "Сильный блюр" },
        { id: "dark",        icon: "moon", label: "Приглушённые" },
        { id: "vignette",    icon: "film", label: "Кино-виньетка" },
        { id: "pixel",       icon: "slime_mini", label: "Пиксель-арт" }
    ]

    readonly property var tintList: [
        { id: "auto",    icon: "palette", label: "Авто (обои)",     hex: "" },
        { id: "#ff1f3d", icon: "gem_ruby", label: "Алый",            hex: "#ff1f3d" },
        { id: "#3ee8ff", icon: "gem_sapphire", label: "Неон-циан",       hex: "#3ee8ff" },
        { id: "#22ff66", icon: "gem_emerald", label: "Матрица",         hex: "#22ff66" },
        { id: "#ffb000", icon: "flame", label: "Золото",          hex: "#ffb000" },
        { id: "#ff7eb6", icon: "blossom", label: "Сакура",          hex: "#ff7eb6" },
        { id: "#b44bff", icon: "gem_amethyst", label: "Фиолетовый",      hex: "#b44bff" },
        { id: "#ff6b1a", icon: "flame", label: "Оранжевый",       hex: "#ff6b1a" },
        { id: "#b6ff3b", icon: "flame_potion", label: "Токсик-лайм",     hex: "#b6ff3b" },
        { id: "#2f9bff", icon: "wind", label: "Ледяной синий",   hex: "#2f9bff" },
        { id: "#2ef2b8", icon: "gem_amethyst", label: "Мятный неон",     hex: "#2ef2b8" },
        { id: "#ff2ec4", icon: "monitor", label: "Маджента",        hex: "#ff2ec4" },
        { id: "#ff5e5b", icon: "gem_ruby", label: "Коралловый",      hex: "#ff5e5b" },
        { id: "#ffffff", icon: "fallen_star", label: "Белый",           hex: "#ffffff" }
    ]

    readonly property var presets: [
        { icon: "gem_ruby", label: "Алый глитч",     fx: "rgb_glitch",   cam: "drift",    light: "flicker",    flt: "crimson",    tint: "#ff1f3d" },
        { icon: "monitor", label: "Кибер-ливень",   fx: "neon_rain",    cam: "panx",     light: "cyber_glow", flt: "cyber",      tint: "#3ee8ff" },
        { icon: "blossom", label: "Сакура",         fx: "sakura_dream", cam: "zoom",     light: "breathe",    flt: "sakura",     tint: "#ff7eb6" },
        { icon: "flame", label: "Инферно",        fx: "inferno",      cam: "shake",    light: "flicker",    flt: "blood_noir", tint: "#ff6b1a" },
        { icon: "moon", label: "Космос",         fx: "galaxy",       cam: "orbit",    light: "hue",        flt: "amethyst",   tint: "#b44bff" },
        { icon: "film", label: "VHS 1989",       fx: "vhs",          cam: "sway",     light: "flicker",    flt: "synthwave",  tint: "#ff2ec4" },
        { icon: "sparkle", label: "Магия леса",     fx: "enchanted",    cam: "drift",    light: "breathe",    flt: "matrix",     tint: "#22ff66" },
        { icon: "snow", label: "Метель",          fx: "blizzard",     cam: "panx",     light: "breathe",    flt: "arctic",     tint: "#ffffff" },
        { icon: "fog", label: "Пепел",          fx: "fallout",      cam: "drift",    light: "flicker",    flt: "toxic",      tint: "#b6ff3b" },
        { icon: "rainbow", label: "Призма",         fx: "prism",        cam: "zoom_out", light: "rainbow",    flt: "neon",       tint: "auto" },
        { icon: "moon", label: "Нуар дождь",     fx: "storm",        cam: "tilt",     light: "none",       flt: "noir",       tint: "#ffffff" },
        { icon: "firework", label: "Салют",          fx: "festival",     cam: "zoom",     light: "pulse",      flt: "golden",     tint: "#ffb000" }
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
