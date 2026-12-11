import QtQuick

// 🐾 a picture on the desktop (the paw crest)
Item {
    id: root
    property var s: ({})
    Image {
        anchors.fill: parent
        source: root.s.image_path ? "file://" + root.s.image_path : ""
        fillMode: Image.PreserveAspectFit
        opacity: root.s.opacity ?? 1
        asynchronous: true
        smooth: true
        mipmap: true
    }
}
