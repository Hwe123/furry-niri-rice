import QtQuick
import qs.services

Text {
    property bool accent: false
    color: accent ? Theme.primary : Theme.onSurface
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    elide: Text.ElideRight
}
