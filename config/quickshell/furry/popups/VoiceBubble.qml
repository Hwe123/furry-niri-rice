import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// 🐾 🎙 the voice input bubble (furry-rice-voice starts it through `qs ipc call furry voice <wav> <state>`).
// A pill slides up at the bottom while you dictate:
//   rec    a pulsing dot, a live equalizer that follows your voice, a timer
//   busy   a sweeping wave + «Распознаю…»
//   done   the recognized text with ✓, then it fades away (err: the message with !)
// A click stops the recording. It never takes the keyboard: the text still goes to your window.
// The state file holds: rec | busy | done:<text> | err:<message>; it is gone when the dictation is over.
Scope {
    id: vb

    property string wav: ""
    property string stateFile: ""
    property bool active: false
    property string mode: "rec"
    property string text: ""
    property real lvl: 0
    property var hist: []
    property real t: 0
    property bool leaving: false
    readonly property int bars: 34

    function start(audio, st) {
        wav = audio; stateFile = st; mode = "rec"; text = ""; lvl = 0; t = 0; leaving = false
        const h = []; for (let i = 0; i < bars; i++) h.push(0); hist = h
        active = true
    }
    function leave() { if (!leaving) { leaving = true; closeAfter.start() } }
    Timer { id: closeAfter; interval: 450; onTriggered: vb.active = false }
    Timer { interval: 150000; running: vb.active; onTriggered: vb.active = false }    // safety net (recording stops at 2 min)
    Timer { id: hold; onTriggered: vb.leave() }

    // the state written by furry-rice-voice
    Timer {
        interval: 45; repeat: true; running: vb.active && !vb.leaving
        onTriggered: stateReader.running = true
    }
    Process {
        id: stateReader
        command: ["sh", "-c", `cat "$0" 2>/dev/null || echo gone`, vb.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = text
                if (s.startsWith("busy") && vb.mode === "rec") vb.mode = "busy"
                else if ((s.startsWith("done:") || s.startsWith("err:")) && (vb.mode === "rec" || vb.mode === "busy")) {
                    vb.mode = s.startsWith("done:") ? "done" : "err"
                    vb.text = s.slice(s.indexOf(":") + 1).trim()
                    hold.interval = vb.mode === "done" ? 1600 : 2600
                    hold.start()
                } else if (s.trim() === "gone" && !hold.running) vb.leave()
            }
        }
    }
    // how loud the newest ~60 ms of the growing WAV are (16 kHz, 16 bit)
    Process {
        running: vb.active && vb.mode === "rec"
        command: ["sh", "-c", `while sleep 0.06; do tail -c 1920 "$0" 2>/dev/null | od -An -v -td2 | awk '{for(i=1;i<=NF;i++){s+=$i*$i;n++}} END{print (n ? sqrt(s/n)/32768 : 0)}'; done`, vb.wav]
        stdout: SplitParser {
            onRead: line => {
                const rms = parseFloat(line) || 0
                const lv = Math.min(1, Math.pow(rms * 9, 0.7))
                vb.lvl = vb.lvl * 0.5 + lv * 0.5
                vb.hist = vb.hist.slice(1).concat([vb.lvl])
            }
        }
    }

    function stop() { if (mode === "rec") Quickshell.execDetached([Ui.bin + "furry-rice-voice"]) }   // the same as the second Mod+Ctrl+M

    LazyLoader {
        active: vb.active
        PanelWindow {
            id: win
            screen: Ui.focusedScreen
            anchors.bottom: true
            margins.bottom: 70
            implicitWidth: 480; implicitHeight: 112
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "furry-voice"
            BackgroundEffect.blurRegion: Region { item: pill; radius: pill.radius }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            readonly property color accent: vb.mode === "done" ? "#4cf280" : vb.mode === "err" ? Theme.danger : Theme.primary
            FrameAnimation { running: true; onTriggered: vb.t += frameTime }
            readonly property real pulse: 0.5 + 0.5 * Math.sin(vb.t * 4)
            readonly property real glow: 0.25 + 0.5 * (vb.mode === "rec" ? vb.lvl : 0.3 * pulse)

            Rectangle {
                id: pill
                x: 10; width: parent.width - 20; height: 72
                y: 20 + (vb.leaving ? 20 : (1 - Math.min(1, vb.t / 0.35)) * 40)
                opacity: vb.leaving ? 0 : Math.min(1, vb.t / 0.35)
                Behavior on y { enabled: vb.leaving; NumberAnimation { duration: 450 } }
                Behavior on opacity { enabled: vb.leaving; NumberAnimation { duration: 450 } }
                radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.alpha(Qt.tint(Theme.surface, Theme.alpha(win.accent, 0.14)), 0.95) }
                    GradientStop { position: 1; color: Theme.alpha(Theme.surface, 0.95) }
                }
                border.width: 1.6
                border.color: Theme.alpha(win.accent, 0.55 + 0.4 * win.glow)

                // glow around it
                Rectangle {
                    z: -1
                    anchors.fill: parent; anchors.margins: -6
                    radius: height / 2
                    color: "transparent"
                    border.width: 6
                    border.color: Theme.alpha(win.accent, 0.18 * win.glow)
                }

                MouseArea { anchors.fill: parent; cursorShape: vb.mode === "rec" ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: vb.stop() }

                // left: the dot / a spinning ring / ✓ / !
                Item {
                    id: mark
                    width: pill.height; height: pill.height
                    Rectangle {
                        visible: vb.mode === "rec"
                        anchors.centerIn: parent
                        readonly property real r: 9 + 4 * vb.lvl + 1.5 * win.pulse
                        width: (r + 6) * 2; height: width; radius: width / 2
                        color: Theme.alpha(win.accent, 0.25)
                        Rectangle { anchors.centerIn: parent; width: parent.r * 2; height: width; radius: width / 2; color: win.accent }
                    }
                    Canvas {
                        visible: vb.mode === "busy"
                        anchors.centerIn: parent
                        width: 30; height: 30
                        rotation: vb.t * 344
                        onPaint: {
                            const c = getContext("2d"); c.clearRect(0, 0, 30, 30)
                            c.strokeStyle = win.accent; c.lineWidth = 3; c.lineCap = "round"
                            c.beginPath(); c.arc(15, 15, 11, 0, 4.2); c.stroke()
                        }
                    }
                    Rectangle {
                        visible: vb.mode === "done" || vb.mode === "err"
                        anchors.centerIn: parent
                        width: 26; height: 26; radius: 13
                        color: win.accent
                        Text { anchors.centerIn: parent; text: vb.mode === "done" ? "✓" : "!"; color: "#14060c"; font { family: Theme.font; pixelSize: Theme.px(16); weight: Font.Black } }
                    }
                }

                // recording / recognizing: the equalizer, the timer and a hint
                Item {
                    visible: vb.mode === "rec" || vb.mode === "busy"
                    x: pill.height + 4; width: pill.width - x - 24; height: pill.height
                    Row {
                        id: eq
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -4
                        width: parent.width - 56
                        readonly property real step: width / vb.bars
                        Repeater {
                            model: vb.bars
                            Item {
                                required property int index
                                width: eq.step; height: 44
                                readonly property real v: vb.mode === "rec" ? (vb.hist[index] || 0) : 0.25 + 0.25 * Math.sin(vb.t * 7 - index * 0.45)
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.max(2, eq.step * 0.6); height: 4 + parent.v * 40
                                    radius: width / 2
                                    color: Qt.lighter(win.accent, 1 + 0.35 * parent.v)
                                    opacity: 0.55 + 0.45 * parent.v
                                }
                            }
                        }
                    }
                    Text {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: -4 }
                        text: vb.mode === "rec" ? Math.floor(vb.t / 60) + ":" + String(Math.floor(vb.t) % 60).padStart(2, "0") : "…"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Bold }
                    }
                    Text {
                        anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 6 }
                        text: vb.mode === "rec" ? "ГОВОРИ · клик или Mod+Ctrl+M — стоп" : "РАСПОЗНАЮ…"
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(10) }
                    }
                }

                // done / error: the text
                Text {
                    visible: vb.mode === "done" || vb.mode === "err"
                    x: pill.height + 4; width: pill.width - x - 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: vb.text || (vb.mode === "done" ? "Готово" : "Ошибка")
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Bold }
                }
            }
        }
    }
}
