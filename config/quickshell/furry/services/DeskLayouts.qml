pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 ▦ desktop widget layouts: 0 / 2 / 4 / 5 / 6 / 8 / 10 / 11 widgets, or your own set, one by one.
// Writes ~/.config/noctalia/desktop-widgets.toml (Desk.qml draws it) in the colours of the wallpaper,
// and remembers the set in ~/.config/furry-niri/desktop-widgets.json. Picker: popups/WidgetPicker.qml.
Singleton {
    id: root

    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string deskToml: cfg + "/noctalia/desktop-widgets.toml"
    readonly property string stateFile: cfg + "/furry-niri/desktop-widgets.json"
    readonly property string lastFile: cfg + "/furry-niri/desktop-widgets-last.json"

    // id, label, type, box [cx, cy, w, h] on a 1920×1080 screen, settings
    readonly property var catalog: [
        {"id": "clock", "label": "Часы + дата (цифровые)", "type": "clock", "box": [216.0, 148.0, 384.0, 148.0], "settings": {"clock_style": "digital", "format": "{:%H:%M}\n{:%a, %d %B}", "center_text": true, "color": "#f5edf0", "shadow": true, "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "clock_analog", "label": "Часы стрелочные (аналоговые)", "type": "clock", "box": [216.0, 214.0, 280.0, 280.0], "settings": {"clock_style": "analog", "circle": true, "show_seconds": true, "color": "#ff2442", "shadow": true, "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "weather", "label": "Погода + прогноз на 5 дней", "type": "weather", "box": [216.0, 342.0, 384.0, 208.0], "settings": {"show_forecast": true, "forecast_days": 5, "shadow": true, "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "calendar", "label": "Календарь", "type": "calendar", "box": [216.0, 598.0, 384.0, 272.0], "settings": {"show_events": false, "show_week_numbers": false, "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "media", "label": "Плеер (размытая обложка + эквалайзер)", "type": "media_player", "box": [216.0, 840.0, 384.0, 180.0], "settings": {"layout": "horizontal", "album_art_background": true, "album_art_blur": 24, "audio_visualizer": true, "hide_when_no_media": false, "shadow": true, "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "volume", "label": "Громкость (алый ползунок)", "type": "volume", "box": [216.0, 994.0, 384.0, 96.0], "settings": {"show_device": true, "track_color": "#ff1f3d", "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 12.0}},
        {"id": "banner", "label": "Надпись FURRY NIRI (🐾 F U R R Y · N I R I 🐾)", "type": "label", "box": [960.0, 1032.0, 380.0, 44.0], "settings": {"title": "🐾  F U R R Y · N I R I  🐾", "color": "#ff2442", "shadow": true, "background_color": "#100b10", "background_opacity": 0.42, "background_radius": 22.0, "background_padding": 10.0}},
        {"id": "crest", "label": "Лапка (эмблема по центру)", "type": "sticker", "box": [960.0, 768.0, 132.0, 132.0], "settings": {"image_path": "@CFG@/noctalia/stickers/furry-paw.png", "opacity": 0.96, "background_opacity": 0.0, "background_padding": 0.0}},
        {"id": "visualizer", "label": "Эквалайзер вокруг надписи FURRY NIRI", "type": "audio_visualizer", "box": [960.0, 978.0, 520.0, 64.0], "settings": {"mirrored": true, "show_wave": false, "show_when_idle": false, "background_opacity": 0.0, "background_padding": 0.0}},
        {"id": "cpu", "label": "CPU график + температура", "type": "sysmon", "box": [1732.0, 170.0, 328.0, 192.0], "settings": {"display": "graph", "stat": "cpu_usage", "stat2": "cpu_temp", "highlight_color": "#ff1f3d", "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "gpu", "label": "GPU график + температура", "type": "sysmon", "box": [1732.0, 382.0, 328.0, 192.0], "settings": {"display": "graph", "stat": "gpu_usage", "stat2": "gpu_temp", "highlight_color": "#c8102e", "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "mem", "label": "RAM + VRAM живой график", "type": "sysmon", "box": [1732.0, 594.0, 328.0, 192.0], "settings": {"display": "graph", "stat": "ram_pct", "stat2": "gpu_vram", "highlight_color": "#e63956", "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}},
        {"id": "net", "label": "Сеть ↓/↑ живой график", "type": "sysmon", "box": [1732.0, 806.0, 328.0, 192.0], "settings": {"display": "graph", "stat": "net_rx", "stat2": "net_tx", "network_speed_unit": "auto", "network_speed_compact": true, "highlight_color": "#ff4d6d", "background_color": "#100b10", "background_opacity": 0.52, "background_radius": 22.0, "background_padding": 20.0}}
    ]
    readonly property var variants: [
        {"key": "0", "label": "0 виджетов  — чистый рабочий стол (только обои)", "ids": [], "over": {}},
        {"key": "2", "label": "2 виджета   — Тень (часы + надпись FURRY NIRI)", "ids": ["clock", "banner"], "over": {"clock": [1704.0, 148.0, 384.0, 148.0]}},
        {"key": "4", "label": "4 виджета   — Минимал (часы, погода+прогноз, плеер, надпись)", "ids": ["clock", "weather", "media", "banner"], "over": {"clock": [1704.0, 148.0, 384.0, 148.0], "weather": [1704.0, 342.0, 384.0, 208.0], "media": [1704.0, 932.0, 384.0, 184.0]}},
        {"key": "5", "label": "5 виджетов  — Аналоговые (стрелочные часы, погода, плеер, надпись, эквалайзер)", "ids": ["clock_analog", "weather", "media", "banner", "visualizer"], "over": {"clock_analog": [1736.0, 214.0, 280.0, 280.0], "weather": [1704.0, 474.0, 384.0, 208.0], "media": [1704.0, 932.0, 384.0, 184.0]}},
        {"key": "6", "label": "6 виджетов  — Фурри Стиль (часы, погода, плеер, звук, надпись, эквалайзер)", "ids": ["clock", "weather", "media", "volume", "banner", "visualizer"], "over": {"clock": [1704.0, 148.0, 384.0, 148.0], "weather": [1704.0, 342.0, 384.0, 208.0], "media": [1704.0, 932.0, 384.0, 184.0]}},
        {"key": "8", "label": "8 виджетов  — Геймер (часы, плеер, звук, надпись + графики CPU/GPU/RAM/Сеть)", "ids": ["clock", "media", "volume", "banner", "cpu", "gpu", "mem", "net"], "over": {}},
        {"key": "10", "label": "10 виджетов — Баланс (часы, погода, плеер, звук, надпись, эквалайзер, CPU/GPU/RAM/Сеть)", "ids": ["clock", "weather", "media", "volume", "banner", "visualizer", "cpu", "gpu", "mem", "net"], "over": {}},
        {"key": "11", "label": "11 виджетов — Максимум (все виджеты)", "ids": ["clock", "weather", "calendar", "media", "volume", "banner", "visualizer", "cpu", "gpu", "mem", "net"], "over": {}}
    ]
    readonly property var short: {"clock": "часы", "clock_analog": "часы", "weather": "погода", "calendar": "календарь", "media": "плеер", "volume": "звук", "banner": "FURRY·NIRI", "crest": "лапка", "visualizer": "▮▯▮", "cpu": "CPU", "gpu": "GPU", "mem": "RAM", "net": "сеть"}
    readonly property var byId: { const m = {}; for (const c of catalog) m[c.id] = c; return m }
    readonly property var aliases: ({ none: "0", off: "0", shadow: "2", ultra: "2", minimal: "4", "minimal-neon": "4", analog: "5", "analog-lounge": "5",
                                      style: "6", furry: "6", gamer: "8", "gamer-hud": "8", balanced: "10", "12": "11", full: "11", max: "11", "cyber-hud": "11" })

    // what is on the desktop now: the ids behind "furry-<id>-<n>@<output>" names
    readonly property var active: {
        if (!Desk.enabled) return []
        const out = []
        for (const w of Desk.widgets) {
            const m = String(w.id).match(/^furry-([a-z0-9_]+)-\d+@/)
            if (m && byId[m[1]] && !out.includes(m[1])) out.push(m[1])
        }
        return out
    }
    function variantName(v) { const m = v.label.match(/—\s*([^(]+)/); return m ? m[1].trim() : v.label }
    function variantAbout(v) { const m = v.label.match(/\(([^)]*)\)/); return m ? m[1] : "" }
    function isCurrent(v) { return v.ids.length === active.length && v.ids.every(i => active.includes(i)) }

    // the wallpaper's colours for the cards
    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    function hex(c) { return "#" + [c.r, c.g, c.b].map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("") }
    function palette() {
        const p = Theme.primary, s = Theme.secondary, surf = Theme.surface, white = Qt.rgba(1, 1, 1, 1)
        const lum = 0.299 * surf.r + 0.587 * surf.g + 0.114 * surf.b
        const base = lum < 0.25 ? surf : mix(p, Qt.rgba(8 / 255, 8 / 255, 12 / 255, 1), 0.88)
        return { p1: hex(p), p2: hex(s), p3: hex(mix(p, s, 0.5)), p4: hex(mix(p, white, 0.28)), bg: hex(mix(base, p, 0.08)), txt: hex(mix(p, white, 0.9)) }
    }

    function val(v) {
        if (typeof v === "boolean") return v ? "true" : "false"
        if (typeof v === "number") return String(v)
        return JSON.stringify(String(v))
    }
    function num(v) { return Number.isInteger(v) ? v.toFixed(1) : String(v) }

    FileView { id: tomlOut; path: root.deskToml; printErrors: false }
    FileView { id: stateOut; path: root.stateFile; printErrors: false }
    FileView { id: lastView; path: root.lastFile; printErrors: false; blockLoading: true }

    function write(ids, over, presetName, quiet) {
        over = over || {}
        const out = (Quickshell.screens[0] || {}).name || "DP-1"
        const pal = palette()
        let order = ids.filter(w => byId[w])
        if (order.includes("visualizer") && order.includes("banner")) {   // the bars go under the text: draw them first
            order = order.filter(w => w !== "visualizer")
            order.splice(order.indexOf("banner"), 0, "visualizer")
        }
        const names = order.map((w, i) => "furry-" + w + "-" + i + "@" + out)
        const L = ["# 🐾 Furry Niri Rice — paw desktop widgets", "# Сменить раскладку: ПКМ по ▦ на панели или Mod+Ctrl+D", "# Передвинуть вручную: Mod+Ctrl+E", "",
                   "[desktop_widgets]", "enabled = false   # Noctalia's own widgets stay off: the QML shell draws them",
                   "shell_enabled = " + (order.length ? "true" : "false"), "schema_version = 2"]
        if (names.length) { L.push("widget_order = ["); for (const n of names) L.push('    "' + n + '",'); L.push("]") }
        else L.push("widget_order = []")
        L.push("", "    [desktop_widgets.grid]", "    cell_size = 16", "    major_interval = 4", "    visible = true")
        order.forEach((w, i) => {
            const c = byId[w], b = over[w] || c.box, st = Object.assign({}, c.settings)
            if ("background_color" in st) st.background_color = pal.bg
            if ("track_color" in st) st.track_color = pal.p1
            if ("highlight_color" in st) st.highlight_color = ({ cpu: pal.p1, gpu: pal.p2, mem: pal.p3, net: pal.p4 })[w] || pal.p1
            if ("color" in st) st.color = w === "clock" ? pal.txt : pal.p1
            if ("image_path" in st) st.image_path = st.image_path.replace("@CFG@", root.cfg)
            L.push("", '    [desktop_widgets.widget."' + names[i] + '"]', '    type = "' + c.type + '"', '    output = "' + out + '"',
                   "    cx = " + num(b[0]), "    cy = " + num(b[1]), "    box_width = " + num(b[2]), "    box_height = " + num(b[3]),
                   "    placement_width = 1920.0", "    placement_height = 1080.0", "    rotation = 0.0", "",
                   '        [desktop_widgets.widget."' + names[i] + '".settings]')
            for (const k in st) L.push("        " + k + " = " + val(st[k]))
        })
        const text = L.join("\n") + "\n"
        tomlOut.setText(text)
        Desk.parse(text)                 // our own write does not come back as a file change
        stateOut.setText(JSON.stringify({ preset: presetName || "custom", widgets: order }, null, 2) + "\n")
        if (!quiet) Quickshell.execDetached(["notify-send", "-a", "Furry Niri", "-i", Ui.icon, "🐾 Виджеты рабочего стола обновлены",
                                             "Активно виджетов: " + order.length + (presetName ? " (" + presetName + ")" : "")])
    }

    function applyPreset(key, quiet) {
        key = aliases[String(key).toLowerCase()] || String(key)
        const v = variants.find(x => x.key === key)
        if (!v) return false
        write(v.ids, v.over, v.ids.length + " шт.", quiet)
        return true
    }

    // where the widgets stand now (moved by hand too), in the 1920×1080 placement space: kept when one is added or removed
    function currentBoxes() {
        const over = {}
        for (const w of Desk.widgets) {
            const m = String(w.id).match(/^furry-([a-z0-9_]+)-\d+@/)
            if (m && byId[m[1]]) over[m[1]] = [w.cx * 1920 / w.pw, w.cy * 1080 / w.ph, w.w, w.h]
        }
        return over
    }
    function idOf(widgetId) { const m = String(widgetId).match(/^furry-([a-z0-9_]+)-\d+@/); return m ? m[1] : "" }

    // 🖱 right click on the desktop → this widget right here (x, y: the click on a screen of sw × sh)
    function addAt(id, x, y, sw, sh) {
        const c = byId[id]
        if (!c) return
        const over = currentBoxes()
        let cur = active.filter(i => i !== id)
        if (id === "clock") cur = cur.filter(i => i !== "clock_analog")
        if (id === "clock_analog") cur = cur.filter(i => i !== "clock")
        const w = c.box[2], h = c.box[3]
        const cx = Math.max(w / 2 + 8, Math.min(1920 - w / 2 - 8, x * 1920 / sw))
        const cy = Math.max(h / 2 + 8, Math.min(1080 - h / 2 - 8, y * 1080 / sh))
        over[id] = [Math.round(cx), Math.round(cy), w, h]
        cur.push(id)
        write(catalog.map(k => k.id).filter(k => cur.includes(k)), over, "свой набор · " + cur.length + " шт.", true)
    }
    function remove(id) {
        const cur = active.filter(i => i !== id)
        write(catalog.map(k => k.id).filter(k => cur.includes(k)), currentBoxes(), "свой набор · " + cur.length + " шт.", true)
    }

    // one widget on / off (the two clocks never together)
    function toggleOne(id) {
        let cur = active.slice()
        if (cur.includes(id)) cur = cur.filter(x => x !== id)
        else {
            if (id === "clock") cur = cur.filter(x => x !== "clock_analog")
            if (id === "clock_analog") cur = cur.filter(x => x !== "clock")
            cur.push(id)
        }
        const ordered = catalog.map(c => c.id).filter(x => cur.includes(x))
        write(ordered, currentBoxes(), "свой набор · " + ordered.length + " шт.", true)
    }

    // ▦ on the bar, left click: take every widget away / bring the last set back
    function toggleAll() {
        if (active.length) {
            lastView.setText(JSON.stringify({ widgets: active }))
            write([], {}, "0 шт.", true)
            Quickshell.execDetached(["notify-send", "-a", "Furry Niri", "-i", Ui.icon, "🐾 Виджеты убраны", "Вернуть — ЛКМ по кнопке ▦ на панели, выбрать другие — ПКМ"])
            return
        }
        let last = []
        try { last = JSON.parse(lastView.text()).widgets.filter(w => byId[w]) } catch (e) { }
        if (last.length) write(last, {}, last.length + " шт.", false)
        else applyPreset("6", false)
    }
}
