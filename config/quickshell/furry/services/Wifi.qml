pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 Wi-Fi through NetworkManager (nmcli): networks around, saved networks, connect / forget
Singleton {
    id: root
    property bool enabled: false
    property var networks: []       // [{ssid, signal, secure, active, saved}] strongest first
    property var saved: []          // names of saved Wi-Fi connections
    property bool scanning: false
    property string busy: ""        // ssid being connected
    property string error: ""
    readonly property var active: networks.find(n => n.active) || null
    readonly property var savedAway: saved.filter(s => !networks.some(n => n.ssid === s))

    function refresh(rescan) { scanner.rescan = !!rescan; scanning = true; scanner.running = true }
    function setEnabled(on) { enabled = on; run(["nmcli", "radio", "wifi", on ? "on" : "off"], () => refresh(true)) }

    // nmcli -t escapes ":" inside fields as "\:"
    function split(l) {
        const out = []; let cur = ""
        for (let i = 0; i < l.length; i++) {
            if (l[i] === "\\" && i + 1 < l.length) { cur += l[++i]; continue }
            if (l[i] === ":") { out.push(cur); cur = ""; continue }
            cur += l[i]
        }
        out.push(cur); return out
    }

    Process {
        id: scanner
        property bool rescan: false
        property var acc: []
        property var sv: []
        property bool radio: false
        command: ["sh", "-c", "echo R:$(nmcli radio wifi); nmcli -t -f NAME,TYPE connection show | sed -n 's/:802-11-wireless$//p' | sed 's/^/S:/'; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan " + (rescan ? "yes" : "auto") + " | sed 's/^/N:/'"]
        onStarted: { acc = []; sv = [] }
        stdout: SplitParser {
            onRead: l => {
                if (l.startsWith("R:")) scanner.radio = l.slice(2).trim() === "enabled"
                else if (l.startsWith("S:")) scanner.sv.push(l.slice(2))
                else if (l.startsWith("N:")) {
                    const f = root.split(l.slice(2))
                    if (f.length >= 4 && f[1]) scanner.acc.push({ ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", active: f[0] === "*" })
                }
            }
        }
        onExited: {
            const best = {}
            for (const n of acc) if (!best[n.ssid] || n.active || (n.signal > best[n.ssid].signal && !best[n.ssid].active)) best[n.ssid] = n
            root.saved = sv
            root.networks = Object.values(best).map(n => Object.assign(n, { saved: sv.includes(n.ssid) }))
                                .sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
            root.enabled = radio
            root.scanning = false
        }
    }

    // one command at a time; the output tells why it failed
    property var _then: null
    Process {
        id: runner
        property string err: ""
        stderr: SplitParser { onRead: l => runner.err += l + "\n" }
        stdout: SplitParser { onRead: l => runner.err += l + "\n" }
        onStarted: err = ""
        onExited: code => {
            root.error = code === 0 ? "" : root.nice(err)
            root.busy = ""
            const t = root._then; root._then = null
            if (t) t(code === 0)
            root.refresh(false)
        }
    }
    function run(cmd, then) { _then = then || null; runner.command = cmd; runner.running = true }
    function nice(e) {
        if (/Secrets were required|password|802-1X|psk/i.test(e)) return "Неверный пароль"
        if (/No network with SSID/i.test(e)) return "Сеть пропала из виду"
        return (e.trim().split("\n").pop() || "Не получилось подключиться").replace(/^Error:\s*/, "")
    }

    function connect(net, password) {
        busy = net.ssid; error = ""
        if (net.saved && !password) run(["nmcli", "connection", "up", "id", net.ssid])
        else if (password) run(["nmcli", "device", "wifi", "connect", net.ssid, "password", password])
        else run(["nmcli", "device", "wifi", "connect", net.ssid])
    }
    function connectSaved(name) { busy = name; run(["nmcli", "connection", "up", "id", name]) }
    function disconnect(net) { run(["nmcli", "connection", "down", "id", net.ssid]) }
    function forget(name) { run(["nmcli", "connection", "delete", "id", name]) }

    Component.onCompleted: refresh(false)
}
