import QtQuick
import qs.services

// 🐾 an on/off switch
Rectangle {
    id: sw
    property bool on: false
    signal toggled(bool on)
    implicitWidth: 46; implicitHeight: 26
    radius: 13
    color: on ? Theme.primary : Theme.alpha(Theme.surfaceHigh, 0.9)
    border.width: 1; border.color: on ? Theme.primary : Theme.outline
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {
        width: 20; height: 20; radius: 10
        y: 3; x: sw.on ? sw.width - width - 3 : 3
        color: sw.on ? Theme.textOnPrimary : Theme.textDim
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled(!sw.on) }
}
