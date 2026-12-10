import QtQuick
import qs.services

// workspaces of this monitor: the active one is a long glowing pill, others dots (brighter when they have windows)
Pill {
    id: ws
    required property string output
    onWheel: down => Niri.scrollWorkspace(down)

    Repeater {
        model: Niri.workspacesOn(ws.output)
        delegate: Rectangle {
            required property var modelData
            readonly property bool busy: Niri.windowCount(modelData.id) > 0
            anchors.verticalCenter: parent.verticalCenter
            height: 10
            width: modelData.is_active ? 30 : 10
            radius: 5
            color: modelData.is_urgent ? Theme.danger
                 : modelData.is_active ? Theme.primary
                 : Theme.alpha(Theme.onSurface, busy ? 0.75 : 0.28)
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 160 } }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWorkspace(parent.modelData)
            }
        }
    }
}
