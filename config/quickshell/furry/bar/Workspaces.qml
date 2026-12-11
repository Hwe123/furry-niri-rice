import QtQuick
import qs.services
import qs.ui

// ⚔ Terraria Inventory Hotbar (slots 1..N):
// Active slot = bright Terraria Gold frame + flickering Torch;
// Occupied workspaces = sparkling Terraria Gems; empty = quiet royal-blue slot.
Item {
    id: ws
    required property string output

    readonly property var list: Niri.workspacesOn(output)
    readonly property int count: list.length
    readonly property int cur: Math.max(0, list.findIndex(w => w.is_active))
    readonly property int slotSize: Theme.barHeight - 10
    readonly property int gap: 4
    readonly property var gems: ["gem_emerald", "gem_ruby", "gem_sapphire", "gem_amber", "gem_amethyst"]

    implicitWidth: count > 0 ? count * slotSize + (count - 1) * gap : 0
    implicitHeight: slotSize

    MouseArea {
        anchors.fill: parent
        z: -1
        onWheel: e => Niri.scrollWorkspace(e.angleDelta.y < 0)
    }

    Row {
        anchors.centerIn: parent
        spacing: ws.gap

        Repeater {
            model: ws.count
            delegate: Rectangle {
                id: slot
                required property int index
                readonly property var w: ws.list[index] || ({})
                readonly property bool busy: w.id !== undefined && Niri.windowCount(w.id) > 0
                readonly property bool on: index === ws.cur
                readonly property bool urgent: !!w.is_urgent

                width: ws.slotSize
                height: ws.slotSize
                radius: 0
                color: urgent ? Theme.hpRed
                     : on ? Theme.alpha("#d9a21b", 0.94)
                     : Theme.alpha(ma.containsMouse ? Theme.mix(Theme.slotBlue, Theme.gold, 0.25) : Theme.slotBlue, busy ? 0.92 : 0.72)
                border.width: 2
                border.color: urgent ? "#ff8fa3"
                            : on ? Theme.goldBright
                            : (ma.containsMouse ? Theme.gold : Theme.pixelDark)

                // Crisp pixel bevel inside each hotbar slot
                Rectangle {
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 }
                    height: 2
                    color: slot.on ? "#fff5b8" : Theme.bevelLight
                }
                Rectangle {
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 }
                    height: 2
                    color: slot.on ? Theme.goldDark : Theme.bevelShadow
                }

                // Hotbar slot index (1, 2, 3...) in the top-left corner, just like Terraria!
                Text {
                    anchors { top: parent.top; left: parent.left; topMargin: 2; leftMargin: 4 }
                    text: String(slot.index + 1)
                    color: slot.on ? "#1a1004" : (slot.busy ? Theme.gold : Theme.textDim)
                    font { family: Theme.font; pixelSize: Theme.px(10); weight: Font.Bold }
                    style: slot.on ? Text.Normal : Text.Outline
                    styleColor: Theme.pixelDark
                }

                // Active slot shows a Terraria Torch; occupied inactive slot shows a sparkling Gem
                PixelIcon {
                    anchors { centerIn: parent; verticalCenterOffset: 2; horizontalCenterOffset: 2 }
                    visible: slot.on || slot.busy
                    name: slot.on ? "torch" : ws.gems[slot.index % ws.gems.length]
                    size: slot.on ? 18 : 16
                    opacity: slot.on ? 1.0 : 0.92
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Niri.focusWorkspace(slot.w)
                    onWheel: e => Niri.scrollWorkspace(e.angleDelta.y < 0)
                }
            }
        }
    }
}
