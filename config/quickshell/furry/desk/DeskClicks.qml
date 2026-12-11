import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// 🖱 the empty desktop under the windows: a right click opens the widget menu (desk/DeskMenu.qml).
// Transparent, over the wallpaper; the widgets are cut out of it, so their own buttons keep working.
PanelWindow {
    id: dc
    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "furry-desk-bare"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    component Hole: Region {
        property int i
        property var scr
        readonly property var w: i < Desk.widgets.length && Desk.shown ? Desk.widgets[i] : null
        readonly property var g: w && (scr && w.output === scr.name || Quickshell.screens.length === 1) ? Desk.geoOf(w, scr) : null
        intersection: Intersection.Subtract
        x: g ? g.x : 0; y: g ? g.y : 0; width: g ? g.w : 0; height: g ? g.h : 0
    }
    mask: Region {
        item: area
        Hole { i: 0; scr: dc.screen }
        Hole { i: 1; scr: dc.screen }
        Hole { i: 2; scr: dc.screen }
        Hole { i: 3; scr: dc.screen }
        Hole { i: 4; scr: dc.screen }
        Hole { i: 5; scr: dc.screen }
        Hole { i: 6; scr: dc.screen }
        Hole { i: 7; scr: dc.screen }
        Hole { i: 8; scr: dc.screen }
        Hole { i: 9; scr: dc.screen }
        Hole { i: 10; scr: dc.screen }
        Hole { i: 11; scr: dc.screen }
        Hole { i: 12; scr: dc.screen }
        Hole { i: 13; scr: dc.screen }
        Hole { i: 14; scr: dc.screen }
        Hole { i: 15; scr: dc.screen }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: m => Desk.openMenu(m.x, m.y, dc.screen, "")
    }
}
