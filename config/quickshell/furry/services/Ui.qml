pragma Singleton

import QtQuick
import Quickshell

// 🐾 which popup is open. Only one at a time: opening one closes the others.
Singleton {
    id: root
    property string open: ""        // "", "hub", "launcher", "power"

    function toggle(name) { open = (open === name) ? "" : name }
    function show(name) { open = name }
    function close() { open = "" }

    // tray menu: which tray item and where its icon is (x on the screen)
    property var trayItem: null
    property real trayX: 0
    function trayMenu(item, x) { trayItem = item; trayX = x; show("tray") }

    // the monitor with keyboard focus (niri), so popups appear where you look
    readonly property var focusedScreen: {
        const ws = Niri.workspaces.find(w => w.is_focused)
        const name = ws ? ws.output : ""
        return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0]
    }

    readonly property string home: Quickshell.env("HOME")
    readonly property string bin: home + "/.local/bin/"
    readonly property string icon: home + "/.local/share/icons/hicolor/256x256/apps/furry-rice.png"
    function run(cmd) { Quickshell.execDetached(cmd) }
    // start a program and close the popup a moment later, when its window is already there
    // (closing first shows the bare desktop until the program draws itself)
    function launch(cmd) { Quickshell.execDetached(cmd); closeLater.restart() }
    Timer { id: closeLater; interval: 450; onTriggered: root.close() }
}
