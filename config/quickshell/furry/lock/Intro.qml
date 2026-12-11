import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// 🐾 the paw intro when you log in (~4 s; a click or any key skips it).
// The paw spins in out of the dark, sparks rise, the title types itself in letter by letter with a glitch
// flicker, the slogan follows, a line sweeps out — then it all fades into the desktop.
// Shown once per login (a flag in $XDG_RUNTIME_DIR), unless ~/.config/furry-niri/intro-off exists.
// `qs -c furry ipc call furry intro on|off|play`
Scope {
    id: intro

    property bool playing: false
    readonly property real total: 4.2
    readonly property string title: "♥ FURRY NIRI RICE ♥"
    readonly property string slogan: {
        const d = new Date()
        return (d.getMonth() === 11 && d.getDate() === 31) || (d.getMonth() === 0 && d.getDate() === 1)
            ? "HAPPY NEW YEAR, FLUFFBALL" : "STAY SOFT · STAY WILD"
    }
    readonly property string cfg: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
    readonly property string flag: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/furry-niri-intro.shown"

    function play() { playing = true }
    function setOn(on) {
        Quickshell.execDetached(["sh", "-c", on ? `rm -f "$0/furry-niri/intro-off"` : `mkdir -p "$0/furry-niri"; : > "$0/furry-niri/intro-off"`, cfg])
        RiceState.intro = on
    }

    // at the shell's first start in this session
    Process {
        running: true
        command: ["sh", "-c", `[ -e "$1" ] && exit 0; : > "$1"; [ -e "$0/furry-niri/intro-off" ] || echo PLAY`, intro.cfg, intro.flag]
        stdout: StdioCollector { onStreamFinished: if (text.includes("PLAY")) intro.play() }
    }

    function ease(x) { x = Math.max(0, Math.min(1, x)); return 1 - Math.pow(1 - x, 3) }

    Variants {
        model: intro.playing ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "furry-intro"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property real t: 0
            readonly property real fade: 1 - intro.ease((t - (intro.total - 0.6)) / 0.6)
            readonly property color accent: Theme.primary
            readonly property real fs: Math.max(28, width / 34)
            readonly property real titleY: height * 0.40 + 200

            FrameAnimation {
                running: true
                onTriggered: {
                    win.t += frameTime
                    if (win.t >= intro.total) intro.playing = false
                }
            }
            Timer { interval: (intro.total + 1) * 1000; running: true; onTriggered: intro.playing = false }   // safety net

            Item {
                anchors.fill: parent
                focus: true
                Keys.onPressed: intro.playing = false
                MouseArea { anchors.fill: parent; onClicked: intro.playing = false }

                Rectangle { anchors.fill: parent; color: "black"; opacity: Math.min(1, win.fade * 1.4) }

                // the heartbeat glow and the rising sparks
                Canvas {
                    id: sky
                    anchors.fill: parent
                    opacity: win.fade
                    property var sparks: {
                        const a = []
                        for (let i = 0; i < 140; i++) a.push([Math.random(), Math.random(), 0.3 + Math.random() * 0.9, 1 + Math.random() * 2.5, Math.random() * 6.3])
                        return a
                    }
                    Connections { target: win; function onTChanged() { sky.requestPaint() } }
                    onPaint: {
                        const ctx = getContext("2d"), w = width, h = height, t = win.t, c = win.accent
                        ctx.clearRect(0, 0, w, h)
                        const beat = 0.5 + 0.5 * Math.sin(t * 3.2)
                        const g = ctx.createRadialGradient(w / 2, h * 0.42, 0, w / 2, h * 0.42, Math.max(w, h) * 0.6)
                        g.addColorStop(0, Qt.rgba(c.r * 0.35, c.g * 0.35, c.b * 0.35, (0.55 + 0.25 * beat) * intro.ease(t / 0.8)))
                        g.addColorStop(1, Qt.rgba(0, 0, 0, 0))
                        ctx.fillStyle = g
                        ctx.fillRect(0, 0, w, h)
                        for (const e of sparks) {
                            const y = ((e[1] - t * e[2] * 0.12) % 1 + 1) % 1
                            const x = e[0] + 0.01 * Math.sin(t * 2 + e[4])
                            const a = (0.35 + 0.65 * Math.abs(Math.sin(t * 3 + e[4]))) * intro.ease(t / 0.6)
                            const lift = 0.35 * (e[3] / 3.5)
                            ctx.fillStyle = Qt.rgba(Math.min(1, c.r + lift), Math.min(1, c.g + lift), Math.min(1, c.b + lift), a * 0.8)
                            ctx.beginPath(); ctx.arc(x * w, y * h, e[3], 0, 6.283); ctx.fill()
                        }
                    }
                }

                // the paw: spins and grows in, then breathes
                Image {
                    readonly property real p: intro.ease(win.t / 1.1)
                    source: "file://" + intro.cfg + "/noctalia/stickers/furry-paw.png"
                    sourceSize: Qt.size(260, 260)
                    width: 260; height: 260
                    fillMode: Image.PreserveAspectFit
                    x: win.width / 2 - width / 2
                    y: win.height * 0.40 - height / 2
                    rotation: (1 - p) * -137
                    scale: (0.35 + 0.65 * p) * (win.t > 1.1 ? 1 + 0.03 * Math.sin(win.t * 4) : 1)
                    opacity: p * win.fade
                    smooth: true
                }

                // the title types in letter by letter, each with a glitch flicker as it lands
                Row {
                    id: titleRow
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: win.titleY - win.fs
                    spacing: win.fs * 0.55
                    Repeater {
                        model: intro.title.length
                        Item {
                            id: ch
                            required property int index
                            readonly property real age: win.t - (0.9 + index * 0.09)
                            readonly property real a: age < 0 ? 0 : intro.ease(age / 0.25) * win.fade
                            readonly property bool glitchy: (index * 7919 % 13) > 6
                            readonly property real jit: age >= 0 && age < 0.25 ? (Math.random() - 0.5) * 14 * (0.25 - age) / 0.25 : 0
                            width: letter.implicitWidth; height: letter.implicitHeight
                            Text {   // chromatic split while it lands
                                x: ch.jit - 3
                                visible: ch.glitchy && ch.age >= 0 && ch.age < 0.25
                                text: intro.title[ch.index]; color: Qt.rgba(0.2, 0.8, 1.0, ch.a * 0.6)
                                font { family: "Sans"; pixelSize: win.fs; weight: Font.Bold }
                            }
                            Text {
                                id: letter
                                x: ch.jit
                                text: intro.title[ch.index]
                                color: Qt.tint(Qt.rgba(win.accent.r, win.accent.g, win.accent.b, ch.a), Qt.rgba(1, 1, 1, ch.age >= 0 && ch.age < 0.12 ? (0.12 - ch.age) / 0.12 : 0))
                                font { family: "Sans"; pixelSize: win.fs; weight: Font.Bold }
                            }
                        }
                    }
                }

                // the slogan, then a line sweeping out from the middle
                Text {
                    id: fullSlogan
                    visible: false
                    text: intro.slogan.split("").join(" ")
                    font: slogan.font
                }
                Text {
                    id: slogan
                    readonly property real start: 0.9 + intro.title.length * 0.09 + 0.15
                    readonly property int n: win.t < start ? 0 : Math.min(intro.slogan.length, Math.floor((win.t - start) / 0.035))
                    x: (win.width - fullSlogan.implicitWidth) / 2    // centred on the whole line, so it types left to right
                    y: win.titleY + win.fs * 1.1 - win.fs * 0.42
                    text: intro.slogan.slice(0, n).split("").join(" ") + (n > 0 && n < intro.slogan.length && Math.floor(win.t * 8) % 2 ? "|" : "")
                    color: Qt.rgba(0.85, 0.75, 0.8, win.fade)
                    font { family: "Sans"; pixelSize: win.fs * 0.42; italic: true }
                }
                Rectangle {
                    readonly property real start: 0.9 + intro.title.length * 0.09 + 0.15
                    readonly property real lw: win.t < start ? 0 : intro.ease((win.t - start) / 0.7) * win.width * 0.32
                    x: win.width / 2 - lw; width: lw * 2; height: 2
                    y: win.titleY + win.fs * 1.55
                    color: win.accent
                    opacity: 0.9 * win.fade
                }
            }
        }
    }
}
