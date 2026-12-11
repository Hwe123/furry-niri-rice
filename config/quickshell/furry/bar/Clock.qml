import QtQuick
import Quickshell
import qs.services
import qs.ui as UiKit

// ⚔ Terraria Day/Night Watch: pixel Sun by day, pixel Moon by night.
// Click = calendar, right click = Control Center.
Pill {
    id: root
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property int hour: clock.date ? clock.date.getHours() : 12
    readonly property bool isNight: hour >= 20 || hour < 6

    onClicked: Ui.toggle("calendar")
    onRightClicked: Ui.toggle("control")

    UiKit.PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.isNight ? "moon" : "sun"
        size: 18
    }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        // Press Start 2P at a multiple of 8 px: crisp digits (bold Pixelify drew 2 like 8)
        font.family: Theme.fontPixel
        font.pixelSize: 16   // crisp: a multiple of 8
        font.weight: Font.Normal
        color: Theme.goldBright
    }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: clock.date.toLocaleString(Qt.locale(), "ddd d MMM")
        color: Theme.textDim
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize + 1
    }
}
