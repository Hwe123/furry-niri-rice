import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui

// 🖱 right click on the desktop or on a widget: add a widget right where you clicked, take this one away,
// move them, ready-made sets, wallpapers. Esc or a click outside closes it.
PanelWindow {
    id: dm
    readonly property var m: Desk.menu
    readonly property string here: m ? DeskLayouts.idOf(m.id) : ""

    visible: m !== null
    screen: m ? m.screen : Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "furry-popup-deskmenu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    component MenuRow: Rectangle {
        id: it
        property string text
        property string icon: ""
        property bool on: false
        property bool dim: false
        signal hit()
        Layout.fillWidth: true
        height: 28; radius: 0
        color: ma.containsMouse ? Theme.alpha(Theme.gold, 0.24) : "transparent"
        IconText {
            anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            icon: it.on ? "check" : it.icon
            text: it.text
            elide: Text.ElideRight
            color: it.dim ? Theme.textDim : it.on ? Theme.goldBright : Theme.text
            font { family: Theme.font; pixelSize: Theme.px(13) }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: it.hit() }
    }

    function close() { Desk.menu = null }
    function act(f) { const mm = m; close(); f(mm) }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: dm.close() }

    Rectangle {
        id: card
        focus: dm.visible
        Keys.onEscapePressed: dm.close()
        width: 300
        height: col.implicitHeight + 16
        x: dm.m ? Math.max(8, Math.min(dm.width - width - 8, dm.m.x)) : 0
        y: dm.m ? Math.max(8, Math.min(dm.height - height - 8, dm.m.y)) : 0
        radius: 0
        color: Theme.alpha(Theme.panelBlue, 0.96)
        border.width: 2
        border.color: Theme.gold
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: col
            x: 8; y: 8; width: parent.width - 16
            spacing: 2

            MenuRow {
                visible: dm.here !== ""
                icon: "cross"
                text: "Убрать: " + (DeskLayouts.byId[dm.here] ? DeskLayouts.short[dm.here] : "")
                onHit: dm.act(() => DeskLayouts.remove(dm.here))
            }
            Text {
                Layout.leftMargin: 10; Layout.topMargin: 4
                text: dm.here ? "Добавить рядом:" : "Добавить сюда виджет:"
                color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) }
            }
            Repeater {
                model: DeskLayouts.catalog
                delegate: MenuRow {
                    required property var modelData
                    readonly property bool has: DeskLayouts.active.includes(modelData.id)
                    icon: DeskLayouts.typeIcon[modelData.type] || ""
                    text: modelData.label.replace(/\s*\(.*\)$/, "")
                    on: has
                    onHit: dm.act(mm => has ? DeskLayouts.remove(modelData.id)
                                            : DeskLayouts.addAt(modelData.id, mm.x, mm.y, mm.screen.width, mm.screen.height))
                }
            }
            Rectangle { Layout.fillWidth: true; Layout.margins: 4; height: 1; color: Theme.outline }
            MenuRow { icon: Terraria.boss.head; text: "Сменить босса: " + Terraria.boss.name; onHit: dm.act(() => Terraria.nextBoss()) }
            MenuRow { icon: "move"; text: "Передвинуть виджеты"; visible: Desk.widgets.length > 0; onHit: dm.act(() => Desk.setEditing(true)) }
            MenuRow { icon: "grid"; text: "Готовые наборы виджетов"; onHit: dm.act(() => Ui.toggle("widgets")) }
            MenuRow { icon: "picture"; text: "Сменить обои"; onHit: dm.act(() => Ui.toggle("walls")) }
            MenuRow { icon: "film"; text: "Живые обои"; onHit: dm.act(() => Ui.toggle("live")) }
        }
    }
}
