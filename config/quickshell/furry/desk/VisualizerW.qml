import QtQuick
import qs.services

// ⚔ Chunky Terraria pixel-art audio equalizer bars (square pixel blocks, gold/emerald/cyan tiers)
Item {
    id: root
    property var s: ({})
    readonly property int n: Cava.bars
    readonly property real gap: 4
    readonly property real bw: Math.max(4, Math.floor((width - gap * (n - 1)) / n))

    Repeater {
        model: root.n
        Rectangle {
            required property int index
            readonly property real v: Cava.values[index] || 0
            x: index * (root.bw + root.gap)
            width: root.bw
            height: Math.max(4, Math.round((root.height * v) / 4) * 4)
            y: root.s.mirrored !== false ? Math.round((root.height - height) / 2) : root.height - height
            radius: 0
            color: v > 0.72 ? Theme.goldBright : (v > 0.42 ? Theme.emerald : Theme.manaBlue)
            border.width: 1
            border.color: Theme.pixelDark
            opacity: 0.94
            Behavior on height { NumberAnimation { duration: 45 } }
        }
    }
}
