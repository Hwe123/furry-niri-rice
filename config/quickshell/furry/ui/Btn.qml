import QtQuick
import qs.services

// 🐾 round glass button: an icon (Nerd Font glyph or emoji) and an optional label under it
Rectangle {
    id: btn
    property string icon: ""
    property string label: ""
    property bool on: false
    property bool danger: false
    property int size: 56
    signal clicked()
    implicitWidth: label ? Math.max(size, lab.implicitWidth) + 16 : size
    implicitHeight: label ? size + 26 : size
    color: "transparent"

    Rectangle {
        id: disc
        width: btn.size; height: btn.size; radius: btn.size / 2
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property color base: btn.danger ? Theme.danger : Theme.primary
        color: btn.on ? base : Theme.alpha(mouse.containsMouse ? base : Theme.surfaceHigh, mouse.containsMouse ? 0.3 : 0.75)
        border.width: 1
        border.color: btn.on || mouse.containsMouse ? base : Theme.outline
        scale: mouse.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: btn.icon
            color: btn.on ? Theme.onPrimary : Theme.onSurface
            font { family: Theme.font; pixelSize: btn.size * 0.42 }
        }
    }
    Text {
        id: lab
        visible: btn.label !== ""
        anchors { top: disc.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
        text: btn.label
        color: Theme.onSurfaceVariant
        font { family: Theme.font; pixelSize: 12 }
    }
    MouseArea { id: mouse; anchors.fill: disc; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
}
