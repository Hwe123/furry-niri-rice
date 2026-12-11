import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 live hardware monitor popup (click on the Sysmon bar pill): CPU, NVIDIA GPU, RAM, Network
Popup {
    id: panel
    name: "sysmon"
    side: true
    cardWidth: 440
    cardHeight: 670

    onOpened: body.forceActiveFocus()

    component GraphCard: Rectangle {
        id: cardItem
        property string icon: ""
        property string title: ""
        property string mainVal: ""
        property string subVal: ""
        property string subDetail: ""
        property string statA: "cpu_usage"
        property string statB: ""
        property bool isNet: false
        property real barPct: -1   // >= 0: show a thin usage bar instead of second line

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 18
        color: Theme.alpha(Theme.surfaceHigh, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.outline, 0.55)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: cardItem.icon
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: Theme.px(16) }
                }
                Text {
                    text: cardItem.title
                    color: Theme.text
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold }
                }
                Text {
                    text: cardItem.mainVal
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold }
                }
                Text {
                    visible: cardItem.subVal !== ""
                    text: cardItem.subVal
                    color: Theme.secondary
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold }
                }
            }

            Text {
                visible: cardItem.subDetail !== ""
                text: cardItem.subDetail
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(11) }
            }

            // optional progress bar (e.g. RAM / VRAM)
            Rectangle {
                visible: cardItem.barPct >= 0
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: Theme.alpha(Theme.surface, 0.7)
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, cardItem.barPct / 100))
                    height: parent.height
                    radius: 3
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.primary }
                        GradientStop { position: 1; color: Theme.secondary }
                    }
                    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                }
            }

            Canvas {
                id: cv
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 54
                property var ha: Sysmon.hist[cardItem.statA] || []
                property var hb: cardItem.statB ? (Sysmon.hist[cardItem.statB] || []) : []
                onHaChanged: requestPaint()
                onHbChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const n = Sysmon.points, w = width, h = height
                    if (w <= 0 || h <= 0) return
                    let max = 100
                    if (cardItem.isNet) max = Math.max(1024, ...ha, ...hb) * 1.15
                    ctx.strokeStyle = Theme.alpha(Theme.outline, 0.45)
                    ctx.lineWidth = 1
                    for (let i = 1; i < 4; i++) {
                        ctx.beginPath(); ctx.moveTo(0, h * i / 4); ctx.lineTo(w, h * i / 4); ctx.stroke()
                    }
                    const drawLine = (arr, col, fill) => {
                        if (arr.length < 2) return
                        ctx.beginPath()
                        arr.forEach((v, i) => {
                            const x = w - (arr.length - 1 - i) * w / (n - 1)
                            const y = h - Math.min(1, v / max) * (h - 2) - 1
                            i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)
                        })
                        ctx.strokeStyle = col; ctx.lineWidth = 2; ctx.stroke()
                        if (fill) {
                            ctx.lineTo(w, h)
                            ctx.lineTo(w - (arr.length - 1) * w / (n - 1), h)
                            ctx.closePath()
                            ctx.fillStyle = Theme.alpha(col, 0.22)
                            ctx.fill()
                        }
                    }
                    drawLine(hb, Theme.secondary, false)
                    drawLine(ha, Theme.primary, true)
                }
            }
        }
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        spacing: 12
        focus: true
        Keys.onEscapePressed: Ui.close()

        // ── header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Rectangle {
                width: 44; height: 44; radius: 22
                color: Theme.alpha(Theme.primary, 0.25); border.width: 1; border.color: Theme.primary
                Text { anchors.centerIn: parent; text: "󰍛"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(22) } }
            }
            ColumnLayout {
                spacing: 1
                Layout.fillWidth: true
                Text {
                    text: "Монитор системы"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(16); weight: Font.Bold }
                }
                Text {
                    text: (Sysmon.gpuReady ? Sysmon.gpuName + "  ·  " : "") + (Game.active ? "🎮 Игровой режим" : "Живые графики")
                    color: Game.active ? Theme.primary : Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Btn {
                size: 38; icon: "󰊴"; on: Game.active
                onClicked: Game.toggle()
            }
            Btn {
                size: 38; icon: "󰆍"
                onClicked: Ui.launch(["kitty", "-e", "btop"])
            }
        }

        GraphCard {
            icon: "󰻠"
            title: "Процессор"
            mainVal: Math.round(Sysmon.now.cpu_usage || 0) + "%"
            subVal: (Sysmon.now.cpu_temp || 0) > 0 ? ("·  󰔏 " + Math.round(Sysmon.now.cpu_temp) + "°C") : ""
            statA: "cpu_usage"
            statB: "cpu_temp"
        }

        GraphCard {
            visible: Sysmon.gpuReady
            icon: "󰢮"
            title: Sysmon.gpuName
            mainVal: Math.round(Sysmon.now.gpu_usage || 0) + "%"
            subVal: "·  󰔏 " + Math.round(Sysmon.now.gpu_temp || 0) + "°C"
            subDetail: "VRAM: " + Sysmon.vramUsedGb.toFixed(1) + " / " + Sysmon.vramTotalGb.toFixed(1) + " ГБ (" + Math.round(Sysmon.now.gpu_vram || 0) + "%)"
            statA: "gpu_usage"
            statB: "gpu_temp"
            barPct: Sysmon.now.gpu_vram || 0
        }

        GraphCard {
            icon: "󰍛"
            title: "Оперативная память"
            mainVal: Math.round(Sysmon.now.ram_pct || 0) + "%"
            subVal: Sysmon.ramTotalGb > 0 ? ("·  " + Sysmon.ramUsedGb.toFixed(1) + " / " + Sysmon.ramTotalGb.toFixed(1) + " ГБ") : ""
            statA: "ram_pct"
            barPct: Sysmon.now.ram_pct || 0
        }

        GraphCard {
            icon: "󰛳"
            title: "Сеть"
            mainVal: "󰇚 " + Sysmon.speed(Sysmon.now.net_rx || 0) + "/с"
            subVal: "󰕒 " + Sysmon.speed(Sysmon.now.net_tx || 0) + "/с"
            statA: "net_rx"
            statB: "net_tx"
            isNet: true
        }
    }
}
