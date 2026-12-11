import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 live graph of one or two numbers (CPU + temperature, GPU, RAM + VRAM, network ↓ ↑)
Item {
    id: root
    property var s: ({})
    readonly property string a: s.stat || "cpu_usage"
    readonly property string b: s.stat2 || ""
    readonly property bool isNet: a.startsWith("net")

    readonly property var names: ({
        cpu_usage: "CPU", cpu_temp: "t°", ram_pct: "RAM", gpu_usage: "GPU", gpu_temp: "t°",
        gpu_vram: "VRAM", net_rx: "RX", net_tx: "TX"
    })
    function show(k) {
        const v = Sysmon.now[k] || 0
        if (k.startsWith("net")) return Sysmon.speed(v) + "/с"
        if (k.endsWith("temp")) return Math.round(v) + "°C"
        return Math.round(v) + "%"
    }
    readonly property string title: isNet ? "Сеть" : names[a]
    readonly property string titleIcon: isNet ? "network" : ({ cpu_usage: "cpu", ram_pct: "ram", gpu_usage: "gpu", gpu_vram: "gpu", cpu_temp: "thermometer", gpu_temp: "thermometer" })[a] || ""

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            IconText { icon: root.titleIcon; text: root.title; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            Text { text: (root.isNet ? root.names[root.a] + " " : "") + root.show(root.a); color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold } }
            Text {
                visible: root.b !== ""
                text: "  " + root.names[root.b] + " " + root.show(root.b)
                color: Theme.secondary; font { family: Theme.font; pixelSize: Theme.px(13) }
            }
        }
        Canvas {
            id: cv
            Layout.fillWidth: true
            Layout.fillHeight: true
            property var ha: Sysmon.hist[root.a] || []
            property var hb: root.b ? (Sysmon.hist[root.b] || []) : []
            onHaChanged: requestPaint()
            onHbChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const n = Sysmon.points, w = width, h = height
                let max = 100
                if (root.isNet) max = Math.max(1024, ...ha, ...hb) * 1.15
                // light grid
                ctx.strokeStyle = Theme.alpha(Theme.outline, 0.5)
                ctx.lineWidth = 1
                for (let i = 1; i < 4; i++) { ctx.beginPath(); ctx.moveTo(0, h * i / 4); ctx.lineTo(w, h * i / 4); ctx.stroke() }
                const line = (arr, col, fill) => {
                    if (arr.length < 2) return
                    ctx.beginPath()
                    arr.forEach((v, i) => {
                        const x = w - (arr.length - 1 - i) * w / (n - 1), y = h - Math.min(1, v / max) * (h - 2) - 1
                        i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)
                    })
                    ctx.strokeStyle = col; ctx.lineWidth = 2; ctx.stroke()
                    if (fill) {
                        ctx.lineTo(w, h); ctx.lineTo(w - (arr.length - 1) * w / (n - 1), h); ctx.closePath()
                        ctx.fillStyle = Theme.alpha(col, 0.22); ctx.fill()
                    }
                }
                line(hb, Theme.secondary, false)
                line(ha, Theme.primary, true)
            }
        }
    }
}
