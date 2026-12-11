import QtQuick
import qs.services

// ⚔ Crisp pixel-art Terraria banner text
Item {
    id: root
    property var s: ({})
    Text {
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: Theme.paw(root.s.title || root.s.text) || "⚔ TERRARIA v4.0 ⚔"
        color: Theme.goldBright
        font { family: Theme.fontPixel; pixelSize: Math.min(15, root.height * 0.48); weight: Font.Bold; letterSpacing: 1 }
        style: Text.Outline
        styleColor: Theme.pixelDark
        renderType: Text.NativeRendering
    }
}
