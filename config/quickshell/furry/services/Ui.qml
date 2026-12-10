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

    // the monitor with keyboard focus (niri), so popups appear where you look
    readonly property var focusedScreen: {
        const ws = Niri.workspaces.find(w => w.is_focused)
        const name = ws ? ws.output : ""
        return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0]
    }

    readonly property string home: Quickshell.env("HOME")
    readonly property string bin: home + "/.local/bin/"
    function run(cmd) { Quickshell.execDetached(cmd) }
}
