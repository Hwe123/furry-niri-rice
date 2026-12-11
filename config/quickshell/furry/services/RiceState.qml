pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 state of the rice for the Hub: what is on / off, version, wallpaper; live CPU / RAM / temperature / uptime.
Singleton {
    id: root

    property bool live: false
    property bool game: false
    property bool gameAuto: true
    property bool solid: false
    property bool daily: false
    property bool intro: true
    property int widgets: -1
    property string wallpaper: ""
    property string version: "—"
    property string channel: "stable"
    property string mode: "normal"
    property bool owner: false

    readonly property string wallName: {
        const f = wallpaper.split("/").pop().replace(/\.[^.]+$/, "")
        return f.replace(/^[0-9-]+/, "").replace(/-/g, " ") || "—"
    }

    // one quick shell read of the little state files (the Hub refreshes it every time it opens)
    function refresh() { reader.running = true }

    Process {
        id: reader
        command: ["sh", "-c", `
            C="\${XDG_CONFIG_HOME:-$HOME/.config}"; S="$C/furry-rice"; R="\${XDG_RUNTIME_DIR:-/tmp}"
            T="\${XDG_STATE_HOME:-$HOME/.local/state}/furry-rice"
            b() { [ -e "$1" ] && echo 1 || echo 0; }
            echo "live=$(b "$S/live")"
            echo "game=$(b "$R/furry-rice-gamemode")"
            echo "gameoff=$(b "$S/game-auto-off")"
            echo "daily=$(b "$S/daily-on")"
            echo "introoff=$(b "$S/intro-off")"
            echo "owner=$(b "$C/systemd/user/furry-rice-autopublish.timer")"
            grep -q opacity "$C/niri/cfg/solid.kdl" 2>/dev/null && echo solid=1 || echo solid=0
            echo "wall=$(cat "$S/last-wallpaper" 2>/dev/null)"
            D="\${XDG_DATA_HOME:-$HOME/.local/share}/furry-rice"
            VER="$(git -C "$D" describe --tags --abbrev=0 2>/dev/null || cat "$T/version" 2>/dev/null)"
            echo "version=$VER"
            echo "channel=$(sed -n 's/^channel *= *//p' "$S/update.conf" 2>/dev/null)"
            echo "mode=$(cat "$R/furry-rice-mode" 2>/dev/null)"
            echo "widgets=$(grep -o '"widgets": *\\[[^]]*\\]' "$S/desktop-widgets.json" 2>/dev/null | grep -o '"[a-z_]*"' | tail -n +2 | wc -l)"
        `]
        stdout: SplitParser {
            onRead: line => {
                const i = line.indexOf("="); if (i < 0) return
                const k = line.slice(0, i), v = line.slice(i + 1).trim()
                switch (k) {
                case "live": root.live = v === "1"; break
                case "game": root.game = v === "1"; break
                case "gameoff": root.gameAuto = v !== "1"; break
                case "daily": root.daily = v === "1"; break
                case "introoff": root.intro = v !== "1"; break
                case "owner": root.owner = v === "1"; break
                case "solid": root.solid = v === "1"; break
                case "wall": root.wallpaper = v; break
                case "version": root.version = v || "—"; break
                case "channel": root.channel = (v === "dev" || v === "stable") ? v : (root.owner ? "dev" : "stable"); break
                case "mode": root.mode = v || "normal"; break
                case "widgets": root.widgets = v === "" ? -1 : parseInt(v); break
                }
            }
        }
    }

    // ── live numbers, read straight from /proc and /sys ──
    property bool watching: false       // only while the Hub is open
    property string stats: ""
    property var _cpu: [0, 0]
    property string tempPath: ""

    FileView { id: procStat; path: "/proc/stat"; printErrors: false }
    FileView { id: procMem; path: "/proc/meminfo"; printErrors: false }
    FileView { id: procUp; path: "/proc/uptime"; printErrors: false }
    FileView { id: temp; path: root.tempPath; printErrors: false }

    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in k10temp|coretemp|zenpower) echo $h/temp1_input; exit;; esac; done"]
        stdout: SplitParser { onRead: l => root.tempPath = l.trim() }
    }

    Timer {
        interval: 1500
        running: root.watching
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            procStat.reload(); procMem.reload(); procUp.reload(); if (root.tempPath) temp.reload()
            const out = []
            const v = procStat.text().split("\n")[0].split(/\s+/).slice(1).map(Number)
            if (v.length > 4) {
                const idle = v[3] + v[4], tot = v.reduce((a, b) => a + b, 0)
                const di = idle - root._cpu[0], dt = tot - root._cpu[1]
                root._cpu = [idle, tot]
                if (dt > 0 && dt !== tot) out.push("CPU " + Math.round(100 * (1 - di / dt)) + "%")
            }
            const m = {}
            for (const l of procMem.text().split("\n")) { const p = l.split(/:\s+/); if (p.length > 1) m[p[0]] = parseInt(p[1]) }
            if (m.MemTotal) out.push("RAM " + ((m.MemTotal - m.MemAvailable) / 1048576).toFixed(1) + " / " + Math.round(m.MemTotal / 1048576) + " GiB")
            const t = parseInt(temp.text())
            if (root.tempPath && t > 0) out.push("🌡 " + Math.round(t / 1000) + "°C")
            const up = Math.floor(parseFloat(procUp.text()))
            if (up > 0) out.push("⏱ " + Math.floor(up / 3600) + " ч " + Math.floor(up % 3600 / 60) + " мин")
            root.stats = out.join("   ·   ")
        }
    }
}
