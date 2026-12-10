import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.services

// laptop battery; hidden on a desktop. Click = power profile (power-saver → balanced → performance)
Pill {
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev && dev.isLaptopBattery
    // UPower gives 0..1 in new Quickshell and 0..100 in old: take both
    readonly property int pct: !dev ? 0 : Math.round(dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage)
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)
    readonly property bool low: !charging && pct <= 15
    visible: present
    active: low

    onClicked: Quickshell.execDetached(["noctalia", "msg", "power-cycle"])

    BarText {
        accent: !low
        color: low ? Theme.textOnPrimary : Theme.primary
        font.pixelSize: Theme.fontSize + 3
        text: charging ? "󰂄"
            : ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"][Math.min(10, Math.floor(pct / 10))]
    }
    BarText { text: pct + "%"; color: low ? Theme.textOnPrimary : Theme.text }
}
