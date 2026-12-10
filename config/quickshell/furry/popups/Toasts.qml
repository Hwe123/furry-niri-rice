import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// 🐾 notification pop-ups, top right under the bar
PanelWindow {
    id: toasts
    screen: Ui.focusedScreen
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + Theme.barMargin * 3; right: Theme.barMargin * 2 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 380
    implicitHeight: Math.max(1, col.implicitHeight)
    visible: Notifs.popups.length > 0 && Ui.open === ""
    color: "transparent"
    WlrLayershell.namespace: "furry-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Column {
        id: col
        width: parent.width
        spacing: 8
        Repeater {
            model: Notifs.popups
            delegate: NotifCard {
                required property var modelData
                width: col.width
                notif: modelData
                popup: true
                onDone: Notifs.hidePopup(modelData)
            }
        }
    }
}
