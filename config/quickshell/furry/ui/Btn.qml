import QtQuick
import qs.services

// ⚔ Terraria square pixel-beveled icon button
Rectangle {
    id: btn
    property string icon: ""
    property string label: ""
    property bool on: false
    property bool danger: false
    property int size: 54
    signal clicked()
    implicitWidth: label ? Math.max(size, lab.implicitWidth) + 16 : size
    implicitHeight: label ? size + 26 : size
    color: "transparent"

    Rectangle {
        id: disc
        width: btn.size; height: btn.size; radius: 0
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property color base: btn.danger ? Theme.hpRed : Theme.gold
        color: btn.on ? base : Theme.alpha(mouse.containsMouse ? Theme.mix(Theme.slotBlue, base, 0.3) : Theme.slotBlue, 0.92)
        border.width: 2
        border.color: btn.on ? Theme.goldBright : (mouse.containsMouse ? base : Theme.pixelDark)
        scale: mouse.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: 80 } }
        Behavior on color { ColorAnimation { duration: 100 } }

        Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 } height: 2; color: btn.on ? Theme.goldBright : Theme.bevelLight }
        Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 } height: 2; color: btn.on ? Theme.goldDark : Theme.bevelShadow }

        Text {
            anchors.centerIn: parent
            text: btn.icon
            color: btn.on ? "#1a1004" : Theme.text
            font { family: Theme.font; pixelSize: Math.round(btn.size * 0.42) }
            style: btn.on ? Text.Normal : Text.Outline
            styleColor: Theme.pixelDark
        }
    }
    Text {
        id: lab
        visible: btn.label !== ""
        anchors { top: disc.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
        text: btn.label
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.px(12) }
    }
    MouseArea { id: mouse; anchors.fill: disc; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
}
