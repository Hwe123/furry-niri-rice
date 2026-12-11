import QtQuick
import qs.services
import qs.ui

// ⚔ Crisp pixel-art Terraria banner text, framed by two pixel swords
Item {
    id: root
    property var s: ({})
    readonly property int icon: root.height >= 64 ? 32 : 16
    Row {
        anchors.centerIn: parent
        spacing: 6
        PixelIcon { name: "swords"; size: root.icon; anchors.verticalCenter: parent.verticalCenter }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - 2 * (root.icon + 6))
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: Theme.plain(root.s.title || root.s.text) || "TERRARIA v4.2"
            color: Theme.goldBright
            font { family: Theme.fontPixel; pixelSize: Math.min(14, root.height * 0.48); weight: Font.Bold; letterSpacing: 1 }
            style: Text.Outline
            styleColor: Theme.pixelDark
            renderType: Text.NativeRendering
        }
        PixelIcon { name: "swords"; size: root.icon; anchors.verticalCenter: parent.verticalCenter }
    }
}
