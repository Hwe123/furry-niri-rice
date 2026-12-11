import QtQuick
import qs.services

// ⚔ Terraria pixel-block slider 0..1 with icon on the left and value on the right
Item {
    id: s
    property real value: 0
    property string icon: ""
    property string valueText: ""
    signal moved(real v)
    signal iconClicked()
    implicitHeight: 38

    Text {
        id: ic
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: 28
        text: s.icon
        color: Theme.gold
        font { family: Theme.font; pixelSize: Theme.px(19) }
        style: Text.Outline; styleColor: Theme.pixelDark
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: s.iconClicked() }
    }
    Text {
        id: pct
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 54
        horizontalAlignment: Text.AlignRight
        text: s.valueText !== "" ? s.valueText : (Math.round(s.value * 100) + "%")
        color: Theme.goldBright
        font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold }
        style: Text.Outline; styleColor: Theme.pixelDark
    }
    Rectangle {
        id: track
        anchors { left: ic.right; right: pct.left; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: 12; radius: 0
        color: Theme.alpha("#0d1226", 0.95)
        border.width: 2; border.color: Theme.pixelDark
        Rectangle {
            x: 2; y: 2
            width: Math.max(0, Math.round((parent.width - 4) * Math.min(1, s.value)))
            height: parent.height - 4; radius: 0
            color: Theme.gold
            Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right } height: 2; color: Theme.goldBright }
        }
        Rectangle {
            x: Math.round(parent.width * Math.min(1, s.value)) - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 14; height: 18; radius: 0
            color: Theme.goldBright; border.width: 2; border.color: Theme.pixelDark
        }
        MouseArea {
            anchors.fill: parent; anchors.margins: -10
            cursorShape: Qt.PointingHandCursor
            function at(x) { return Math.max(0, Math.min(1, (x - 10) / track.width)) }
            onPressed: e => s.moved(at(e.x))
            onPositionChanged: e => { if (pressed) s.moved(at(e.x)) }
            onWheel: e => s.moved(Math.max(0, Math.min(1, s.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
}
