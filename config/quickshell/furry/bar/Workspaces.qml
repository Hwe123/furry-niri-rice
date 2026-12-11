import QtQuick
import qs.services

// workspaces of this monitor: dots (brighter when they have windows), and one glowing pill that flows
// to the active one — its front edge runs ahead, the back edge catches up, like a drop of paint.
// The dots stay the same items while niri reports changes, so every move is animated.
Pill {
    id: ws
    required property string output
    onWheel: down => Niri.scrollWorkspace(down)

    readonly property var list: Niri.workspacesOn(output)
    readonly property int count: list.length
    readonly property int cur: Math.max(0, list.findIndex(w => w.is_active))
    readonly property int dot: 10
    readonly property int wide: 30
    readonly property int gap: 7
    function slotX(i) { return i * (dot + gap) + (i > cur ? wide - dot : 0) }

    Item {
        id: track
        width: ws.count ? (ws.count - 1) * (ws.dot + ws.gap) + ws.wide : 0
        height: ws.dot

        Repeater {
            model: ws.count
            delegate: Rectangle {
                id: d
                required property int index
                readonly property var w: ws.list[index] || ({})
                readonly property bool busy: w.id !== undefined && Niri.windowCount(w.id) > 0
                readonly property bool on: index === ws.cur
                x: ws.slotX(index) + (on ? (ws.wide - ws.dot) / 2 : 0)
                width: ws.dot; height: ws.dot; radius: ws.dot / 2
                color: w.is_urgent ? Theme.danger : Theme.alpha(Theme.text, busy ? 0.75 : 0.28)
                opacity: on ? 0 : 1
                scale: ma.containsMouse && !on ? 1.25 : 1
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Behavior on scale { NumberAnimation { duration: 120 } }
                Behavior on color { ColorAnimation { duration: 160 } }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Niri.focusWorkspace(d.w)
                }
            }
        }

        // the pill: two edges that move at different speeds
        Rectangle {
            id: pill
            property real l: ws.slotX(ws.cur)
            property real r: ws.slotX(ws.cur) + ws.wide
            property bool goingRight: true
            x: l; width: Math.max(ws.dot, r - l)
            height: ws.dot; radius: ws.dot / 2
            color: (ws.list[ws.cur] || {}).is_urgent ? Theme.danger : Theme.primary
            Behavior on l { NumberAnimation { duration: pill.goingRight ? 340 : 200; easing.type: Easing.OutCubic } }
            Behavior on r { NumberAnimation { duration: pill.goingRight ? 200 : 340; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 160 } }

            // a soft glow under it
            Rectangle {
                z: -1
                anchors.centerIn: parent
                width: parent.width + 8; height: parent.height + 8; radius: height / 2
                color: Theme.alpha(Theme.primary, 0.22)
            }
        }
        Connections {
            target: ws
            function onCurChanged() { pill.goingRight = ws.slotX(ws.cur) >= pill.x }
        }
    }
}
