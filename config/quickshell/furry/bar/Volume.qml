import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.ui as UiKit

// ⚔ Terraria Magical Harp volume control: wheel = louder / quieter, click = mute, right click = Control Center
Pill {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink && sink.audio
    readonly property int pct: ready ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: ready && sink.audio.muted
    visible: ready

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    onClicked: if (ready) sink.audio.muted = !sink.audio.muted
    onRightClicked: Ui.toggle("control")
    onWheel: down => { if (ready) sink.audio.volume = Math.max(0, Math.min(1.5, sink.audio.volume + (down ? -0.05 : 0.05))) }

    UiKit.PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.muted ? "harp_muted" : "harp"
        size: 18
    }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.muted ? "выкл" : root.pct + "%"
        color: root.muted ? "#ff7b8a" : Theme.text
    }
}
