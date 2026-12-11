pragma Singleton

import QtQuick
import Quickshell

// 🐾 minimize windows (niri has none of its own) and "show the desktop".
//   Mod+Z / Mod+W   minimize the focused window: it waits on a hidden workspace named "window"
//   Mod+Shift+N     list of minimized windows (MinMenu), Mod+Alt+W brings back the last one
//   Mod+D           show an empty desktop on this monitor, press again to go back
Singleton {
    id: root

    readonly property string minName: "window"
    property var stack: []        // window ids, last minimized at the end
    property var desktopBack: null

    function act(...a) { return ["niri", "msg", "action", ...a.map(String)] }
    // run niri actions one after another (their order matters)
    function seq(cmds) {
        Quickshell.execDetached(["sh", "-c", cmds.map(c => c.map(x => "'" + String(x).replace(/'/g, "'\\''") + "'").join(" ")).join("; ")])
    }

    readonly property var minWs: Niri.workspaces.find(w => w.name === minName) || null
    readonly property var minimized: {
        const ws = minWs
        if (!ws) return []
        const list = Object.values(Niri.windows).filter(w => w.workspace_id === ws.id)
        return list.sort((a, b) => stack.indexOf(b.id) - stack.indexOf(a.id))   // newest first
    }
    function focusedWs() { return Niri.workspaces.find(w => w.is_focused) || null }

    function minimize() {
        const win = Niri.focusedWindow, cur = focusedWs()
        if (!win || !cur || cur.name === minName) return
        const cmds = []
        if (!minWs) {
            // name an empty workspace at the end of this monitor, so the numbers of real ones stay the same
            const empties = Niri.workspaces.filter(w => w.output === cur.output && !w.active_window_id && w.id !== cur.id)
            const target = empties.sort((a, b) => b.idx - a.idx)[0]
            cmds.push(target ? act("set-workspace-name", "--workspace", target.idx, minName) : act("set-workspace-name", minName))
        }
        cmds.push(act("move-window-to-workspace", "--window-id", win.id, "--focus", "false", minName))
        seq(cmds)
        stack = stack.filter(i => i !== win.id).concat([win.id]).slice(-50)
    }

    function restore(id) {
        let cur = focusedWs()
        const cmds = []
        if (!cur || cur.name === minName) cmds.push(act("focus-workspace-previous"))
        const idx = cur && cur.name !== minName ? cur.idx : 1
        cmds.push(act("move-window-to-workspace", "--window-id", id, "--focus", "true", idx))
        cmds.push(act("focus-window", "--id", id))
        if (minimized.length <= 1) cmds.push(act("unset-workspace-name", minName))   // that was the last one
        seq(cmds)
        stack = stack.filter(i => i !== id)
    }
    function restoreLast() { if (minimized.length) restore(minimized[0].id) }
    function restoreAll() {
        const ids = minimized.map(w => w.id).reverse()
        const cur = focusedWs()
        const idx = cur && cur.name !== minName ? cur.idx : 1
        seq(ids.map(id => act("move-window-to-workspace", "--window-id", id, "--focus", "false", idx)).concat([act("unset-workspace-name", minName)]))
        stack = []
    }
    function menu() {
        if (minimized.length) Ui.show("min")
        else Quickshell.execDetached(["notify-send", "-a", "Furry Rice", "-i", Ui.icon, "Свёрнутых окон нет", "Свернуть окно: Mod+Z"])
    }

    // Mod+D: an empty desktop on this monitor, again = back where you were
    function showDesktop() {
        const cur = focusedWs()
        if (!cur) return
        const busy = new Set(Object.values(Niri.windows).map(w => w.workspace_id))
        if (!busy.has(cur.id)) {
            const back = desktopBack !== null ? Niri.workspaces.find(w => w.id === desktopBack) : null
            desktopBack = null
            seq([back ? act("focus-workspace", back.idx) : act("focus-workspace-previous")])
            return
        }
        const empty = Niri.workspaces.filter(w => w.output === cur.output && !busy.has(w.id)).sort((a, b) => b.idx - a.idx)[0]
        if (!empty) return
        desktopBack = cur.id
        seq([act("focus-workspace", empty.idx)])
    }
}
