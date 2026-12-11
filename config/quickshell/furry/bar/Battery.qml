import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.services
import qs.ui as UiKit

// ⚔ Terraria Life Fruit Golden Heart battery indicator (hidden on desktop)
Pill {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev && dev.isLaptopBattery
    readonly property int pct: !dev ? 0 : Math.round(dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage)
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)
    readonly property bool low: !charging && pct <= 15
    visible: present
    active: low

    onClicked: Quickshell.execDetached(["noctalia", "msg", "power-cycle"])

    UiKit.PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.low ? "heart" : "heart_gold"
        size: 16
    }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: (root.charging ? "+" : "") + root.pct + "%"
        color: root.low ? "#1a1004" : Theme.goldBright
    }
}
