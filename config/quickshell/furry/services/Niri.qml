pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 niri state from `niri msg --json event-stream`: workspaces, windows, keyboard layouts.
Singleton {
    id: root

    property var workspaces: []          // [{id, idx, name, output, is_active, is_focused, is_urgent, active_window_id}]
    property var windows: ({})           // id -> {id, title, app_id, workspace_id, is_focused}
    property var focusedWindow: null
    property var layouts: []
    property int layoutIndex: 0
    readonly property string layoutShort: {
        const n = layouts[layoutIndex] || ""
        const map = { "English": "EN", "Russian": "RU", "Ukrainian": "UA", "German": "DE", "French": "FR" }
        for (const k in map) if (n.startsWith(k)) return map[k]
        return n.slice(0, 2).toUpperCase()
    }

    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx)
    }
    function windowCount(wsId) {
        let n = 0
        for (const id in windows) if (windows[id].workspace_id === wsId) n++
        return n
    }
    function focusWorkspace(ws) {
        Quickshell.execDetached(["niri", "msg", "action", "focus-monitor", ws.output])
        Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(ws.idx)])
    }
    function scrollWorkspace(down) {
        Quickshell.execDetached(["niri", "msg", "action", down ? "focus-workspace-down" : "focus-workspace-up"])
    }
    function nextLayout() {
        Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"])
    }

    function _refocus() {
        let f = null
        for (const id in windows) if (windows[id].is_focused) f = windows[id]
        focusedWindow = f
    }

    function _handle(ev) {
        if (ev.WorkspacesChanged) {
            workspaces = ev.WorkspacesChanged.workspaces
        } else if (ev.WorkspaceActivated) {
            const a = ev.WorkspaceActivated
            const out = (workspaces.find(w => w.id === a.id) || {}).output
            workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === out ? w.id === a.id : w.is_active,
                is_focused: a.focused ? w.id === a.id : w.is_focused
            }))
        } else if (ev.WorkspaceUrgencyChanged) {
            const u = ev.WorkspaceUrgencyChanged
            workspaces = workspaces.map(w => w.id === u.id ? Object.assign({}, w, { is_urgent: u.urgent }) : w)
        } else if (ev.WorkspaceActiveWindowChanged) {
            const u = ev.WorkspaceActiveWindowChanged
            workspaces = workspaces.map(w => w.id === u.workspace_id ? Object.assign({}, w, { active_window_id: u.active_window_id }) : w)
        } else if (ev.WindowsChanged) {
            const m = {}
            for (const w of ev.WindowsChanged.windows) m[w.id] = w
            windows = m
            _refocus()
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window
            const m = Object.assign({}, windows)
            if (w.is_focused) for (const id in m) m[id] = Object.assign({}, m[id], { is_focused: false })
            m[w.id] = w
            windows = m
            _refocus()
        } else if (ev.WindowClosed) {
            const m = Object.assign({}, windows)
            delete m[ev.WindowClosed.id]
            windows = m
            _refocus()
        } else if (ev.WindowFocusChanged) {
            const fid = ev.WindowFocusChanged.id
            const m = {}
            for (const id in windows) m[id] = Object.assign({}, windows[id], { is_focused: windows[id].id === fid })
            windows = m
            _refocus()
        } else if (ev.KeyboardLayoutsChanged) {
            layouts = ev.KeyboardLayoutsChanged.keyboard_layouts.names
            layoutIndex = ev.KeyboardLayoutsChanged.keyboard_layouts.current_idx
        } else if (ev.KeyboardLayoutSwitched) {
            layoutIndex = ev.KeyboardLayoutSwitched.idx
        }
    }

    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try { root._handle(JSON.parse(line)) } catch (e) { }
            }
        }
        // niri restarted / stream broke: reconnect
        onExited: restart.start()
    }
    Timer {
        id: restart
        interval: 1500
        onTriggered: stream.running = true
    }
}
