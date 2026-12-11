import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 volume slider; the icon mutes, the wheel changes it
Item {
    id: root
    property var s: ({})
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Text {
            Layout.fillWidth: true
            visible: root.s.show_device !== false && Audio.ready
            text: Audio.ready ? (Audio.sink.description || Audio.sink.nickname || Audio.sink.name) : ""
            elide: Text.ElideRight
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
        Slider {
            Layout.fillWidth: true
            Layout.fillHeight: true
            icon: Audio.icon
            value: Audio.volume
            onMoved: v => Audio.setVolume(v)
            onIconClicked: Audio.toggleMute()
        }
    }
}
