import QtQuick
import qs.services

// 🐾 compact hardware pill on the bar: CPU temp, GPU temp, RAM %.
// Click = live Sysmon popup with graphs; right click = btop in Kitty.
Pill {
    id: pill
    active: Ui.open === "sysmon"
    onClicked: Ui.toggle("sysmon")
    onRightClicked: Ui.run(["kitty", "-e", "btop"])

    readonly property int cpuTemp: Math.round(Sysmon.now.cpu_temp || 0)
    readonly property int cpuUsage: Math.round(Sysmon.now.cpu_usage || 0)
    readonly property int gpuTemp: Math.round(Sysmon.now.gpu_temp || 0)
    readonly property int ramPct: Math.round(Sysmon.now.ram_pct || 0)

    function tempColor(t) {
        if (pill.active) return Theme.textOnPrimary
        if (t >= 84) return Theme.danger
        if (t >= 72) return Theme.tertiary
        return Theme.text
    }
    readonly property color icColor: pill.active ? Theme.textOnPrimary : Theme.primary

    BarText { text: "󰻠"; color: pill.icColor; font.pixelSize: Theme.fontSize + 1 }
    BarText {
        text: pill.cpuTemp > 0 ? (pill.cpuTemp + "°") : (pill.cpuUsage + "%")
        color: pill.cpuTemp > 0 ? pill.tempColor(pill.cpuTemp) : (pill.active ? Theme.textOnPrimary : Theme.text)
    }
    BarText {
        visible: Sysmon.gpuReady
        text: "·"
        color: pill.active ? Theme.alpha(Theme.textOnPrimary, 0.5) : Theme.textDim
    }
    BarText { visible: Sysmon.gpuReady; text: "󰢮"; color: pill.icColor; font.pixelSize: Theme.fontSize + 1 }
    BarText {
        visible: Sysmon.gpuReady
        text: pill.gpuTemp + "°"
        color: pill.tempColor(pill.gpuTemp)
    }
    BarText {
        text: "·"
        color: pill.active ? Theme.alpha(Theme.textOnPrimary, 0.5) : Theme.textDim
    }
    BarText { text: "󰍛"; color: pill.icColor; font.pixelSize: Theme.fontSize + 1 }
    BarText {
        text: pill.ramPct + "%"
        color: pill.active ? Theme.textOnPrimary : (pill.ramPct >= 90 ? Theme.danger : Theme.text)
    }
}
