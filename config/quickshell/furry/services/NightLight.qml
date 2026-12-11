pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 warm night light backed by Noctalia's native Wayland gamma control.
// Keeps Control.qml, Modes.qml and the bar pill in sync with real Noctalia state.
Singleton {
    id: root

    property bool enabled: false
    property bool forced: false
    readonly property bool active: enabled || forced
    property int temp: 4000
    readonly property int minTemp: 2500
    readonly property int maxTemp: 5500

    function refresh() {
        if (!queryProc.running) queryProc.running = true
    }

    function toggle() {
        forced = !active
        if (!forced) enabled = false
        Quickshell.execDetached(["noctalia", "msg", "nightlight-force-toggle"])
        syncLater.restart()
    }

    function set(on) {
        if (active === on) return
        if (on) {
            forced = true
            Quickshell.execDetached(["noctalia", "msg", "nightlight-force-toggle"])
        } else {
            forced = false
            enabled = false
            Quickshell.execDetached(["sh", "-c", "noctalia msg nightlight-disable >/dev/null 2>&1; noctalia msg config-get nightlight 2>/dev/null | grep -q 'force = true' && noctalia msg nightlight-force-toggle >/dev/null 2>&1; true"])
        }
        syncLater.restart()
    }

    function setTemp(k) {
        const clamped = Math.max(minTemp, Math.min(maxTemp, Math.round(k / 100) * 100))
        temp = clamped
        if (!active) set(true)
        applyTempTimer.restart()
    }

    function resetTemp() {
        temp = 4000
        Quickshell.execDetached(["noctalia", "msg", "nightlight-temperature-clear"])
        syncLater.restart()
    }

    Timer {
        id: applyTempTimer
        interval: 80
        onTriggered: Quickshell.execDetached(["noctalia", "msg", "nightlight-temperature-set", String(root.temp)])
    }

    Timer {
        id: syncLater
        interval: 220
        onTriggered: root.refresh()
    }

    Process {
        id: queryProc
        running: true
        command: ["noctalia", "msg", "config-get", "nightlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                let en = root.enabled, fc = root.forced, tn = root.temp
                for (const raw of text.split("\n")) {
                    const line = raw.trim()
                    if (line.startsWith("enabled =")) en = line.split("=")[1].trim() === "true"
                    else if (line.startsWith("force =")) fc = line.split("=")[1].trim() === "true"
                    else if (line.startsWith("temperature_night =")) {
                        const v = parseInt(line.split("=")[1].trim(), 10)
                        if (!isNaN(v) && v >= 1500 && v <= 6500) tn = v
                    }
                }
                root.enabled = en
                root.forced = fc
                root.temp = tn
            }
        }
    }
}
