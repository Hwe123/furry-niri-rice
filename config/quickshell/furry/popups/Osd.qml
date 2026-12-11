import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui

// ⚔ Terraria pixel-art OSD (volume / brightness / keyboard layout)
PanelWindow {
    id: osd
    property string spriteIcon: "harp"
    property string text: ""
    property real value: -1
    property bool armed: false

    screen: Ui.focusedScreen
    anchors.top: true
    margins.top: Theme.barHeight + Theme.barMargin * 3
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 320
    implicitHeight: 54
    color: "transparent"
    visible: false
    WlrLayershell.namespace: "furry-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    function show(sp, txt, v) {
        if (!armed) return
        spriteIcon = sp; text = txt; value = v
        visible = true; hide.restart()
        card.opacity = 1
    }

    Timer { interval: 2500; running: true; onTriggered: osd.armed = true }
    Timer { id: hide; interval: 1400; onTriggered: osd.visible = false }

    Connections {
        target: Audio
        function onVolumeChanged() { osd.show(Audio.muted ? "harp_muted" : "harp", "", Audio.volume) }
        function onMutedChanged() { osd.show(Audio.muted ? "harp_muted" : "harp", Audio.muted ? "Звук выключен" : "", Audio.muted ? -1 : Audio.volume) }
        function onMicMutedChanged() { osd.show(Audio.micMuted ? "peace_candle" : "harp", Audio.micMuted ? "Микрофон выключен" : "Микрофон включён", -1) }
    }
    Connections {
        target: Brightness
        function onChangedByUser() { osd.show("sun", "", Brightness.value) }
    }
    Connections {
        target: Niri
        function onLayoutIndexChanged() {
            const n = Niri.layouts[Niri.layoutIndex] || ""
            osd.show("book", Niri.layoutShort + (n ? "  ·  " + n : ""), -1)
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 0
        color: Theme.alpha(Theme.panelBlue, 0.94)
        border.width: 2
        border.color: Theme.gold
        Behavior on opacity { NumberAnimation { duration: 110 } }

        Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 } height: 2; color: Theme.bevelLight }
        Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 } height: 2; color: Theme.bevelShadow }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12
            PixelIcon { name: osd.spriteIcon; size: 24 }
            Rectangle {
                visible: osd.value >= 0
                Layout.fillWidth: true
                height: 12; radius: 0
                color: "#0e1226"
                border.width: 2; border.color: Theme.pixelDark
                Rectangle {
                    x: 2; y: 2
                    width: Math.max(0, Math.round((parent.width - 4) * Math.min(1, Math.max(0, osd.value))))
                    height: parent.height - 4; radius: 0
                    color: Theme.gold
                    Behavior on width { NumberAnimation { duration: 80 } }
                    Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right } height: 2; color: Theme.goldBright }
                }
            }
            Text {
                Layout.fillWidth: osd.value < 0
                text: osd.value >= 0 ? Math.round(osd.value * 100) + "%" : osd.text
                color: Theme.goldBright
                elide: Text.ElideRight
                horizontalAlignment: osd.value < 0 ? Text.AlignHCenter : Text.AlignRight
                font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Bold }
                style: Text.Outline; styleColor: Theme.pixelDark
            }
        }
    }
}
