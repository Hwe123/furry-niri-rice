import QtQuick
import qs.services

// ⚔ Terraria pixel-beveled wide button
Rectangle {
    id: pill
    property string text: ""
    property string icon: ""        // a pixel sprite before the text
    property bool accent: false
    property bool danger: false
    property bool small: false
    signal clicked()
    readonly property color base: danger ? Theme.hpRed : Theme.gold
    implicitWidth: row.implicitWidth + (small ? 22 : 30)
    implicitHeight: small ? 30 : 38
    radius: 0
    opacity: enabled ? 1 : 0.45
    color: accent ? (ma.containsMouse ? Qt.lighter(base, 1.12) : base)
                  : Theme.alpha(ma.containsMouse ? Theme.mix(Theme.slotBlue, base, 0.28) : Theme.slotBlue, 0.92)
    border.width: 2
    border.color: accent ? Theme.goldBright : (ma.containsMouse ? base : Theme.pixelDark)
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 80 } }
    Behavior on color { ColorAnimation { duration: 100 } }

    Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 } height: 2; color: pill.accent ? Theme.goldBright : Theme.bevelLight }
    Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 } height: 2; color: pill.accent ? Theme.goldDark : Theme.bevelShadow }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        PixelIcon { visible: pill.icon !== ""; name: pill.icon; size: 16; anchors.verticalCenter: parent.verticalCenter }
    Text {
        id: t
        anchors.verticalCenter: parent.verticalCenter
        text: pill.text
        color: pill.accent ? "#1a1004" : Theme.text
        font { family: Theme.font; pixelSize: pill.small ? 12 : 14; weight: Font.Bold }
        style: pill.accent ? Text.Normal : Text.Outline
        styleColor: Theme.pixelDark
    }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
}
