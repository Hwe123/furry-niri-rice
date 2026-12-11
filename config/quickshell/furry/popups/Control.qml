import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.services
import qs.ui

// 🐾 control center (Mod+S, clock / ⚙ on the bar): sound, brightness, quick toggles, music, notifications
Popup {
    id: cc
    name: "control"
    side: true
    cardWidth: 440
    cardHeight: 820

    property bool bt: false
    onOpened: { stateProc.running = true; Wifi.refresh(false); RiceState.refresh(); Brightness.refresh(); NightLight.refresh(); body.forceActiveFocus() }

    Process {
        id: stateProc
        command: ["sh", "-c", "echo bt=$(bluetoothctl show 2>/dev/null | sed -n 's/.*Powered: //p' | head -1)"]
        stdout: SplitParser {
            onRead: l => {
                if (l.startsWith("bt=")) cc.bt = l.slice(3).trim() === "yes"
            }
        }
    }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null

    ColumnLayout {
        id: body
        anchors.fill: parent
        spacing: 14
        focus: true
        Keys.onEscapePressed: Ui.close()

        // ── header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Rectangle {
                width: 46; height: 46; radius: 23
                color: Theme.alpha(Theme.primary, 0.25); border.width: 1; border.color: Theme.primary
                Text { anchors.centerIn: parent; text: "󰏩"; color: Theme.primary; font { family: Theme.font; pixelSize: 24 } }
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    text: Quickshell.env("USER")
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
                }
                Text {
                    text: "Furry Rice " + RiceState.version
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: 11 }
                }
            }
            Btn { size: 38; icon: "󰒓"; onClicked: Ui.launch(["noctalia", "msg", "settings-toggle"]) }
            Btn { size: 38; icon: "⏻"; danger: true; onClicked: Ui.show("power") }
        }

        // ── sliders ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sliders.implicitHeight + 20
            radius: 18
            color: Theme.alpha(Theme.surfaceHigh, 0.6)
            ColumnLayout {
                id: sliders
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 2
                Slider {
                    Layout.fillWidth: true
                    icon: Audio.icon
                    value: Audio.muted ? 0 : Audio.volume
                    onMoved: v => Audio.setVolume(v)
                    onIconClicked: Audio.toggleMute()
                }
                Slider {
                    Layout.fillWidth: true
                    visible: Brightness.available
                    icon: "󰃠"
                    value: Brightness.value
                    onMoved: v => Brightness.set(v)
                }
                Slider {
                    Layout.fillWidth: true
                    visible: NightLight.active
                    icon: "󰖔"
                    value: (NightLight.temp - NightLight.minTemp) / (NightLight.maxTemp - NightLight.minTemp)
                    valueText: NightLight.temp + "K"
                    onMoved: v => NightLight.setTemp(NightLight.minTemp + v * (NightLight.maxTemp - NightLight.minTemp))
                    onIconClicked: NightLight.resetTemp()
                }
            }
        }

        // ── quick toggles ──
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: 6
            rowSpacing: 10
            Btn { Layout.alignment: Qt.AlignHCenter; icon: Wifi.enabled ? "󰖩" : "󰖪"; on: Wifi.enabled
                  label: Wifi.active ? (Wifi.active.ssid.length > 10 ? Wifi.active.ssid.slice(0, 9) + "…" : Wifi.active.ssid) : "Wi-Fi ›"
                  onClicked: Ui.show("wifi") }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: cc.bt ? "󰂯" : "󰂲"; label: "Bluetooth"; on: cc.bt
                  onClicked: { cc.bt = !cc.bt; Ui.run(["bluetoothctl", "power", cc.bt ? "on" : "off"]) } }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: Audio.micMuted ? "󰍭" : "󰍬"; label: "Микрофон"; on: !Audio.micMuted
                  onClicked: Audio.toggleMic() }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: Notifs.dnd ? "󰂛" : "󰂚"; label: "Тишина"; on: Notifs.dnd
                  onClicked: Notifs.setDnd(!Notifs.dnd) }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: "󰖔"; label: "Ночной свет"; on: NightLight.active
                  onClicked: NightLight.toggle() }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: "󰊴"; label: "Игры"; on: Game.active
                  onClicked: Game.toggle() }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: "󰹑"; label: "Скриншот"
                  onClicked: { Ui.close(); Ui.run(["sh", "-c", "sleep 0.3; niri msg action screenshot"]) } }
            Btn { Layout.alignment: Qt.AlignHCenter; icon: "󰸉"; label: "Обои"
                  onClicked: Ui.show("walls") }
        }

        // ── music ──
        Rectangle {
            Layout.fillWidth: true
            visible: cc.player !== null
            implicitHeight: 86
            radius: 18
            color: Theme.alpha(Theme.surfaceHigh, 0.6)
            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12
                Rectangle {
                    Layout.preferredWidth: 66; Layout.preferredHeight: 66
                    radius: 12; clip: true; color: Theme.surface
                    Image { anchors.fill: parent; source: cc.player ? cc.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    Text { anchors.centerIn: parent; visible: !cc.player || !cc.player.trackArtUrl; text: "󰝚"; color: Theme.primary; font { family: Theme.font; pixelSize: 28 } }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { Layout.fillWidth: true; text: cc.player ? (cc.player.trackTitle || cc.player.identity) : ""; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
                    Text { Layout.fillWidth: true; text: cc.player ? (cc.player.trackArtist || "") : ""; color: Theme.textDim; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 11 } }
                    Row {
                        spacing: 8
                        Btn { size: 30; icon: "󰒮"; onClicked: if (cc.player) cc.player.previous() }
                        Btn { size: 30; icon: cc.player && cc.player.isPlaying ? "󰏤" : "󰐊"; on: true; onClicked: if (cc.player) cc.player.togglePlaying() }
                        Btn { size: 30; icon: "󰒭"; onClicked: if (cc.player) cc.player.next() }
                    }
                }
            }
        }

        // ── notifications ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: "Уведомления" + (Notifs.history.length ? "  ·  " + Notifs.history.length : "")
                color: Theme.text
                font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
            }
            Rectangle {
                visible: Notifs.dnd
                implicitWidth: dndLbl.implicitWidth + 14
                implicitHeight: 22
                radius: 11
                color: Theme.alpha(Theme.primary, 0.22)
                border.width: 1
                border.color: Theme.primary
                Text {
                    id: dndLbl
                    anchors.centerIn: parent
                    text: "󰂛 Тишина"
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.setDnd(false) }
            }
            Text {
                visible: Notifs.history.length > 0
                text: "Очистить"
                color: Theme.primary
                font { family: Theme.font; pixelSize: 12 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
            }
        }
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: Notifs.history
            boundsBehavior: Flickable.StopAtBounds
            delegate: NotifCard {
                required property var modelData
                width: ListView.view.width
                notif: modelData
                onDone: Notifs.dismiss(modelData)
            }
            Text {
                anchors.centerIn: parent
                visible: Notifs.history.length === 0
                text: "󰏩  Тихо и уютно — новых нет"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: 13 }
            }
        }
    }
}
