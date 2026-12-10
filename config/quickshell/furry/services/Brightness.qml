pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 screen brightness (laptops): brightnessctl, so it works without root
Singleton {
    id: root
    property bool available: false
    property real value: 0          // 0..1
    signal changedByUser()

    function refresh() { reader.running = true }
    function set(v) {
        v = Math.max(0.01, Math.min(1, v)); value = v
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"])
        changedByUser()
    }
    function step(d) { set(Math.round((value + d) * 100) / 100) }

    Component.onCompleted: refresh()
    Process {
        id: reader
        command: ["sh", "-c", "ls /sys/class/backlight | grep -q . && brightnessctl -m info"]
        stdout: SplitParser {
            onRead: l => {
                const p = l.split(",")       // device,class,current,percent%,max
                if (p.length >= 4) { root.available = true; root.value = parseInt(p[3]) / 100 }
            }
        }
    }
}
