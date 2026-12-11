pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 ⬆ Update Center data: the engine is still furry-niri-update (git, snapshots, pacman/AUR);
// this runs it with live progress, reads its status, history, log and GitHub release notes.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string upd: home + "/.local/bin/furry-niri-update"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")) + "/furry-niri"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/furry-niri/releases"
    readonly property string progressFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/furry-niri-update.progress"

    property var st: ({ version: "…", channel: "stable", auto_apply: "yes", kept: [], conflicts: [] })
    property var history: []
    property var notes: ({})           // version -> {name, body, shots}
    property string log: ""

    // the running engine
    readonly property bool busy: engine.running
    property string title: ""
    property string out: ""
    property real percent: 0
    property string stage: ""
    property int result: -1             // -1 nothing ran yet, 0 ok, else error

    readonly property var rollbackTargets: (st.kept || []).filter(k => k.version !== st.version)

    function refresh() { status.running = true; hist.running = true }

    Process {
        id: status
        command: [root.upd, "--status", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { root.st = JSON.parse(text) } catch (e) { } } }
    }
    Process {
        id: hist
        command: ["cat", root.stateDir + "/history.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.history = JSON.parse(text).slice().reverse() } catch (e) { root.history = [] }
                for (const h of root.history.slice(0, 5)) root.fetchNotes(h.version)
            }
        }
    }

    function run(args, what) {
        if (busy) return
        title = what; out = ""; percent = 0; stage = ""; result = -1
        engine.command = [upd, ...args, "--progress"]
        Quickshell.execDetached(["rm", "-f", progressFile])
        engine.running = true
    }
    function check() { run(["--check", "--force", "--notify"], "Проверка…") }
    function applyRice() { run(["--apply"], "Обновление райса…") }
    function all() { run(["--all"], "Райс + система…") }
    function rollback(v) { run(["--rollback", v], "Откат на " + v + "…") }

    Process {
        id: engine
        stdout: SplitParser {
            onRead: line => {
                const o = root.out + line + "\n"
                root.out = o.length > 60000 ? o.slice(-50000) : o
            }
        }
        stderr: SplitParser { onRead: line => root.out += line + "\n" }
        onExited: code => { root.result = code; root.percent = 100; root.refresh() }
    }
    FileView {
        path: root.progressFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const p = JSON.parse(text())
                root.percent = Math.max(0, Math.min(100, p.percent || 0))
                root.stage = p.text || p.stage || ""
            } catch (e) { }
        }
    }

    function setChannel(dev) { Quickshell.execDetached([upd, "--channel", dev ? "dev" : "stable"]); st = Object.assign({}, st, { channel: dev ? "dev" : "stable" }) }
    function setAutoApply(on) { Quickshell.execDetached([upd, "--auto-apply", on ? "on" : "off"]); st = Object.assign({}, st, { auto_apply: on ? "yes" : "no" }) }

    // conflicts: mine | new | merge (merge opens the file to edit)
    function resolve(rel, how) {
        Quickshell.execDetached(["sh", "-c", `"$0" --resolve "$1" "$2"; [ "$2" = merge ] && xdg-open "\${XDG_CONFIG_HOME:-$HOME/.config}/$1"; true`, upd, rel, how])
        st = Object.assign({}, st, { conflicts: (st.conflicts || []).filter(c => c !== rel) })
        refreshLater.restart()
    }
    Timer { id: refreshLater; interval: 1500; onTriggered: root.refresh() }

    property string diffText: ""
    function diff(rel) {
        diffText = "…"
        differ.command = ["sh", "-c", `git diff --no-index --no-color -- "\${XDG_CONFIG_HOME:-$HOME/.config}/$1" "$0/conflicts/$1.new"; true`, stateDir, rel]
        differ.running = true
    }
    Process { id: differ; stdout: StdioCollector { onStreamFinished: root.diffText = text || "Нет различий" } }

    function loadLog() { logReader.running = true }
    Process {
        id: logReader
        command: ["sh", "-c", `cat "$0/update.log.1" "$0/update.log" 2>/dev/null | tail -c 120000`, root.stateDir]
        stdout: StdioCollector { onStreamFinished: root.log = text || "Лог пуст" }
    }

    // GitHub release notes, cached in ~/.cache/furry-niri/releases/<version>.json (only for real releases)
    function fetchNotes(v) {
        if (!/^v\d+\.\d+\.\d+$/.test(v || "") || notes[v]) return
        const p = Qt.createQmlObject('import Quickshell.Io; Process { stdout: StdioCollector {} }', root)
        p.command = ["sh", "-c", `mkdir -p "$0"; f="$0/$1.json"
            [ -s "$f" ] || curl -fsSL -m 10 -H "User-Agent: furry-niri-update" "https://api.github.com/repos/Hwe123/furry-niri-rice/releases/tags/$1" -o "$f" 2>/dev/null || rm -f "$f"
            cat "$f" 2>/dev/null`, cacheDir, v]
        p.stdout.streamFinished.connect(() => {
            try {
                const r = JSON.parse(p.stdout.text)
                let body = r.body || ""
                const shots = []
                const re = /!\[[^\]]*\]\((https?:\/\/[^)\s]+)\)/g
                let m
                while ((m = re.exec(body)) && shots.length < 3) shots.push(m[1])
                body = body.replace(/!\[[^\]]*\]\([^)]*\)/g, "").replace(/\n{3,}/g, "\n\n").trim()
                const n = Object.assign({}, root.notes); n[v] = { name: r.name || v, body: body, shots: shots }
                root.notes = n
            } catch (e) { }
            p.destroy()
        })
        p.running = true
    }
}
