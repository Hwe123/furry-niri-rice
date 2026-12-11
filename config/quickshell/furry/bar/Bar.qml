import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services

// 🐾 the Furry Rice bar: floating glass, wallpaper colors, one per monitor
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
                onClicked: Ui.toggle("hub")
                onRightClicked: Game.toggle()
                BarText { text: "󰏩"; accent: true; font.pixelSize: Theme.fontSize + 6 }   // a paw glyph (not the emoji): takes the wallpaper colour
            }
            Pill {
                onClicked: Ui.toggle("launcher")
                BarText { text: "󰀻"; accent: true; font.pixelSize: Theme.fontSize + 3 }
            }
            Pill {
                visible: Niri.layouts.length > 1
                onClicked: Ui.toggle("lang")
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

        // ── right: game mode, night/dnd status, sysmon, tray, update, battery, sound, control center, power ──
        RowLayout {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 6

            Pill {
                visible: Game.active
                active: true
                onClicked: Game.toggle()
                onRightClicked: Ui.toggle("hub")
                BarText { text: "󰊴"; color: Theme.textOnPrimary; font.pixelSize: Theme.fontSize + 2 }
                BarText { text: "Игры"; color: Theme.textOnPrimary; font.weight: Font.Bold }
            }
            Pill {
                visible: NightLight.active
                onClicked: NightLight.toggle()
                onRightClicked: Ui.toggle("control")
                BarText { text: "󰖔"; accent: true; font.pixelSize: Theme.fontSize + 2 }
            }
            Pill {
                visible: Notifs.dnd
                onClicked: Notifs.setDnd(false)
                onRightClicked: Ui.toggle("control")
                BarText { text: "󰂛"; accent: true; font.pixelSize: Theme.fontSize + 2 }
            }
            SysmonPill {}
            Tray { barWindow: bar }
            Pill {
                onClicked: Ui.toggle("update")
                onRightClicked: { Ui.show("update"); Updates.check() }
                BarText { text: "󰚰"; accent: true; font.pixelSize: Theme.fontSize + 3 }
            }
            Battery {}
            Volume {}
            Pill {
                onClicked: Ui.toggle("control")
                BarText { text: "󰒓"; accent: true; font.pixelSize: Theme.fontSize + 3 }
            }
            Pill {
                onClicked: Ui.toggle("power")
                BarText { text: "⏻"; color: Theme.danger; font.pixelSize: Theme.fontSize + 2 }
            }
        }
    }
}
