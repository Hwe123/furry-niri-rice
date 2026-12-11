pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 desktop widgets: reads ~/.config/noctalia/desktop-widgets.toml (written by furry-rice-widgets),
// keeps them shown / hidden, and in edit mode writes the new place and size back to the same file.
Singleton {
    id: root

    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/noctalia/desktop-widgets.toml"

    property var widgets: []          // [{ id, type, output, cx, cy, w, h, pw, ph, s: {settings} }]
    property bool enabled: true       // [desktop_widgets] enabled in the file
    property bool hidden: false       // hidden for now (game mode, quiet mode, 👁)
    property bool editing: false
    property int grid: 16
    readonly property bool shown: enabled && !hidden

    // how many widgets of a kind are on: services start only when someone needs them
    function count(type, test) {
        return widgets.filter(w => w.type === type && (!test || test(w.s))).length
    }
    readonly property bool wantVisualizer: shown && (count("audio_visualizer") > 0 || count("media_player", s => s.audio_visualizer) > 0)
    readonly property bool wantGpu: shown && (count("boss") > 0 || count("boss_bar") > 0 || count("sysmon", s => String(s.stat).startsWith("gpu") || String(s.stat2).startsWith("gpu")) > 0)
    readonly property bool wantSys: shown && (count("sysmon") > 0 || count("boss") > 0 || count("boss_bar") > 0)
    readonly property bool wantWeather: shown && count("weather") > 0

    function setHidden(how) {
        // "show" itself cannot be passed: qs ipc reads it as its own command, so on / off
        hidden = how === "toggle" ? !hidden : (how === "hide" || how === "off")
        if (hidden) editing = false
    }
    function setEditing(on) {
        editing = on && enabled && widgets.length > 0
        if (editing) hidden = false
    }

    // after a restart of the shell: stay hidden while game mode or the film / focus mode is on
    Process {
        running: true
        command: ["sh", "-c", 'R="${XDG_RUNTIME_DIR:-/tmp}"; [ -e "$R/furry-rice-gamemode" ] && echo hide; grep -qxE "film|focus" "$R/furry-rice-mode" 2>/dev/null && echo hide; true']
        stdout: SplitParser { onRead: l => { if (l.trim() === "hide") root.hidden = true } }
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
        onLoaded: root.parse(text())
        onLoadFailed: root.widgets = []
    }

    // ── a small TOML reader: enough for this file (tables, strings, numbers, booleans, arrays) ──
    function value(raw) {
        const v = raw.trim()
        if (v.startsWith('"')) {
            try { return JSON.parse(v) } catch (e) { return v.slice(1, -1) }
        }
        if (v.startsWith("'")) return v.slice(1, -1)
        if (v === "true" || v === "false") return v === "true"
        if (v.startsWith("[")) {
            try { return JSON.parse(v.replace(/,\s*\]$/, "]")) } catch (e) { return [] }
        }
        const n = Number(v)
        return isNaN(n) ? v : n
    }
    function stripComment(line) {
        let q = false
        for (let i = 0; i < line.length; i++) {
            const ch = line[i]
            if (ch === "\\" && q) { i++; continue }
            if (ch === '"') q = !q
            else if (ch === "#" && !q) return line.slice(0, i)
        }
        return line
    }
    function headerKey(h) {
        // desktop_widgets.widget."id@DP-1".settings -> ["desktop_widgets","widget","id@DP-1","settings"]
        const out = []
        let cur = "", q = false
        for (const ch of h) {
            if (ch === '"') { q = !q; continue }
            if (ch === "." && !q) { out.push(cur.trim()); cur = ""; continue }
            cur += ch
        }
        out.push(cur.trim())
        return out
    }
    function parse(txt) {
        const tables = {}
        let sect = [], pending = ""
        for (let line of txt.split("\n")) {
            line = stripComment(line)
            if (pending) {
                pending += " " + line.trim()
                if (!line.includes("]")) continue
                line = pending; pending = ""
            }
            const t = line.trim()
            if (!t) continue
            const m = t.match(/^\[(.+)\]$/)
            if (m && !t.includes("=")) { sect = headerKey(m[1]); continue }
            const eq = t.indexOf("=")
            if (eq < 0) continue
            const k = t.slice(0, eq).trim().replace(/^"|"$/g, "")
            let v = t.slice(eq + 1).trim()
            if (v.startsWith("[") && !v.includes("]")) { pending = k + " = " + v; continue }
            const key = sect.join("\u0001")
            ;(tables[key] = tables[key] || {})[k] = value(v)
        }
        const top = tables["desktop_widgets"] || {}
        // the QML shell's own switch; `enabled` belongs to Noctalia and stays false (else it draws its cards on top)
        root.enabled = top.shell_enabled !== undefined ? top.shell_enabled !== false : top.enabled !== false
        const g = tables["desktop_widgets\u0001grid"] || {}
        root.grid = g.cell_size || 16
        const order = top.widget_order || []
        const list = []
        for (const id of order) {
            const w = tables["desktop_widgets\u0001widget\u0001" + id]
            if (!w || !w.type) continue
            list.push({
                id: id, type: w.type, output: w.output || "",
                cx: w.cx || 0, cy: w.cy || 0, w: w.box_width || 200, h: w.box_height || 120,
                pw: w.placement_width || 1920, ph: w.placement_height || 1080,
                s: tables["desktop_widgets\u0001widget\u0001" + id + "\u0001settings"] || {}
            })
        }
        root.widgets = list
        root.moved = ({})
    }

    // 🖱 the right-click menu on the desktop: { x, y, screen, id } (id: the widget clicked, or "") or null
    property var menu: null
    function openMenu(x, y, screen, id) { menu = { x: x, y: y, screen: screen, id: id || "" } }

    // ── edit mode: places being dragged, in screen pixels { x, y, w, h, sw, sh } ──
    property var moved: ({})

    function geoOf(w, screen) {
        const m = moved[w.id]
        if (m) return m
        const sw = screen ? screen.width : w.pw, sh = screen ? screen.height : w.ph
        return { x: Math.round(w.cx * sw / w.pw - w.w / 2), y: Math.round(w.cy * sh / w.ph - w.h / 2), w: w.w, h: w.h, sw: sw, sh: sh }
    }
    function place(id, g) {
        const m = Object.assign({}, moved)
        m[id] = g
        moved = m
    }
    function finishEdit(keep) {
        editing = false
        if (keep && Object.keys(moved).length) saveAll()
        else moved = ({})
    }

    // write the new places back: only the cx / cy / box_width / box_height lines change
    function saveAll() {
        const byId = {}
        for (const w of widgets) {
            const m = moved[w.id]
            if (!m) continue
            byId[["desktop_widgets", "widget", w.id].join("\u0001")] = {
                cx: (m.x + m.w / 2) * w.pw / m.sw, cy: (m.y + m.h / 2) * w.ph / m.sh, box_width: m.w, box_height: m.h
            }
        }
        const lines = file.text().split("\n")
        let vals = null
        for (let i = 0; i < lines.length; i++) {
            const m = lines[i].trim().match(/^\[(.+)\]$/)
            if (m) { vals = byId[headerKey(m[1]).join("\u0001")] || null; continue }
            if (!vals) continue
            const km = lines[i].match(/^(\s*)(cx|cy|box_width|box_height)(\s*=\s*).*$/)
            if (km) lines[i] = km[1] + km[2] + km[3] + Number(vals[km[2]]).toFixed(1)
        }
        const out = lines.join("\n")
        file.setText(out)
        parse(out)       // our own write does not come back as a file change
    }
}
