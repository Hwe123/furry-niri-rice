import QtQuick
import Quickshell
import qs.services

// clock in the middle: click = calendar with seconds, right click = control center (notifications)
Pill {
    SystemClock { id: clock; precision: SystemClock.Seconds }
    onClicked: Ui.toggle("calendar")
    onRightClicked: Ui.toggle("control")

    BarText { text: "󰏩"; accent: true; font.pixelSize: Theme.fontSize + 2 }
    BarText { text: Qt.formatDateTime(clock.date, "HH:mm") ; font.pixelSize: Theme.fontSize + 2; font.weight: Font.Bold }
    BarText { text: clock.date.toLocaleString(Qt.locale(), "ddd d MMM"); color: Theme.textDim }
}
