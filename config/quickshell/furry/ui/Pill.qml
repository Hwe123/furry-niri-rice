import QtQuick
import qs.services

// 🐾 a wide glass button with text (and an optional glyph): Update Center, menus, dialogs
Rectangle {
    id: pill
    property string text: ""
    property bool accent: false
    property bool danger: false
    property bool small: false
    signal clicked()
    readonly property color base: danger ? Theme.danger : Theme.primary
    implicitWidth: t.implicitWidth + (small ? 22 : 32)
    implicitHeight: small ? 30 : 40
    radius: height / 2
    opacity: enabled ? 1 : 0.4
    color: accent ? (ma.containsMouse ? Qt.lighter(base, 1.12) : base)
                  : Theme.alpha(ma.containsMouse ? base : Theme.surfaceHigh, ma.containsMouse ? 0.3 : 0.8)
    border.width: 1
    border.color: accent || ma.containsMouse ? base : Theme.outline
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Behavior on color { ColorAnimation { duration: 120 } }
    Text {
        id: t
        anchors.centerIn: parent
        text: pill.text
        color: pill.accent ? Theme.textOnPrimary : Theme.text
        font { family: Theme.font; pixelSize: pill.small ? 12 : 13; weight: Font.DemiBold }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
}
