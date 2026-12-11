pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// 🐾 sound bars from cava, only while a visualizer is on screen and music is playing (saves CPU).
Singleton {
    id: root

    readonly property int bars: 36
    property var values: []
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool active: Desk.wantVisualizer && playing

    onActiveChanged: if (!active) values = []

    Process {
        running: root.active
        command: ["sh", "-c", `printf '[general]\\nbars = ${root.bars}\\nframerate = 40\\n[input]\\nmethod = pipewire\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 100\\nbar_delimiter = 59\\nframe_delimiter = 10\\n[smoothing]\\nnoise_reduction = 70\\n' > "\${XDG_RUNTIME_DIR:-/tmp}/furry-cava.conf"; exec cava -p "\${XDG_RUNTIME_DIR:-/tmp}/furry-cava.conf"`]
        stdout: SplitParser {
            onRead: l => root.values = l.split(";").filter(x => x !== "").map(x => Number(x) / 100)
        }
    }
}
