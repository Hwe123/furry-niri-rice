pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 live numbers for the desktop graphs: CPU, its temperature, RAM, network, and the NVIDIA GPU.
// Reads only while a graph widget is on screen.
Singleton {
    id: root

    readonly property int points: 60
    property var hist: ({ cpu_usage: [], cpu_temp: [], ram_pct: [], net_rx: [], net_tx: [], gpu_usage: [], gpu_temp: [], gpu_vram: [] })
    property var now: ({ cpu_usage: 0, cpu_temp: 0, ram_pct: 0, net_rx: 0, net_tx: 0, gpu_usage: 0, gpu_temp: 0, gpu_vram: 0 })
    property real ramUsedGb: 0
    property real vramUsedGb: 0

    property var _cpu: [0, 0]
    property var _net: [0, 0, 0]
    property string tempPath: ""

    function push(vals) {
        const h = Object.assign({}, hist), n = Object.assign({}, now)
        for (const k in vals) {
            const a = (h[k] || []).slice(-(points - 1))
            a.push(vals[k]); h[k] = a; n[k] = vals[k]
        }
        hist = h; now = n
    }

    FileView { id: stat; path: "/proc/stat"; printErrors: false }
    FileView { id: mem; path: "/proc/meminfo"; printErrors: false }
    FileView { id: net; path: "/proc/net/dev"; printErrors: false }
    FileView { id: temp; path: root.tempPath; printErrors: false }

    // the CPU sensor: k10temp (AMD) or coretemp (Intel)
    Process {
        running: Desk.wantSys && root.tempPath === ""
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name); case $n in k10temp|coretemp|zenpower) echo $h/temp1_input; exit;; esac; done"]
        stdout: SplitParser { onRead: l => root.tempPath = l.trim() }
    }

    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: Desk.wantSys
        onTriggered: {
            stat.reload(); mem.reload(); net.reload(); if (root.tempPath) temp.reload()
            const v = {}
            const c = (stat.text().split("\n")[0] || "").trim().split(/\s+/).slice(1).map(Number)
            if (c.length > 4) {
                const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
                const dt = total - root._cpu[0], di = idle - root._cpu[1]
                v.cpu_usage = dt > 0 && root._cpu[0] > 0 ? Math.round(100 * (1 - di / dt)) : 0
                root._cpu = [total, idle]
            }
            const mt = mem.text(), g = k => Number((mt.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) || [0, 0])[1])
            const tot = g("MemTotal"), av = g("MemAvailable")
            if (tot) { v.ram_pct = Math.round(100 * (1 - av / tot)); root.ramUsedGb = (tot - av) / 1048576 }
            let rx = 0, tx = 0
            for (const l of net.text().split("\n").slice(2)) {
                const p = l.trim().split(/[:\s]+/)
                if (p.length < 10 || p[0] === "lo") continue
                rx += Number(p[1]); tx += Number(p[9])
            }
            const t = Date.now() / 1000, dts = t - root._net[2]
            if (root._net[2] > 0 && dts > 0) { v.net_rx = Math.max(0, (rx - root._net[0]) / dts); v.net_tx = Math.max(0, (tx - root._net[1]) / dts) }
            root._net = [rx, tx, t]
            if (root.tempPath) v.cpu_temp = Math.round(Number(temp.text()) / 1000)
            root.push(v)
        }
    }

    // nvidia-smi keeps running and prints one line every 2 s
    Process {
        running: Desk.wantGpu
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits", "-l", "2"]
        stdout: SplitParser {
            onRead: l => {
                const p = l.split(",").map(x => Number(x.trim()))
                if (p.length < 4 || isNaN(p[0])) return
                root.vramUsedGb = p[2] / 1024
                root.push({ gpu_usage: p[0], gpu_temp: p[1], gpu_vram: p[3] ? Math.round(100 * p[2] / p[3]) : 0 })
            }
        }
    }

    function speed(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + "M"
        if (b >= 1024) return Math.round(b / 1024) + "K"
        return Math.round(b) + "B"
    }
}
