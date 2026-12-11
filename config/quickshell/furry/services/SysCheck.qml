pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 🩺 System Check service: runs the native Rust diagnostic engine (furry-rice-rs system-check --json)
// and feeds structured sections and counts into SysCheckPanel.qml.
Singleton {
    id: root

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/furry-rice-rs"
    property bool running: proc.running
    property bool quick: true
    property int okCount: 0
    property int warnCount: 0
    property int badCount: 0
    property var items: []          // [{ section, level: "ok"|"warn"|"bad", message }]
    property string lastRun: ""
    property string rawText: ""

    function runCheck(isQuick) {
        if (proc.running) return
        quick = isQuick !== undefined ? isQuick : quick
        const args = [bin, "system-check", "--json"]
        if (quick) args.push("--quick")
        proc.command = args
        proc.running = true
    }

    function copyReport() {
        if (!items.length) return
        const lines = items.map(x => {
            const tag = x.level === "ok" ? "[OK]  " : (x.level === "warn" ? "[WARN]" : "[BAD] ")
            return tag + " " + x.section + ": " + x.message
        })
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | wl-copy", "sh", lines.join("\n")])
        Quickshell.execDetached(["notify-send", "-a", "Furry Rice", "-i", Ui.icon, "-t", "2000", "󰗶 Отчёт скопирован", "В буфере обмена"])
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                root.rawText = text
                try {
                    const data = JSON.parse(text)
                    root.items = data.items || []
                    root.okCount = data.ok || 0
                    root.warnCount = data.warn || 0
                    root.badCount = data.bad || 0
                    root.lastRun = Qt.formatDateTime(new Date(), "HH:mm:ss")
                } catch (e) {
                    root.items = [{ section: "Диагностика", level: "bad", message: "Ошибка чтения JSON: " + String(e) }]
                    root.okCount = 0; root.warnCount = 0; root.badCount = 1
                }
            }
        }
    }
}
