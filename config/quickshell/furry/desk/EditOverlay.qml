import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui

// 🐾 edit mode (Mod+Ctrl+E): drag widgets, pull the corner to resize, they snap to a 16 px grid.
// Enter or "Готово" saves to desktop-widgets.toml, Esc puts everything back.
PanelWindow {
    id: ov
    required property var modelData
    screen: modelData
    readonly property bool main: screen === Ui.focusedScreen || Quickshell.screens.length === 1

    visible: Desk.editing
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "furry-desk-edit"
    WlrLayershell.keyboardFocus: visible && main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property int g: Desk.grid
    function snap(v) { return Math.round(v / g) * g }

    Rectangle { anchors.fill: parent; color: Theme.alpha("#000000", 0.18) }

    // dotted grid
    Canvas {
        anchors.fill: parent
        opacity: 0.35
        onPaint: {
            const ctx = getContext("2d"), step = ov.g * 4
            ctx.fillStyle = Theme.textDim
            for (let x = step; x < width; x += step)
                for (let y = step; y < height; y += step) ctx.fillRect(x - 1, y - 1, 2, 2)
        }
    }

    Item {
        anchors.fill: parent
        focus: ov.visible
        Keys.onReturnPressed: Desk.finishEdit(true)
        Keys.onEnterPressed: Desk.finishEdit(true)
        Keys.onEscapePressed: Desk.finishEdit(false)
    }

    Repeater {
        model: Desk.widgets.filter(w => (Quickshell.screens.find(sc => sc.name === w.output) || Quickshell.screens[0]) === ov.screen)
        Rectangle {
            id: box
            required property var modelData
            readonly property var geo: Desk.geoOf(modelData, ov.screen)
            x: geo.x; y: geo.y; width: geo.w; height: geo.h
            radius: modelData.s.background_radius ?? 22
            color: drag.pressed || corner.pressed ? Theme.alpha(Theme.primary, 0.16) : Theme.alpha(Theme.primary, 0.06)
            border.width: 2
            border.color: drag.containsMouse || drag.pressed ? Theme.primary : Theme.alpha(Theme.primary, 0.6)

            Rectangle {
                anchors { top: parent.top; left: parent.left; margins: 8 }
                width: tag.implicitWidth + 16; height: 24; radius: 12
                color: Theme.primary
                IconText {
                    id: tag
                    anchors.centerIn: parent
                    icon: DeskLayouts.typeIcon[box.modelData.type] || ""
                    text: ({ clock: "часы", weather: "погода", media_player: "плеер", audio_visualizer: "эквалайзер",
                             label: "надпись", sticker: "лапка", sysmon: "график", calendar: "календарь", volume: "звук" })[box.modelData.type] || box.modelData.type
                    color: Theme.textOnPrimary
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                }
            }

            MouseArea {
                id: drag
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property point start
                property var from
                onPressed: e => { start = mapToItem(null, e.x, e.y); from = box.geo }
                onPositionChanged: e => {
                    if (!pressed) return
                    const p = mapToItem(null, e.x, e.y)
                    const nx = Math.max(0, Math.min(ov.width - from.w, ov.snap(from.x + p.x - start.x)))
                    const ny = Math.max(0, Math.min(ov.height - from.h, ov.snap(from.y + p.y - start.y)))
                    Desk.place(box.modelData.id, { x: nx, y: ny, w: from.w, h: from.h, sw: ov.width, sh: ov.height })
                }
            }
            // resize from the bottom-right corner
            Rectangle {
                anchors { right: parent.right; bottom: parent.bottom; margins: -6 }
                width: 22; height: 22; radius: 11
                color: Theme.primary
                border.width: 2; border.color: Theme.text
                MouseArea {
                    id: corner
                    anchors.fill: parent; anchors.margins: -6
                    cursorShape: Qt.SizeFDiagCursor
                    property point start
                    property var from
                    onPressed: e => { start = mapToItem(null, e.x, e.y); from = box.geo }
                    onPositionChanged: e => {
                        if (!pressed) return
                        const p = mapToItem(null, e.x, e.y)
                        const nw = Math.max(ov.g * 4, ov.snap(from.w + p.x - start.x))
                        const nh = Math.max(ov.g * 2, ov.snap(from.h + p.y - start.y))
                        Desk.place(box.modelData.id, { x: from.x, y: from.y, w: nw, h: nh, sw: ov.width, sh: ov.height })
                    }
                }
            }
        }
    }

    // hint + buttons
    Rectangle {
        visible: ov.main
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.barHeight + 24 }
        width: hint.implicitWidth + 40; height: 60; radius: 30
        color: Theme.alpha(Theme.surface, 0.92)
        border.width: 1; border.color: Theme.primary
        Row {
            id: hint
            anchors.centerIn: parent
            spacing: 14
            IconText {
                anchors.verticalCenter: parent.verticalCenter
                icon: "move"; text: "Тащи виджеты, угол меняет размер  ·  Enter готово, Esc отмена"
                color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold }
            }
            Btn { anchors.verticalCenter: parent.verticalCenter; size: 38; icon: "cross"; onClicked: Desk.finishEdit(false) }
            Btn { anchors.verticalCenter: parent.verticalCenter; size: 38; icon: "check"; on: true; onClicked: Desk.finishEdit(true) }
        }
    }
}
