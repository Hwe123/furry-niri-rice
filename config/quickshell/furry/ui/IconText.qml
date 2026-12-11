import QtQuick
import qs.services

// ⚔ a pixel icon + text (headers, notes, button captions). The text takes the width that is left,
// so elide / wrap work when the item gets a width (Layout.fillWidth, anchors…).
Item {
    id: it
    property string icon: ""
    property alias text: label.text
    property alias color: label.color
    property alias font: label.font
    property alias style: label.style
    property alias styleColor: label.styleColor
    property alias textFormat: label.textFormat
    property alias elide: label.elide
    property alias wrapMode: label.wrapMode
    property alias maximumLineCount: label.maximumLineCount
    property alias horizontalAlignment: label.horizontalAlignment
    property alias renderType: label.renderType
    property alias label: label
    property int iconSize: label.font.pixelSize >= 19 ? 32 : 16   // 16 px art stays crisp only at 16 / 32
    property int spacing: Math.max(6, Math.round(label.font.pixelSize * 0.6))
    readonly property int iconSpace: icon !== "" ? iconSize + spacing : 0
    implicitWidth: iconSpace + label.implicitWidth
    implicitHeight: Math.max(icon !== "" ? iconSize : 0, label.implicitHeight)
    PixelIcon {
        visible: it.icon !== ""
        name: it.icon
        size: it.iconSize
        anchors.verticalCenter: parent.verticalCenter
        x: it.label.horizontalAlignment === Text.AlignHCenter ? Math.max(0, (it.width - it.implicitWidth) / 2) : 0
    }
    Text {
        id: label
        x: it.iconSpace
        width: Math.max(0, it.width - it.iconSpace)
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text
        font.family: Theme.font
    }
}
