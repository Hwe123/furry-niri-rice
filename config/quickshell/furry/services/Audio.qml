pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// 🐾 speakers and microphone (PipeWire)
Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool ready: !!(sink && sink.ready && sink.audio)
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool micMuted: (source && source.ready && source.audio) ? source.audio.muted : false

    PwObjectTracker { objects: [root.sink, root.source] }

    function setVolume(v) { if (ready) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)) } }
    function step(d) { setVolume(Math.round((volume + d) * 100) / 100) }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted }
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted }
    readonly property string icon: muted || volume <= 0 ? "harp_muted" : volume < 0.34 ? "harp" : volume < 0.67 ? "harp" : "harp"
}
