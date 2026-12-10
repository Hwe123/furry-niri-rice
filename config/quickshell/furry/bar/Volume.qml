import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services

// speaker: wheel = louder / quieter, click = mute, right click = Noctalia control center
Pill {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink && sink.audio
    readonly property int pct: ready ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: ready && sink.audio.muted
    visible: ready

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    onClicked: if (ready) sink.audio.muted = !sink.audio.muted
    onRightClicked: Quickshell.execDetached(["noctalia", "msg", "panel-toggle", "control-center"])
    onWheel: down => { if (ready) sink.audio.volume = Math.max(0, Math.min(1.5, sink.audio.volume + (down ? -0.05 : 0.05))) }

    BarText {
        accent: true
        text: muted ? "󰝟" : pct > 66 ? "󰕾" : pct > 33 ? "󰖀" : "󰕿"
        font.pixelSize: Theme.fontSize + 3
    }
    BarText { text: muted ? "выкл" : pct + "%" }
}
