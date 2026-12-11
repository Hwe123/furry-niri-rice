import QtQuick
import qs.services

// 🐾 glass slider 0..1 with an icon on the left and percent on the right; wheel works too
Item {
    id: s
    property real value: 0
    property string icon: ""
    property string valueText: ""
    signal moved(real v)
    signal iconClicked()
    implicitHeight: 40

    Text {
        id: ic
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: 30
        text: s.icon
        color: Theme.primary
        font { family: Theme.font; pixelSize: 20 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: s.iconClicked() }
    }
    Text {
        id: pct
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 52
        horizontalAlignment: Text.AlignRight
        text: s.valueText !== "" ? s.valueText : (Math.round(s.value * 100) + "%")
        color: Theme.textDim
        font { family: Theme.font; pixelSize: 13 }
    }
    Rectangle {
        id: track
        anchors { left: ic.right; right: pct.left; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: 10; radius: 5
        color: Theme.alpha(Theme.surfaceHigh, 0.9)
        Rectangle {
            width: Math.max(height, parent.width * Math.min(1, s.value)); height: parent.height; radius: 5
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.primary }
                GradientStop { position: 1; color: Theme.secondary }
            }
        }
        Rectangle {
            x: parent.width * Math.min(1, s.value) - width / 2; anchors.verticalCenter: parent.verticalCenter
            width: 18; height: 18; radius: 9
            color: Theme.text; border.width: 3; border.color: Theme.primary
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
