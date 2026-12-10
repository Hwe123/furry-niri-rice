import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services

// 🐾 on-screen display under the bar: volume, microphone, brightness, keyboard language.
// (Caps/Num/Scroll Lock are not shown: the language switch used to light Scroll Lock.)
PanelWindow {
    id: osd
    property string icon: ""
    property string text: ""
    property real value: -1          // 0..1 shows a bar, -1 only text
    property bool armed: false       // no pop-up for the values read at start

    screen: Ui.focusedScreen
    anchors.top: true
    margins.top: Theme.barHeight + Theme.barMargin * 3
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 300
    implicitHeight: 56
    color: "transparent"
    visible: false
    WlrLayershell.namespace: "furry-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    function show(ic, txt, v) {
        if (!armed) return
        icon = ic; text = txt; value = v
        visible = true; hide.restart()
        card.opacity = 1
    }

    Timer { interval: 2500; running: true; onTriggered: osd.armed = true }
    Timer { id: hide; interval: 1400; onTriggered: osd.visible = false }

    Connections {
        target: Audio
        function onVolumeChanged() { osd.show(Audio.icon, "", Audio.volume) }
        function onMutedChanged() { osd.show(Audio.icon, Audio.muted ? "Звук выключен" : "", Audio.muted ? -1 : Audio.volume) }
        function onMicMutedChanged() { osd.show(Audio.micMuted ? "󰍭" : "󰍬", Audio.micMuted ? "Микрофон выключен" : "Микрофон включён", -1) }
    }
    Connections {
        target: Brightness
        function onChangedByUser() { osd.show("󰃠", "", Brightness.value) }
    }
    Connections {
        target: Niri
        function onLayoutIndexChanged() {
            const n = Niri.layouts[Niri.layoutIndex] || ""
            osd.show("󰌌", Niri.layoutShort + (n ? "  ·  " + n : ""), -1)
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: height / 2
        color: Theme.alpha(Theme.surface, 0.88)
        border.width: 1
        border.color: Theme.primary
        Behavior on opacity { NumberAnimation { duration: 120 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 12
            Text {
                text: osd.icon
                color: Theme.primary
                font { family: Theme.font; pixelSize: 22 }
            }
            Rectangle {
                visible: osd.value >= 0
                Layout.fillWidth: true
                height: 8; radius: 4
                color: Theme.alpha(Theme.surfaceHigh, 0.9)
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, osd.value)); height: parent.height; radius: 4
                    Behavior on width { NumberAnimation { duration: 90 } }
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.primary }
                        GradientStop { position: 1; color: Theme.secondary }
                    }
                }
            }
            Text {
                Layout.fillWidth: osd.value < 0
                text: osd.value >= 0 ? Math.round(osd.value * 100) + "%" : osd.text
                color: Theme.onSurface
                elide: Text.ElideRight
                horizontalAlignment: osd.value < 0 ? Text.AlignHCenter : Text.AlignRight
                font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
            }
        }
    }
}
