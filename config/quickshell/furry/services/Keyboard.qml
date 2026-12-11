pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 🌐 keyboard languages: switch, add any xkb layout (with variants), remove, the switching keys, key repeat.
// Everything lives in ~/.config/niri/cfg/keyboard.kdl: niri reloads it at once, updates never overwrite it.
Singleton {
    id: root

    readonly property string kbFile: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri/cfg/keyboard.kdl"
    readonly property var flags: ({
        "us": "🇺🇸", "gb": "🇬🇧", "ru": "🇷🇺", "ua": "🇺🇦", "by": "🇧🇾", "kz": "🇰🇿", "de": "🇩🇪", "fr": "🇫🇷",
        "es": "🇪🇸", "it": "🇮🇹", "pt": "🇵🇹", "br": "🇧🇷", "pl": "🇵🇱", "cz": "🇨🇿", "sk": "🇸🇰", "tr": "🇹🇷",
        "jp": "🇯🇵", "kr": "🇰🇷", "cn": "🇨🇳", "tw": "🇹🇼", "ara": "🇸🇦", "il": "🇮🇱", "gr": "🇬🇷", "se": "🇸🇪",
        "no": "🇳🇴", "fi": "🇫🇮", "dk": "🇩🇰", "nl": "🇳🇱", "be": "🇧🇪", "ch": "🇨🇭", "at": "🇦🇹", "hu": "🇭🇺",
        "ro": "🇷🇴", "bg": "🇧🇬", "rs": "🇷🇸", "hr": "🇭🇷", "si": "🇸🇮", "lt": "🇱🇹", "lv": "🇱🇻", "ee": "🇪🇪",
        "ge": "🇬🇪", "am": "🇦🇲", "az": "🇦🇿", "uz": "🇺🇿", "kg": "🇰🇬", "tj": "🇹🇯", "tm": "🇹🇲", "mn": "🇲🇳",
        "ir": "🇮🇷", "in": "🇮🇳", "pk": "🇵🇰", "th": "🇹🇭", "vn": "🇻🇳", "id": "🇮🇩", "ca": "🇨🇦", "latam": "🌎",
        "ie": "🇮🇪", "is": "🇮🇸", "md": "🇲🇩", "mk": "🇲🇰", "al": "🇦🇱", "ba": "🇧🇦", "me": "🇲🇪", "af": "🇦🇫",
        "eg": "🇪🇬", "ma": "🇲🇦", "dz": "🇩🇿", "et": "🇪🇹", "ke": "🇰🇪", "ng": "🇳🇬", "za": "🇿🇦", "au": "🇦🇺",
    })
    readonly property var switchKeys: [["alt-shift", "grp:alt_shift_toggle", "Alt+Shift"], ["ctrl-shift", "grp:ctrl_shift_toggle", "Ctrl+Shift"], ["caps", "grp:caps_toggle", "Caps Lock"]]
    readonly property var repeats: [["fast", 250, 45, "Быстрый", "250 мс · 45/с"], ["normal", 300, 30, "Обычный", "300 мс · 30/с"], ["slow", 500, 25, "Спокойный", "500 мс · 25/с, как в Windows"]]

    property string kb: ""
    property var all: []          // [{code, name}] every xkb layout and variant
    readonly property var names: { const m = {}; for (const l of all) m[l.code] = l.name; return m }

    readonly property var layouts: {
        const m = kb.match(/layout\s+"([^"]*)"/)
        const lays = m ? m[1].split(",") : ["us"]
        const v = kb.match(/variant\s+"([^"]*)"/)
        const vars = v ? v[1].split(",") : []
        return lays.map((l, i) => vars[i] ? l + ":" + vars[i] : l).filter(c => c && !c.startsWith(":"))
    }
    readonly property string switchKey: { const m = kb.match(/grp:(\w+)/); const k = switchKeys.find(s => m && s[1] === "grp:" + m[1]); return k ? k[0] : "alt-shift" }
    readonly property string switchLabel: (switchKeys.find(s => s[0] === switchKey) || ["", "", "Alt+Shift"])[2]
    readonly property string repeat: {
        const d = kb.match(/repeat-delay\s+(\d+)/), r = kb.match(/repeat-rate\s+(\d+)/)
        const k = repeats.find(x => d && r && x[1] === +d[1] && x[2] === +r[1])
        return k ? k[0] : ""
    }

    function flag(code) { return flags[code.split(":")[0]] || "🌐" }
    function nameOf(code) { return names[code] || code }

    FileView {
        id: file
        path: root.kbFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.kb = text()
        onLoadFailed: root.kb = ""
    }
    // /usr/share/X11/xkb/rules/evdev.lst: "! layout" and "! variant" sections (read once, when needed)
    function loadAll() { if (!all.length) lister.running = true }
    Process {
        id: lister
        command: ["cat", "/usr/share/X11/xkb/rules/evdev.lst"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                let sec = ""
                for (const line of text.split("\n")) {
                    if (line.startsWith("! ")) { sec = line.slice(2).trim(); continue }
                    const m = line.trim().match(/^(\S+)\s+(.*)$/)
                    if (!m) continue
                    if (sec === "layout") out.push({ code: m[1], name: m[2] })
                    else if (sec === "variant" && m[2].includes(":")) {
                        const i = m[2].indexOf(":")
                        out.push({ code: m[2].slice(0, i).trim() + ":" + m[1], name: m[2].slice(i + 1).trim() })
                    }
                }
                root.all = out.sort((a, b) => a.name.localeCompare(b.name))
            }
        }
    }

    function notify(t, b) { Quickshell.execDetached(["notify-send", "-a", "Furry Niri", "-i", Ui.icon, t, b || ""]) }
    function save(s) { kb = s; file.setText(s) }
    function base() {
        return kb || 'input {\n    keyboard {\n        xkb {\n            layout "us"\n            options "grp:alt_shift_toggle"\n        }\n    }\n}\n'
    }

    function writeLayouts(codes) {
        codes = codes.filter((c, i) => codes.indexOf(c) === i).slice(0, 4)
        const lays = codes.map(c => c.split(":")[0]).join(","), vars = codes.map(c => c.split(":")[1] || "")
        let s = base()
        if (/layout\s+"[^"]*"/.test(s)) s = s.replace(/layout\s+"[^"]*"/, 'layout "' + lays + '"')
        else if (/xkb\s*\{/.test(s)) s = s.replace(/(\n([ \t]*)xkb\s*\{)/, (m, a, ind) => a + "\n" + ind + '    layout "' + lays + '"')
        else s += '\ninput {\n    keyboard {\n        xkb {\n            layout "' + lays + '"\n        }\n    }\n}\n'
        s = s.replace(/\n[ \t]*variant\s+"[^"]*"/g, "")
        if (vars.some(v => v)) s = s.replace(/(\n([ \t]*)layout\s+"[^"]*")/, (m, a, ind) => a + "\n" + ind + 'variant "' + vars.join(",") + '"')
        save(s)
        return codes
    }

    function switchTo(i) { Quickshell.execDetached(["niri", "msg", "action", "switch-layout", String(i)]) }
    function next() { Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"]) }

    function add(code) {
        const cur = layouts
        if (cur.includes(code)) return switchTo(cur.indexOf(code))
        if (cur.length >= 4) return notify("Максимум 4 языка одновременно", "Сначала убери один")
        const now = writeLayouts(cur.concat([code]))
        notify("Язык добавлен: " + nameOf(code), "Переключение: " + switchLabel + " или 🌐")
        switchLater.idx = now.indexOf(code); switchLater.restart()
    }
    Timer { id: switchLater; property int idx: 0; interval: 600; onTriggered: root.switchTo(idx) }

    function remove(code) {
        const cur = layouts.filter(c => c !== code)
        if (!cur.length) return notify("Нельзя убрать последний язык")
        writeLayouts(cur)
        notify("Язык убран: " + nameOf(code))
    }

    // Alt+Shift is also a shortcut in IDEs and Studio apps: there it flips the language by accident.
    function setSwitchKey(name) {
        const k = switchKeys.find(x => x[0] === name)
        if (!k) return
        let s = base()
        if (/options\s+"[^"]*"/.test(s))
            // grp_led:* lights Scroll Lock on every switch (the OSD then says "Scroll Lock on"): never keep it
            s = s.replace(/options\s+"([^"]*)"/, (m, o) => 'options "' + o.split(",").filter(x => x && !x.startsWith("grp:") && !x.startsWith("grp_led:")).concat([k[1]]).join(",") + '"')
        else s = s.replace(/(\n([ \t]*)layout\s+"[^"]*")/, (m, a, ind) => a + "\n" + ind + 'options "' + k[1] + '"')
        save(s)
        notify("⌨ Язык переключается: " + k[2], name === "caps" ? "Caps Lock больше не пишет ЗАГЛАВНЫМИ (Shift+Caps — да)" : "")
    }

    function setRepeat(name) {
        const r = repeats.find(x => x[0] === name)
        if (!r) return
        let s = base()
        for (const [key, val] of [["repeat-delay", r[1]], ["repeat-rate", r[2]]]) {
            const re = new RegExp("\\b" + key + "\\s+\\d+")
            if (re.test(s)) s = s.replace(re, key + " " + val)
            else s = s.replace(/(\n([ \t]*)keyboard\s*\{)/, (m, a, ind) => a + "\n" + ind + "    " + key + " " + val)
        }
        save(s)
        notify("⌨ Повтор клавиш: " + r[3] + " — " + r[4])
    }
}
