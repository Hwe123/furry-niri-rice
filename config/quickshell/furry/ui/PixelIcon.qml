import QtQuick
import qs.services

// ⚔ Crisp nearest-neighbor Terraria pixel-art sprite (zero blurry filtering).
// An Item around the Image, so layouts see exactly size × size (an Image reports its 2x sourceSize).
Item {
    id: icon
    property string name: ""
    property int size: 18
    width: size
    height: size
    implicitWidth: size
    implicitHeight: size
    Image {
        anchors.fill: parent
        source: icon.name ? Theme.sprite(icon.name) : ""
        sourceSize.width: icon.size * 2
        sourceSize.height: icon.size * 2
        fillMode: Image.PreserveAspectFit
        smooth: false
        mipmap: false
        asynchronous: false
    }
}
