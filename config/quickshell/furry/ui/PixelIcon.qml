import QtQuick
import qs.services

// ⚔ Crisp nearest-neighbor Terraria pixel-art sprite (zero blurry filtering)
Image {
    id: img
    property string name: ""
    property int size: 18
    source: name ? Theme.sprite(name) : ""
    width: size
    height: size
    sourceSize.width: size * 2
    sourceSize.height: size * 2
    fillMode: Image.PreserveAspectFit
    smooth: false
    mipmap: false
    asynchronous: false
}
