import QtQuick
import qs.services

// 🐾 sound bars (cava). mirrored = they grow up and down from the middle line.
Item {
    id: root
    property var s: ({})
    readonly property int n: Cava.bars
    readonly property real gap: 4
    readonly property real bw: Math.max(2, (width - gap * (n - 1)) / n)

    Repeater {
        model: root.n
        Rectangle {
            required property int index
            readonly property real v: Cava.values[index] || 0
            x: index * (root.bw + root.gap)
            width: root.bw
            height: Math.max(3, (root.s.mirrored !== false ? root.height : root.height) * v)
            y: root.s.mirrored !== false ? (root.height - height) / 2 : root.height - height
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.secondary }
                GradientStop { position: 1; color: Theme.primary }
            }
            opacity: 0.9
            Behavior on height { NumberAnimation { duration: 50 } }
        }
    }
}
