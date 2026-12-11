import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui as UiKit

// ⚔ Terraria Pixel v4.0 HUD Bar: crisp pixel borders, Terraria items on every slot,
// authentic numbered inventory hotbar workspaces, Day/Night watch, Life/Fire/Mana sysmon.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    margins { top: Theme.barMargin; left: 10; right: 10 }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight + Theme.barMargin
    color: "transparent"
    WlrLayershell.namespace: "furry-bar"
    WlrLayershell.layer: WlrLayer.Top

    function run(...cmd) { Quickshell.execDetached(cmd) }
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: 0
        color: Theme.alpha(Theme.panelBlue, Theme.barOpacity)
        border.width: 2
        border.color: Theme.pixelDark

        // Outer Terraria pixel bevel (top/left highlight, bottom/right shadow)
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 }
            height: 2; color: Theme.bevelLight
        }
        Rectangle {
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 }
            height: 2; color: Theme.bevelShadow
        }
        // Subtle pixel gold corner rivets
        Rectangle { width: 4; height: 4; x: 2; y: 2; color: Theme.gold }
        Rectangle { width: 4; height: 4; x: parent.width - 6; y: 2; color: Theme.gold }
        Rectangle { width: 4; height: 4; x: 2; y: parent.height - 6; color: Theme.goldDark }
        Rectangle { width: 4; height: 4; x: parent.width - 6; y: parent.height - 6; color: Theme.goldDark }

        // ── left: Terraria Tree (Hub), Gold Chest (Launcher), Spell Tome (Lang), Hotbar Workspaces, Active Window ──
        RowLayout {
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 5

            Pill {
                onClicked: Ui.toggle("hub")
                onRightClicked: Game.toggle()
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "tree"; size: 20 }
            }
            Pill {
                onClicked: Ui.toggle("launcher")
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "chest"; size: 19 }
            }
            Pill {
                visible: Niri.layouts.length > 1
                onClicked: Ui.toggle("lang")
                onRightClicked: Niri.nextLayout()
                onWheel: Niri.nextLayout()
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "book"; size: 17 }
                BarText { anchors.verticalCenter: parent.verticalCenter; text: Niri.layoutShort; color: Theme.goldBright; font.weight: Font.Bold }
            }
            Workspaces { output: bar.modelData.name }
            Pill {
                id: titlePill
                readonly property real room: Math.max(100, bar.width / 2 - 490)
                visible: Niri.focusedWindow !== null
                implicitWidth: Math.min(title.implicitWidth + 24, room - 16) + 18
                Layout.preferredWidth: implicitWidth
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: (Niri.focusedWindow && Theme.appSprite(Niri.focusedWindow.app_id)) || "slime_mini"; size: 16 }
                BarText {
                    id: title
                    anchors.verticalCenter: parent.verticalCenter
                    text: Niri.focusedWindow ? Niri.focusedWindow.title : ""
                    width: Math.max(40, Math.min(implicitWidth, titlePill.room - 42))
                }
            }
        }

        // ── center: Terraria Day/Night Watch ──
        Clock { anchors.centerIn: parent }

        // ── right: Terra Blade (Game), Torch (Night), Peace Candle (DND), Life/Fire/Mana Sysmon, Tray, Fallen Star (Update), Battery, Harp (Volume), Wrench (Control), Tombstone (Power) ──
        RowLayout {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 5

            Pill {
                visible: Game.active
                active: true
                onClicked: Game.toggle()
                onRightClicked: Ui.toggle("hub")
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "terra_blade"; size: 18 }
                BarText { anchors.verticalCenter: parent.verticalCenter; text: "ИГРЫ"; color: "#1a1004"; font.weight: Font.Bold; style: Text.Normal }
            }
            Pill {
                visible: NightLight.active
                onClicked: NightLight.toggle()
                onRightClicked: Ui.toggle("control")
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "torch"; size: 18 }
            }
            Pill {
                visible: Notifs.dnd
                onClicked: Notifs.setDnd(false)
                onRightClicked: Ui.toggle("control")
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "peace_candle"; size: 18 }
            }
            SysmonPill {}
            Tray { barWindow: bar }
            Pill {
                onClicked: Ui.toggle("update")
                onRightClicked: { Ui.show("update"); Updates.check() }
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "fallen_star"; size: 18 }
            }
            Battery {}
            Volume {}
            Pill {
                onClicked: Ui.toggle("control")
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "wrench"; size: 18 }
            }
            Pill {
                onClicked: Ui.toggle("power")
                UiKit.PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "tombstone"; size: 18 }
            }
        }
    }
}
