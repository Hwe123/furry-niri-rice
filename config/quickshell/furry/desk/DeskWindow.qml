import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.services

// ⚔ Terraria Pixel v4.0 Desktop Widget Window:
// Crisp Terraria Inventory Panel cards with 2px dark outer pixel border,
// inner bevel highlights, and corner gold rivets (bare widgets like Boss / Visualizer stay frameless).
PanelWindow {
    id: win
    required property var modelData
    readonly property var w: modelData
    readonly property var s: w.s

    screen: Quickshell.screens.find(sc => sc.name === w.output) || Quickshell.screens[0]

    readonly property var geo: Desk.geoOf(w, screen)
    readonly property bool glass: (s.background_opacity ?? 0.5) > 0
    readonly property bool idleHidden:
        (w.type === "audio_visualizer" && !s.show_when_idle && !Cava.playing) ||
        (w.type === "media_player" && s.hide_when_no_media && Mpris.players.values.length === 0)

    visible: Desk.shown && (!idleHidden || Desk.editing)
    anchors { top: true; left: true }
    margins { left: geo.x; top: geo.y }
    implicitWidth: geo.w
    implicitHeight: geo.h
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: glass ? "furry-desk-card" : "furry-desk-bare"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    ClippingRectangle {
        anchors.fill: parent
        contentUnderBorder: true
        radius: 0
        color: win.glass ? Theme.alpha(Theme.panelBlue, Math.max(0.72, win.s.background_opacity ?? 0.78)) : "transparent"
        border.width: win.glass ? 2 : 0
        border.color: Theme.pixelDark

        // Authentic Terraria inner pixel bevel & corner rivets on framed cards
        Rectangle {
            visible: win.glass
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 }
            height: 2; color: Theme.bevelLight
        }
        Rectangle {
            visible: win.glass
            anchors { top: parent.top; left: parent.left; bottom: parent.bottom; margins: 2 }
            width: 2; color: Theme.bevelLight
        }
        Rectangle {
            visible: win.glass
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 }
            height: 2; color: Theme.bevelShadow
        }
        Rectangle {
            visible: win.glass
            anchors { top: parent.top; right: parent.right; bottom: parent.bottom; margins: 2 }
            width: 2; color: Theme.bevelShadow
        }
        Rectangle { visible: win.glass; width: 4; height: 4; x: 2; y: 2; color: Theme.gold }
        Rectangle { visible: win.glass; width: 4; height: 4; x: parent.width - 6; y: 2; color: Theme.gold }
        Rectangle { visible: win.glass; width: 4; height: 4; x: 2; y: parent.height - 6; color: Theme.goldDark }
        Rectangle { visible: win.glass; width: 4; height: 4; x: parent.width - 6; y: parent.height - 6; color: Theme.goldDark }

        Loader {
            anchors.fill: parent
            anchors.margins: win.s.background_padding ?? 14
            source: ({
                clock: "ClockW.qml", weather: "WeatherW.qml", media_player: "MediaW.qml",
                audio_visualizer: "VisualizerW.qml", label: "LabelW.qml", sticker: "StickerW.qml",
                sysmon: "SysmonW.qml", calendar: "CalendarW.qml", volume: "VolumeW.qml",
                boss: "BossW.qml", boss_bar: "BossBarW.qml"
            })[win.w.type] || "LabelW.qml"
            onLoaded: item.s = Qt.binding(() => win.s)
        }

        // Right-click opens desktop widget menu (add/remove/move)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: m => { const p = mapToItem(null, m.x, m.y); Desk.openMenu(p.x + win.geo.x, p.y + win.geo.y, win.screen, win.w.id) }
        }
    }
}
