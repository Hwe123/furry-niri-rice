import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services

// 🐾 the Furry Niri Rice bar: floating glass, wallpaper colors, one per monitor
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    margins { top: Theme.barMargin; left: 12; right: 12 }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight + Theme.barMargin
    color: "transparent"
    WlrLayershell.namespace: "furry-bar"   // niri: glass blur + rounded corners (cfg/rules.kdl)
    WlrLayershell.layer: WlrLayer.Top

    function run(...cmd) { Quickshell.execDetached(cmd) }
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    Rectangle {
        id: glass
        anchors.fill: parent
        radius: Theme.barRadius
        color: Theme.alpha(Theme.surface, Theme.barOpacity)
        border.width: 1
        border.color: Theme.primary

        // ── left: 🐾 hub, launcher, language, workspaces, window title ──
        RowLayout {
            anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 6

            Pill {
                onClicked: bar.run(bar.bin + "furry-niri-hub")
                onRightClicked: bar.run(bar.bin + "furry-niri-game", "toggle")
                BarText { text: "🐾"; accent: true; font.pixelSize: Theme.fontSize + 4; font.weight: Font.Black }
            }
            Pill {
                onClicked: bar.run("noctalia", "msg", "panel-toggle", "launcher")
                BarText { text: "󰀻"; accent: true; font.pixelSize: Theme.fontSize + 3 }
            }
            Pill {
                visible: Niri.layouts.length > 1
                onClicked: bar.run(bar.bin + "furry-niri-lang")
                onRightClicked: Niri.nextLayout()
                onWheel: Niri.nextLayout()
                BarText { text: "󰌌"; accent: true }
                BarText { text: Niri.layoutShort }
            }
            Workspaces { output: bar.modelData.name }
            Pill {
                id: titlePill
                // never reaches the clock in the middle
                readonly property real room: Math.max(120, bar.width / 2 - 470)
                visible: Niri.focusedWindow !== null
                implicitWidth: Math.min(title.implicitWidth, room - 20) + 20
                Layout.preferredWidth: implicitWidth
                BarText {
                    id: title
                    text: Niri.focusedWindow ? Niri.focusedWindow.title : ""
                    width: Math.min(implicitWidth, titlePill.room - 20)
                }
            }
        }

        // ── center: clock ──
        Clock { anchors.centerIn: parent }

        // ── right: tray, update, battery, sound, control center, power ──
        RowLayout {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 6

            Tray { barWindow: bar }
            Pill {
                onClicked: bar.run(bar.bin + "furry-niri-update-center")
                onRightClicked: bar.run(bar.bin + "furry-niri-update-center", "--check")
                BarText { text: "󰚰"; accent: true; font.pixelSize: Theme.fontSize + 3 }
            }
            Battery {}
            Volume {}
            Pill {
                onClicked: bar.run("noctalia", "msg", "panel-toggle", "control-center")
                BarText { text: "󰒓"; accent: true; font.pixelSize: Theme.fontSize + 3 }
            }
            Pill {
                onClicked: bar.run("noctalia", "msg", "panel-toggle", "session")
                BarText { text: "⏻"; color: Theme.danger; font.pixelSize: Theme.fontSize + 2 }
            }
        }
    }
}
