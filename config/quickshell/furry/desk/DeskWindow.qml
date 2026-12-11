import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.services

// 🐾 one desktop widget = one small layer window under the windows (layer Bottom).
// niri blurs the wallpaper behind it (layer-rule "furry-desk-card"), so the card is frosted glass.
PanelWindow {
    id: win
    required property var modelData
    readonly property var w: modelData
    readonly property var s: w.s

    screen: Quickshell.screens.find(sc => sc.name === w.output) || Quickshell.screens[0]

    // place: the file keeps the center (cx, cy) in a 1920×1080-like "placement" space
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

    // ClippingRectangle: the content (the player's blurred cover) is cut to the rounded corners too
    ClippingRectangle {
        anchors.fill: parent
        contentUnderBorder: true
        radius: win.s.background_radius ?? 22
        color: Theme.alpha(Theme.surface, win.s.background_opacity ?? 0.5)
        border.width: win.glass ? 1 : 0
        border.color: Theme.alpha(Theme.primary, 0.35)

        Loader {
            anchors.fill: parent
            anchors.margins: win.s.background_padding ?? 16
            source: ({
                clock: "ClockW.qml", weather: "WeatherW.qml", media_player: "MediaW.qml",
                audio_visualizer: "VisualizerW.qml", label: "LabelW.qml", sticker: "StickerW.qml",
                sysmon: "SysmonW.qml", calendar: "CalendarW.qml", volume: "VolumeW.qml"
            })[win.w.type] || "LabelW.qml"
            onLoaded: item.s = Qt.binding(() => win.s)
        }
        // 🖱 right click on a widget: the desktop menu, with "take this one away" (left clicks reach the widget)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: m => { const p = mapToItem(null, m.x, m.y); Desk.openMenu(p.x + win.geo.x, p.y + win.geo.y, win.screen, win.w.id) }
        }
    }
}
