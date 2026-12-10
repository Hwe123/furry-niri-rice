import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.services

// tray icons (Telegram, Steam, Discord…): click = open, right click = its menu
Pill {
    id: tray
    required property var barWindow
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items
        delegate: IconImage {
            id: icon
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 18
            source: modelData.icon

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => {
                    const item = icon.modelData
                    if (e.button === Qt.MiddleButton) item.secondaryActivate()
                    else if (e.button === Qt.RightButton || item.onlyMenu) {
                        const p = icon.mapToItem(null, 0, icon.height + 8)
                        item.display(tray.barWindow, p.x, p.y)
                    } else item.activate()
                }
            }
        }
    }
}
