pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// ⚔ Terraria Pixel v4.0 Desktop Widget Layouts (with animated Terraria Bosses & Boss Health Bar!).
// Writes ~/.config/noctalia/desktop-widgets.toml and remembers the set in ~/.config/furry-rice/desktop-widgets.json.
Singleton {
    id: root

    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string deskToml: cfg + "/noctalia/desktop-widgets.toml"
    readonly property string stateFile: cfg + "/furry-rice/desktop-widgets.json"
    readonly property string lastFile: cfg + "/furry-rice/desktop-widgets-last.json"

    // id, label, type, box [cx, cy, w, h] on a 1920×1080 screen, settings
    readonly property var catalog: [
        {"id": "clock", "label": "Часы + дата (пиксельные)", "type": "clock", "box": [214.0, 142.0, 380.0, 144.0], "settings": {"clock_style": "digital", "format": "{:%H:%M}\n{:%a, %d %B}", "center_text": true, "color": "#fff099", "shadow": true, "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 18.0}},
        {"id": "clock_analog", "label": "Часы стрелочные (аналоговые)", "type": "clock", "box": [214.0, 210.0, 272.0, 272.0], "settings": {"clock_style": "analog", "circle": true, "show_seconds": true, "color": "#f5c842", "shadow": true, "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 18.0}},
        {"id": "weather", "label": "Погода + прогноз на 5 дней", "type": "weather", "box": [214.0, 336.0, 380.0, 206.0], "settings": {"show_forecast": true, "forecast_days": 5, "shadow": true, "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 18.0}},
        {"id": "calendar", "label": "Календарь", "type": "calendar", "box": [214.0, 592.0, 380.0, 268.0], "settings": {"show_events": false, "show_week_numbers": false, "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 16.0}},
        {"id": "media", "label": "Плеер + пиксельный эквалайзер", "type": "media_player", "box": [214.0, 836.0, 380.0, 178.0], "settings": {"layout": "horizontal", "album_art_background": true, "album_art_blur": 20, "audio_visualizer": true, "hide_when_no_media": false, "shadow": true, "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 16.0}},
        {"id": "volume", "label": "Громкость (пиксельный ползунок)", "type": "volume", "box": [214.0, 992.0, 380.0, 94.0], "settings": {"show_device": true, "track_color": "#f5c842", "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 12.0}},
        {"id": "boss", "label": "Босс Terraria (анимированный, клик = удар, колесо = смена)", "type": "boss", "box": [1260.0, 290.0, 210.0, 224.0], "settings": {"show_name": false, "background_opacity": 0.0, "background_padding": 0.0}},
        {"id": "boss_slime", "label": "Король Слизней (второй босс на столе)", "type": "boss", "box": [660.0, 840.0, 188.0, 198.0], "settings": {"boss_id": "slime", "show_name": false, "background_opacity": 0.0, "background_padding": 0.0}},
        {"id": "boss_bar", "label": "Полоса HP Босса Terraria (живая нагрузка + смена босса)", "type": "boss_bar", "box": [960.0, 1020.0, 620.0, 66.0], "settings": {"background_color": "#1c2448", "background_opacity": 0.84, "background_radius": 0.0, "background_padding": 10.0}},
        {"id": "banner", "label": "Баннер TERRARIA v4.0", "type": "label", "box": [960.0, 1030.0, 420.0, 44.0], "settings": {"title": "T E R R A R I A · v 4 . 0  ", "color": "#f5c842", "shadow": true, "background_color": "#1c2448", "background_opacity": 0.76, "background_radius": 0.0, "background_padding": 10.0}},
        {"id": "crest", "label": "Эмблема Terraria (остров)", "type": "sticker", "box": [960.0, 768.0, 148.0, 148.0], "settings": {"image_path": "@CFG@/quickshell/furry/assets/terraria/terraria-fastfetch-logo.png", "opacity": 0.96, "background_opacity": 0.0, "background_padding": 0.0}},
        {"id": "visualizer", "label": "Пиксельный эквалайзер над полосой босса", "type": "audio_visualizer", "box": [960.0, 948.0, 560.0, 56.0], "settings": {"mirrored": true, "show_wave": false, "show_when_idle": false, "background_opacity": 0.0, "background_padding": 0.0}},
        {"id": "cpu", "label": "CPU график + температура (HP)", "type": "sysmon", "box": [1732.0, 166.0, 328.0, 190.0], "settings": {"display": "graph", "stat": "cpu_usage", "stat2": "cpu_temp", "highlight_color": "#ef233c", "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 16.0}},
        {"id": "gpu", "label": "GPU график + температура (огонь)", "type": "sysmon", "box": [1732.0, 376.0, 328.0, 190.0], "settings": {"display": "graph", "stat": "gpu_usage", "stat2": "gpu_temp", "highlight_color": "#ff7043", "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 16.0}},
        {"id": "mem", "label": "RAM + VRAM график (мана)", "type": "sysmon", "box": [1732.0, 586.0, 328.0, 190.0], "settings": {"display": "graph", "stat": "ram_pct", "stat2": "gpu_vram", "highlight_color": "#29b6f6", "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 16.0}},
        {"id": "net", "label": "Сеть ↓/↑ живой график", "type": "sysmon", "box": [1732.0, 796.0, 328.0, 190.0], "settings": {"display": "graph", "stat": "net_rx", "stat2": "net_tx", "network_speed_unit": "auto", "network_speed_compact": true, "highlight_color": "#4caf50", "background_color": "#1c2448", "background_opacity": 0.78, "background_radius": 0.0, "background_padding": 16.0}}
    ]
    readonly property var variants: [
        {"key": "0", "label": "0 виджетов  — чистый мир Terraria (только обои)", "ids": [], "over": {}},
        {"key": "2", "label": "2 виджета   — Ночной Дозор (часы + босс + полоса HP)", "ids": ["clock", "boss", "boss_bar"], "over": {"clock": [1704.0, 142.0, 380.0, 144.0]}},
        {"key": "4", "label": "4 виджета   — Минимал (часы, погода, босс, полоса HP)", "ids": ["clock", "weather", "boss", "boss_bar"], "over": {"clock": [1704.0, 142.0, 380.0, 144.0], "weather": [1704.0, 336.0, 380.0, 206.0]}},
        {"key": "5", "label": "5 виджетов  — Стрелочные (аналоговые часы, погода, плеер, босс, полоса HP)", "ids": ["clock_analog", "weather", "media", "boss", "boss_bar"], "over": {"clock_analog": [1736.0, 210.0, 272.0, 272.0], "weather": [1704.0, 470.0, 380.0, 206.0], "media": [1704.0, 926.0, 380.0, 178.0]}},
        {"key": "6", "label": "6 виджетов  — Terraria Стиль (часы, погода, плеер, босс, Король Слизней, полоса HP)", "ids": ["clock", "weather", "media", "boss", "boss_slime", "boss_bar"], "over": {"clock": [1704.0, 142.0, 380.0, 144.0], "weather": [1704.0, 336.0, 380.0, 206.0], "media": [1704.0, 926.0, 380.0, 178.0]}},
        {"key": "8", "label": "8 виджетов  — Босс-Арена (часы, плеер, босс, полоса HP + CPU/GPU/RAM/Сеть)", "ids": ["clock", "media", "boss", "boss_bar", "cpu", "gpu", "mem", "net"], "over": {}},
        {"key": "10", "label": "10 виджетов — Terraria Баланс (часы, погода, плеер, звук, босс, полоса HP, CPU/GPU/RAM/Сеть)", "ids": ["clock", "weather", "media", "volume", "boss", "boss_bar", "cpu", "gpu", "mem", "net"], "over": {}},
        {"key": "11", "label": "11 виджетов — Terraria Максимум (всё + Босс + Король Слизней + полоса HP)", "ids": ["clock", "weather", "calendar", "media", "volume", "boss", "boss_slime", "boss_bar", "visualizer", "cpu", "gpu", "mem", "net"], "over": {}}
    ]
    // ⚔ pixel sprite per widget type (menus, edit mode)
    readonly property var typeIcon: ({ clock: "clock", weather: "cloud", media_player: "music", audio_visualizer: "harp", label: "doc", sticker: "paw", sysmon: "cpu", calendar: "calendar", volume: "harp", boss: "swords", boss_bar: "heart" })
    readonly property var short: {"clock": "часы", "clock_analog": "часы", "weather": "погода", "calendar": "календарь", "media": "плеер", "volume": "звук", "boss": "босс", "boss_slime": "слизень", "boss_bar": "HP босса", "banner": "TERRARIA", "crest": "остров", "visualizer": "▮▯▮", "cpu": "CPU", "gpu": "GPU", "mem": "RAM", "net": "сеть"}
    readonly property var byId: { const m = {}; for (const c of catalog) m[c.id] = c; return m }
    readonly property var aliases: ({ none: "0", off: "0", shadow: "2", ultra: "2", minimal: "4", "minimal-neon": "4", analog: "5", "analog-lounge": "5",
                                      style: "6", furry: "6", terraria: "11", boss: "11", gamer: "8", "gamer-hud": "8", balanced: "10", "12": "11", full: "11", max: "11", "cyber-hud": "11" })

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

    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    function hex(c) { return "#" + [c.r, c.g, c.b].map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("") }
    function palette() {
        const p = Theme.primary, s = Theme.secondary, surf = Theme.panelBlue, white = Qt.rgba(1, 1, 1, 1)
        return { p1: hex(p), p2: hex(s), p3: hex(mix(p, s, 0.5)), p4: hex(mix(p, white, 0.28)), bg: hex(surf), txt: "#fff4cc" }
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
        if (order.includes("visualizer") && order.includes("boss_bar")) {
            order = order.filter(w => w !== "visualizer")
            order.splice(order.indexOf("boss_bar"), 0, "visualizer")
        }
        const names = order.map((w, i) => "furry-" + w + "-" + i + "@" + out)
        const L = ["# Terraria Pixel v4.0 — desktop widgets & bosses", "# Сменить раскладку: ПКМ по столу или Mod+Ctrl+D", "# Передвинуть вручную: Mod+Ctrl+E", "",
                   "[desktop_widgets]", "enabled = false",
                   "shell_enabled = " + (order.length ? "true" : "false"), "schema_version = 2"]
        if (names.length) { L.push("widget_order = ["); for (const n of names) L.push('    "' + n + '",'); L.push("]") }
        else L.push("widget_order = []")
        L.push("", "    [desktop_widgets.grid]", "    cell_size = 16", "    major_interval = 4", "    visible = true")
        order.forEach((w, i) => {
            const c = byId[w], b = over[w] || c.box, st = Object.assign({}, c.settings)
            if ("background_color" in st) st.background_color = pal.bg
            if ("track_color" in st) st.track_color = "#f5c842"
            if ("highlight_color" in st) st.highlight_color = ({ cpu: "#ef233c", gpu: "#ff7043", mem: "#29b6f6", net: "#4caf50" })[w] || pal.p1
            if ("color" in st) st.color = w === "clock" ? pal.txt : "#f5c842"
            if ("image_path" in st) st.image_path = st.image_path.replace("@CFG@", root.cfg)
            L.push("", '    [desktop_widgets.widget."' + names[i] + '"]', '    type = "' + c.type + '"', '    output = "' + out + '"',
                   "    cx = " + num(b[0]), "    cy = " + num(b[1]), "    box_width = " + num(b[2]), "    box_height = " + num(b[3]),
                   "    placement_width = 1920.0", "    placement_height = 1080.0", "    rotation = 0.0", "",
                   '        [desktop_widgets.widget."' + names[i] + '".settings]')
            for (const k in st) L.push("        " + k + " = " + val(st[k]))
        })
        const text = L.join("\n") + "\n"
        tomlOut.setText(text)
        Desk.parse(text)
        stateOut.setText(JSON.stringify({ preset: presetName || "custom", widgets: order }, null, 2) + "\n")
        if (!quiet) Quickshell.execDetached(["notify-send", "-a", "Terraria Rice v4.0", "-i", Ui.icon, "Виджеты рабочего стола обновлены",
                                             "Активно виджетов: " + order.length + (presetName ? " (" + presetName + ")" : "")])
    }

    function applyPreset(key, quiet) {
        key = aliases[String(key).toLowerCase()] || String(key)
        const v = variants.find(x => x.key === key)
        if (!v) return false
        write(v.ids, v.over, v.ids.length + " шт.", quiet)
        return true
    }

    function currentBoxes() {
        const over = {}
        for (const w of Desk.widgets) {
            const m = String(w.id).match(/^furry-([a-z0-9_]+)-\d+@/)
            if (m && byId[m[1]]) over[m[1]] = [w.cx * 1920 / w.pw, w.cy * 1080 / w.ph, w.w, w.h]
        }
        return over
    }
    function idOf(widgetId) { const m = String(widgetId).match(/^furry-([a-z0-9_]+)-\d+@/); return m ? m[1] : "" }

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

    function toggleAll() {
        if (active.length) {
            lastView.setText(JSON.stringify({ widgets: active }))
            write([], {}, "0 шт.", true)
            Quickshell.execDetached(["notify-send", "-a", "Terraria Rice v4.0", "-i", Ui.icon, "Виджеты убраны", "Вернуть — Mod+Ctrl+D или ПКМ по столу"])
            return
        }
        let last = []
        try { last = JSON.parse(lastView.text()).widgets.filter(w => byId[w]) } catch (e) { }
        if (last.length) write(last, {}, last.length + " шт.", false)
        else applyPreset("11", false)
    }
}
