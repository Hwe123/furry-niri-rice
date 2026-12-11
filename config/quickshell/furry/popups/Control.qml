import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.services
import qs.ui

// 🐾 compact furry-styled control center (Mod+S, ⚙ on the bar):
// fox-ear paw header, compact squircle toggles, slim sliders, mini player, adaptive notification tray.
Popup {
    id: cc
    name: "control"
    side: true
    cardWidth: 386
    cardHeight: Math.min(720, Math.max(320, body.implicitHeight + 44))

    property bool bt: false
    onOpened: {
        stateProc.running = true
        Wifi.refresh(false)
        RiceState.refresh()
        Brightness.refresh()
        NightLight.refresh()
        body.forceActiveFocus()
    }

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
    readonly property var quickItems: [
        { icon: Wifi.enabled ? "wifi" : "wifi_off", label: Wifi.active ? (Wifi.active.ssid.length > 8 ? Wifi.active.ssid.slice(0, 7) + "…" : Wifi.active.ssid) : "Wi-Fi", on: Wifi.enabled, act: "wifi" },
        { icon: cc.bt ? "bt" : "bt_off", label: "Bluetooth", on: cc.bt, act: "bt" },
        { icon: Audio.micMuted ? "mic_off" : "mic", label: "Микрофон", on: !Audio.micMuted, act: "mic" },
        { icon: Notifs.dnd ? "bell_off" : "bell", label: "Тишина", on: Notifs.dnd, act: "dnd" },
        { icon: "moon", label: "Ночь", on: NightLight.active, act: "night" },
        { icon: "gamepad", label: "Игры", on: Game.active, act: "game" },
        { icon: "camera", label: "Скрин", on: false, act: "shot" },
        { icon: "picture", label: "Обои", on: false, act: "walls" }
    ]

    function triggerQuick(act) {
        if (act === "wifi") Ui.show("wifi")
        else if (act === "bt") { cc.bt = !cc.bt; Ui.run(["bluetoothctl", "power", cc.bt ? "on" : "off"]) }
        else if (act === "mic") Audio.toggleMic()
        else if (act === "dnd") Notifs.setDnd(!Notifs.dnd)
        else if (act === "night") NightLight.toggle()
        else if (act === "game") Game.toggle()
        else if (act === "shot") { Ui.close(); Ui.run(["sh", "-c", "sleep 0.3; noctalia msg screenshot-region --copy-to-clipboard --save-to-file --no-annotate"]) }
        else if (act === "walls") Ui.show("walls")
    }

    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: 10
        focus: true
        Keys.onEscapePressed: Ui.close()

        // ── Terraria Pixel v4.0 header with Boss Head medallion ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 62
            radius: 0
            color: Theme.alpha(Theme.slotBlue, 0.88)
            border.width: 2
            border.color: Theme.gold
            clip: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 10

                // Terraria Boss Head medallion (click = switch boss!)
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: 0
                    color: Theme.alpha("#141a33", 0.95)
                    border.width: 2
                    border.color: Theme.goldBright
                    PixelIcon {
                        anchors.centerIn: parent
                        name: Terraria.boss.head
                        size: 32
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Terraria.nextBoss() }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Row {
                        spacing: 6
                        Text {
                            text: Quickshell.env("USER")
                            color: Theme.goldBright
                            font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Bold }
                            style: Text.Outline; styleColor: Theme.pixelDark
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: verTxt.implicitWidth + 10; height: 18; radius: 0
                            color: Theme.alpha(Theme.gold, 0.25)
                            border.width: 1; border.color: Theme.gold
                            Text {
                                id: verTxt
                                anchors.centerIn: parent
                                text: RiceState.version || "v4.0.0"
                                color: Theme.goldBright
                                font { family: Theme.font; pixelSize: Theme.px(10); weight: Font.Bold }
                            }
                        }
                    }
                    IconText {
                        icon: Game.active ? "gamepad" : NightLight.active ? "flame" : Notifs.dnd ? "peace_candle" : Terraria.boss.head
                        text: Game.active ? "Игровой режим"
                              : NightLight.active ? ("Ночной свет · " + NightLight.temp + "K")
                              : Notifs.dnd ? "Тихий режим"
                              : Terraria.boss.name
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(11) }
                    }
                }

                Btn { size: 32; icon: "paw"; onClicked: Ui.show("hub") }
                Btn { size: 32; icon: "wrench"; onClicked: Ui.launch(["noctalia", "msg", "settings-toggle"]) }
                Btn { size: 32; icon: "power"; danger: true; onClicked: Ui.show("power") }
            }
        }

        // ── compact sliders ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sliders.implicitHeight + 14
            radius: 0
            color: Theme.alpha(Theme.slotBlue, 0.78)
            border.width: 2
            border.color: Theme.pixelDark
            ColumnLayout {
                id: sliders
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 7; leftMargin: 10; rightMargin: 10 }
                spacing: 0
                Slider {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    icon: Audio.icon
                    value: Audio.muted ? 0 : Audio.volume
                    onMoved: v => Audio.setVolume(v)
                    onIconClicked: Audio.toggleMute()
                }
                Slider {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    visible: Brightness.available
                    icon: "sun"
                    value: Brightness.value
                    onMoved: v => Brightness.set(v)
                }
                Slider {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    visible: NightLight.active
                    icon: "moon"
                    value: (NightLight.temp - NightLight.minTemp) / (NightLight.maxTemp - NightLight.minTemp)
                    valueText: NightLight.temp + "K"
                    onMoved: v => NightLight.setTemp(NightLight.minTemp + v * (NightLight.maxTemp - NightLight.minTemp))
                    onIconClicked: NightLight.resetTemp()
                }
            }
        }

        // ── compact 4x2 furry quick toggles ──
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: 7
            rowSpacing: 7

            Repeater {
                model: cc.quickItems
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    readonly property bool isOn: modelData.on
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: 16
                    color: isOn ? Theme.primary : Theme.alpha(Theme.surfaceHigh, tileMa.containsMouse ? 0.92 : 0.62)
                    border.width: 1
                    border.color: isOn ? Theme.primary : (tileMa.containsMouse ? Theme.primary : Theme.alpha(Theme.outline, 0.75))
                    scale: tileMa.pressed ? 0.95 : 1.0
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 90 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        PixelIcon {
                            size: 16
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: tile.modelData.icon
                         }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.label
                            color: tile.isOn ? Theme.textOnPrimary : Theme.text
                            elide: Text.ElideRight
                            width: Math.min(implicitWidth, tile.width - 10)
                            horizontalAlignment: Text.AlignHCenter
                            font { family: Theme.font; pixelSize: Theme.px(10); weight: tile.isOn ? Font.Bold : Font.Medium }
                        }
                    }
                    MouseArea {
                        id: tileMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cc.triggerQuick(tile.modelData.act)
                    }
                }
            }
        }

        // ── compact mini player ──
        Rectangle {
            Layout.fillWidth: true
            visible: cc.player !== null
            implicitHeight: 72
            radius: 16
            color: Theme.alpha(Theme.surfaceHigh, 0.62)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.6)
            RowLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 10
                Rectangle {
                    Layout.preferredWidth: 56; Layout.preferredHeight: 56
                    radius: 12; clip: true; color: Theme.surface
                    border.width: 1; border.color: Theme.alpha(Theme.primary, 0.45)
                    Image { anchors.fill: parent; source: cc.player ? cc.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    PixelIcon { anchors.centerIn: parent; visible: !cc.player || !cc.player.trackArtUrl; name: "music"; size: 16 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { Layout.fillWidth: true; text: cc.player ? (cc.player.trackTitle || cc.player.identity) : ""; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold } }
                    Text { Layout.fillWidth: true; text: cc.player ? (cc.player.trackArtist || "") : ""; color: Theme.textDim; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(10) } }
                    Row {
                        spacing: 6
                        Btn { size: 26; icon: "prev"; onClicked: if (cc.player) cc.player.previous() }
                        Btn { size: 26; icon: cc.player && cc.player.isPlaying ? "pause" : "play"; on: true; onClicked: if (cc.player) cc.player.togglePlaying() }
                        Btn { size: 26; icon: "next"; onClicked: if (cc.player) cc.player.next() }
                    }
                }
            }
        }

        // ── adaptive notifications section (compact pill when empty, expands when messages arrive) ──
        Rectangle {
            visible: Notifs.history.length === 0
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 14
            color: Theme.alpha(Theme.surfaceHigh, 0.45)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.45)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 10
                IconText {
                    icon: "paw"; text: "Тихо и уютно — уведомлений нет"
                    color: Theme.textDim
                    Layout.fillWidth: true
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
                Rectangle {
                    visible: Notifs.dnd
                    implicitWidth: dndMini.implicitWidth + 12; implicitHeight: 20; radius: 10
                    color: Theme.alpha(Theme.primary, 0.22); border.width: 1; border.color: Theme.primary
                    IconText { id: dndMini; anchors.centerIn: parent; icon: "bell_off"; text: "Тишина"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(10); weight: Font.Bold } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.setDnd(false) }
                }
            }
        }

        ColumnLayout {
            visible: Notifs.history.length > 0
            Layout.fillWidth: true
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                IconText {
                    Layout.fillWidth: true
                    icon: "paw"; text: "Уведомления  ·  " + Notifs.history.length
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                }
                Rectangle {
                    visible: Notifs.dnd
                    implicitWidth: dndLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                    color: Theme.alpha(Theme.primary, 0.22); border.width: 1; border.color: Theme.primary
                    IconText { id: dndLbl; anchors.centerIn: parent; icon: "bell_off"; text: "Тишина"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(10); weight: Font.Bold } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.setDnd(false) }
                }
                Text {
                    text: "Очистить"
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(240, Math.max(116, Notifs.history.length * 108))
                clip: true
                spacing: 6
                model: Notifs.history
                boundsBehavior: Flickable.StopAtBounds
                delegate: NotifCard {
                    required property var modelData
                    width: ListView.view.width
                    notif: modelData
                    onDone: Notifs.dismiss(modelData)
                }
            }
        }
    }
}
