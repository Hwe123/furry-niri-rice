import QtQuick
import qs.services

// ⚔ Terraria Inventory Slot / HUD Pill: crisp pixel borders, inner bevel, golden highlight on hover/active
Rectangle {
    id: pill
    property alias hovered: mouse.containsMouse
    property bool active: false
    signal clicked()
    signal rightClicked()
    signal wheel(bool down)
    default property alias content: row.data

    implicitHeight: Theme.barHeight - 10
    implicitWidth: row.implicitWidth + 16
    radius: 0
    color: active ? Theme.alpha(Theme.gold, 0.92)
                  : Theme.alpha(hovered ? Theme.mix(Theme.slotBlue, Theme.gold, 0.28) : Theme.slotBlue, hovered ? 0.96 : Theme.pillOpacity)
    border.width: 2
    border.color: active ? Theme.goldBright : (hovered ? Theme.gold : Theme.pixelDark)
    Behavior on color { ColorAnimation { duration: 110 } }

    // Top + left inner pixel highlight bevel
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 }
        height: 2
        color: pill.active ? Theme.goldBright : Theme.bevelLight
    }
    Rectangle {
        anchors { top: parent.top; left: parent.left; bottom: parent.bottom; margins: 2 }
        width: 2
        color: pill.active ? Theme.goldBright : Theme.bevelLight
    }
    // Bottom + right inner pixel shadow bevel
    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 }
        height: 2
        color: pill.active ? Theme.goldDark : Theme.bevelShadow
    }
    Rectangle {
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom; margins: 2 }
        width: 2
        color: pill.active ? Theme.goldDark : Theme.bevelShadow
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    // under the content: a button inside the slot (e.g. tray icon) gets its own clicks first
    MouseArea {
        id: mouse
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => e.button === Qt.RightButton ? pill.rightClicked() : pill.clicked()
        onWheel: e => pill.wheel(e.angleDelta.y < 0)
    }
}
