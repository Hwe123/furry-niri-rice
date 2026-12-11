import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.services

// tray icons (Telegram, Steam, Discord…): click = open, right click = its menu (TrayMenu), middle = second action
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
            implicitSize: pixel ? 16 : 18
            // our pixel icon for a known program, its own icon otherwise
            readonly property string pixel: Theme.appSprite(modelData.id + " " + modelData.title)
            source: pixel ? Theme.sprite(pixel) : modelData.icon
            Binding { target: icon.backer; property: "smooth"; value: !icon.pixel }   // crisp pixels

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => {
                    const item = icon.modelData
                    if (e.button === Qt.MiddleButton) item.secondaryActivate()
                    else if ((e.button === Qt.RightButton || item.onlyMenu) && item.hasMenu) {
                        const p = icon.mapToItem(null, icon.width / 2, 0)
                        Ui.trayMenu(item, p.x)
                    } else item.activate()
                }
            }
        }
    }
}
