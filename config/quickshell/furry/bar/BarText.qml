import QtQuick
import qs.services

// ⚔ Crisp pixel-art text on the Terraria bar (with classic Terraria dark drop shadow)
Text {
    property bool accent: false
    color: accent ? Theme.gold : Theme.text
    font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.Medium }
    style: Text.Outline
    styleColor: Theme.pixelDark
    elide: Text.ElideRight
    renderType: Text.NativeRendering
}
