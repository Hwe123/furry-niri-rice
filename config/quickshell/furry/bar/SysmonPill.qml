import QtQuick
import qs.services
import qs.ui as UiKit

// ⚔ Terraria Life Heart (CPU) · Fire Potion (GPU) · Mana Star (RAM) hardware HUD on the top bar!
// Click = live Sysmon popup; right click = btop in Kitty.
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
        if (pill.active) return "#1a1004"
        if (t >= 84) return "#ff5252"
        if (t >= 72) return Theme.gold
        return Theme.text
    }

    UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "heart"; size: 16 }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: pill.cpuTemp > 0 ? (pill.cpuTemp + "°") : (pill.cpuUsage + "%")
        color: pill.cpuTemp > 0 ? pill.tempColor(pill.cpuTemp) : (pill.active ? "#1a1004" : Theme.text)
        font.weight: Font.Bold
    }

    UiKit.PixelIcon {
        visible: Sysmon.gpuReady
        anchors.verticalCenter: parent.verticalCenter
        name: "flame_potion"
        size: 16
    }
    BarText {
        visible: Sysmon.gpuReady
        anchors.verticalCenter: parent.verticalCenter
        text: pill.gpuTemp + "°"
        color: pill.tempColor(pill.gpuTemp)
        font.weight: Font.Bold
    }

    UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "mana_star"; size: 16 }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: pill.ramPct + "%"
        color: pill.active ? "#1a1004" : (pill.ramPct >= 90 ? "#ff5252" : "#9be7ff")
        font.weight: Font.Bold
    }
}
