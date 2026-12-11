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
        font.pixelSize: Theme.fontSize + 2
        font.weight: Font.Bold
        color: Theme.goldBright
    }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: clock.date.toLocaleString(Qt.locale(), "ddd d MMM")
        color: Theme.textDim
        font.pixelSize: Theme.fontSize - 1
    }
}
