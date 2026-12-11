// 🐾 paw intro at login (~4 s), click or any key skips it. Started by furry-niri-intro:
//   qs -p ~/.config/quickshell/furry/intro.qml
// A separate small process, so it does not depend on the bar being up.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

ShellRoot {
    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "black"
        WlrLayershell.namespace: "furry-intro"   // autostart.kdl waits for this layer
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        readonly property real total: 4.2
        readonly property string title: "♥ FURRY NIRI RICE ♥"
        readonly property string slogan: {
            const d = new Date(), m = d.getMonth() + 1, day = d.getDate()
            return (m === 12 && day === 31) || (m === 1 && day === 1)
                ? "HAPPY NEW YEAR, FLUFFBALL" : "STAY SOFT · STAY WILD"
        }
        property real t: 0
        readonly property real fade: 1 - ease((t - (total - 0.6)) / 0.6)
        readonly property real fs: Math.max(28, width / 34)
        readonly property real cx: width / 2
        readonly property real cy: height * 0.40
        readonly property real titleY: cy + 200
        readonly property real sloganStart: 0.9 + title.length * 0.09 + 0.15

        function ease(x) { return 1 - Math.pow(1 - Math.max(0, Math.min(1, x)), 3) }

        FrameAnimation {
            running: true
            onTriggered: {
                win.t = elapsedTime
                if (win.t >= win.total) Qt.quit()
            }
        }
        // safety net: the overlay must never stay on screen
        Timer { interval: 5200; running: true; onTriggered: Qt.quit() }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: Qt.quit()

            // slow heartbeat glow
            Shape {
                anchors.fill: parent
                opacity: (0.55 + 0.25 * (0.5 + 0.5 * Math.sin(win.t * 3.2))) * win.fade * win.ease(win.t / 0.8)
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: win.cx; centerY: win.height * 0.42
                        focalX: centerX; focalY: centerY
                        centerRadius: Math.max(win.width, win.height) * 0.6
                        GradientStop { position: 0; color: Qt.rgba(Theme.primary.r * 0.35, Theme.primary.g * 0.35, Theme.primary.b * 0.35, 1) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                    PathRectangle { width: win.width; height: win.height }
                }
            }

            // embers rising
            Repeater {
                model: 140
                Rectangle {
                    readonly property real ex: Math.random()
                    readonly property real ey: Math.random()
                    readonly property real speed: 0.3 + Math.random() * 0.9
                    readonly property real size: 1 + Math.random() * 2.5
                    readonly property real phase: Math.random() * 6.3
                    width: size * 2; height: width; radius: size
                    color: Qt.lighter(Theme.primary, 1 + size / 7)
                    x: (ex + 0.01 * Math.sin(win.t * 2 + phase)) * win.width - size
                    y: (((ey - win.t * speed * 0.12) % 1) + 1) % 1 * win.height - size
                    opacity: 0.8 * (0.35 + 0.65 * Math.abs(Math.sin(win.t * 3 + phase))) * win.fade * win.ease(win.t / 0.6)
                }
            }

            // paw spins and grows in, then breathes
            Image {
                readonly property real p: win.ease(win.t / 1.1)
                source: "file://" + (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/noctalia/stickers/furry-paw.png"
                width: 260; height: 260
                fillMode: Image.PreserveAspectFit
                x: win.cx - width / 2
                y: win.cy - height / 2
                rotation: (1 - p) * -137.5
                scale: (0.35 + 0.65 * p) * (win.t > 1.1 ? 1 + 0.03 * Math.sin(win.t * 4) : 1)
                opacity: p * win.fade
            }

            // title types in letter by letter with a glitch flicker
            Row {
                x: win.cx - width / 2
                y: win.titleY - win.fs
                spacing: win.fs * 0.55
                Repeater {
                    model: win.title.length
                    Item {
                        id: letter
                        required property int index
                        readonly property string ch: win.title.charAt(index)
                        readonly property real age: win.t - (0.9 + index * 0.09)
                        readonly property bool split: Math.random() > 0.5
                        readonly property real jit: age >= 0 && age < 0.25
                            ? (Math.random() - 0.5) * 14 * (0.25 - age) / 0.25 : 0
                        width: base.implicitWidth
                        height: base.implicitHeight
                        opacity: age < 0 ? 0 : win.ease(age / 0.25) * win.fade

                        Text {
                            x: letter.jit - 3; color: "#33ccff"; opacity: 0.6; visible: letter.split && letter.age < 0.25
                            text: letter.ch === " " ? "\u00a0" : letter.ch
                            font.family: "Sans"; font.bold: true; font.pixelSize: win.fs
                        }
                        Text {
                            id: base
                            x: letter.jit; color: Theme.primary
                            text: letter.ch === " " ? "\u00a0" : letter.ch
                            font.family: "Sans"; font.bold: true; font.pixelSize: win.fs
                        }
                        Text {
                            x: letter.jit; color: "white"; opacity: Math.max(0, (0.12 - letter.age) / 0.12)
                            text: letter.ch === " " ? "\u00a0" : letter.ch
                            font.family: "Sans"; font.bold: true; font.pixelSize: win.fs
                        }
                    }
                }
            }

            // slogan
            Text {
                readonly property int n: Math.max(0, Math.min(win.slogan.length, Math.floor((win.t - win.sloganStart) / 0.035)))
                function spaced(s) { return s.split("").join(" ") }
                x: win.cx - full.advanceWidth / 2
                y: win.titleY + win.fs * 0.7
                text: spaced(win.slogan.slice(0, n)) + (n < win.slogan.length && Math.floor(win.t * 8) % 2 ? "|" : "")
                visible: win.t >= win.sloganStart
                color: "#d9a1a8"
                opacity: win.fade
                font.family: "Sans"; font.italic: true; font.pixelSize: win.fs * 0.42
                TextMetrics { id: full; font: parent.font; text: parent.spaced(win.slogan) }
            }

            // line sweeping out from the middle
            Rectangle {
                readonly property real half: win.ease((win.t - win.sloganStart) / 0.7) * win.width * 0.32
                x: win.cx - half
                y: win.titleY + win.fs * 1.55
                width: half * 2; height: 2
                visible: win.t >= win.sloganStart
                color: Theme.primary
                opacity: 0.9 * win.fade
            }

            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
        }
    }
}
