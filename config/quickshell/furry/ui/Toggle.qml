import QtQuick
import qs.services

// ⚔ Terraria pixel toggle switch
Rectangle {
    id: sw
    property bool on: false
    signal toggled(bool on)
    implicitWidth: 46; implicitHeight: 24
    radius: 0
    color: on ? Theme.emerald : Theme.alpha(Theme.slotBlue, 0.95)
    border.width: 2; border.color: on ? Theme.goldBright : Theme.pixelDark
    Behavior on color { ColorAnimation { duration: 120 } }
    Rectangle {
        width: 16; height: 16; radius: 0
        y: 4; x: sw.on ? sw.width - width - 4 : 4
        color: sw.on ? Theme.goldBright : Theme.textDim
        border.width: 1; border.color: Theme.pixelDark
        Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled(!sw.on) }
}
