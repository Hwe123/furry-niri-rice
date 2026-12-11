import QtQuick
import qs.services

// 🐾 a line of text (the "🐾 F U R R Y · R I C E 🐾" banner)
Item {
    id: root
    property var s: ({})
    Text {
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: Theme.paw(root.s.title || root.s.text) || "󰏩"
        color: Theme.primary
        font { family: Theme.font; pixelSize: Math.min(20, root.height * 0.8); weight: Font.Bold; letterSpacing: 1 }
        style: root.s.shadow ? Text.Raised : Text.Normal
        styleColor: Theme.alpha("#000000", 0.5)
    }
}
