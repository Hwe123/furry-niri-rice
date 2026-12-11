import QtQuick
import qs.services

// a wallpaper-tinted capsule on the bar; click / right click / wheel go to the parent's handlers
Rectangle {
    id: pill
    property alias hovered: mouse.containsMouse
    property bool active: false
    signal clicked()
    signal rightClicked()
    signal wheel(bool down)
    default property alias content: row.data

    implicitHeight: Theme.barHeight - 10
    implicitWidth: row.implicitWidth + 20
    radius: height / 2
    color: active ? Theme.alpha(Theme.primary, 0.85)
                  : Theme.alpha(hovered ? Theme.primary : Theme.surfaceHigh, hovered ? 0.30 : Theme.pillOpacity)
    border.width: 1
    border.color: active ? Theme.primary : Theme.alpha(Theme.outline, 0.9)
    Behavior on color { ColorAnimation { duration: 160 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
    }

    // under the content: a button inside the capsule (a tray icon) gets its own clicks first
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
