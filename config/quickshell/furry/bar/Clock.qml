import QtQuick
import Quickshell
import qs.services

// clock in the middle; right click = Noctalia control center (calendar, notifications)
Pill {
    SystemClock { id: clock; precision: SystemClock.Seconds }
    onClicked: Ui.toggle("control")

    BarText { text: "🐾"; accent: true }
    BarText { text: Qt.formatDateTime(clock.date, "HH:mm") ; font.pixelSize: Theme.fontSize + 2; font.weight: Font.Bold }
    BarText { text: clock.date.toLocaleString(Qt.locale(), "ddd d MMM"); color: Theme.onSurfaceVariant }
}
