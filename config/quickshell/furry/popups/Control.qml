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
        { icon: Wifi.enabled ? "󰖩" : "󰖪", label: Wifi.active ? (Wifi.active.ssid.length > 8 ? Wifi.active.ssid.slice(0, 7) + "…" : Wifi.active.ssid) : "Wi-Fi", on: Wifi.enabled, act: "wifi" },
        { icon: cc.bt ? "󰂯" : "󰂲", label: "Bluetooth", on: cc.bt, act: "bt" },
        { icon: Audio.micMuted ? "󰍭" : "󰍬", label: "Микрофон", on: !Audio.micMuted, act: "mic" },
        { icon: Notifs.dnd ? "󰂛" : "󰂚", label: "Тишина", on: Notifs.dnd, act: "dnd" },
        { icon: "󰖔", label: "Ночь", on: NightLight.active, act: "night" },
        { icon: "󰊴", label: "Игры", on: Game.active, act: "game" },
        { icon: "󰹑", label: "Скрин", on: false, act: "shot" },
        { icon: "󰸉", label: "Обои", on: false, act: "walls" }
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

        // ── cozy furry header with fox-ear paw emblem ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 62
            radius: 18
            color: Theme.alpha(Theme.surfaceHigh, 0.65)
            border.width: 1
            border.color: Theme.alpha(Theme.primary, 0.45)
            clip: true

            // soft diagonal primary accent glow in the corner
            Rectangle {
                width: 150; height: 150; radius: 75
                x: -45; y: -55
                color: Theme.alpha(Theme.primary, 0.14)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 10

                // cute furry emblem: fox/cat ears + paw circle
                Item {
                    Layout.preferredWidth: 46
                    Layout.preferredHeight: 46

                    Canvas {
                        anchors.fill: parent
                        property color colOuter: Theme.primary
                        property color colInner: Theme.secondary
                        onColOuterChanged: requestPaint()
                        onColInnerChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            const drawEar = (x1, y1, x2, y2, x3, y3, col) => {
                                ctx.beginPath()
                                ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.lineTo(x3, y3); ctx.closePath()
                                ctx.fillStyle = col; ctx.fill()
                            }
                            // left & right outer ears
                            drawEar(6, 20, 9, 2, 21, 12, colOuter)
                            drawEar(40, 20, 37, 2, 25, 12, colOuter)
                            // soft inner ears
                            drawEar(9, 17, 11, 6, 18, 12, colInner)
                            drawEar(37, 17, 35, 6, 28, 12, colInner)
                        }
                    }

                    Rectangle {
                        width: 36; height: 36; radius: 18
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
                        color: Theme.surface
                        border.width: 1.5
                        border.color: Theme.primary
                        Text {
                            anchors.centerIn: parent
                            text: "󰏩"
                            color: Theme.primary
                            font { family: Theme.font; pixelSize: 20 }
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.show("hub") }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Row {
                        spacing: 6
                        Text {
                            text: Quickshell.env("USER")
                            color: Theme.text
                            font { family: Theme.font; pixelSize: 15; weight: Font.Bold }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: verTxt.implicitWidth + 10; height: 17; radius: 8
                            color: Theme.alpha(Theme.primary, 0.22)
                            border.width: 1; border.color: Theme.alpha(Theme.primary, 0.5)
                            Text {
                                id: verTxt
                                anchors.centerIn: parent
                                text: RiceState.version || "furry"
                                color: Theme.primary
                                font { family: Theme.font; pixelSize: 9; weight: Font.Bold }
                            }
                        }
                    }
                    Text {
                        text: Game.active ? "󰊴 Игровой режим"
                              : NightLight.active ? ("󰖔 Ночной свет · " + NightLight.temp + "K")
                              : Notifs.dnd ? "󰂛 Тихий режим"
                              : "󰏩  stay soft · stay wild"
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: 10 }
                    }
                }

                Btn { size: 32; icon: "󰏩"; onClicked: Ui.show("hub") }
                Btn { size: 32; icon: "󰒓"; onClicked: Ui.launch(["noctalia", "msg", "settings-toggle"]) }
                Btn { size: 32; icon: "⏻"; danger: true; onClicked: Ui.show("power") }
            }
        }

        // ── compact sliders ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sliders.implicitHeight + 14
            radius: 16
            color: Theme.alpha(Theme.surfaceHigh, 0.58)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.55)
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
                    icon: "󰃠"
                    value: Brightness.value
                    onMoved: v => Brightness.set(v)
                }
                Slider {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    visible: NightLight.active
                    icon: "󰖔"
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
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.icon
                            color: tile.isOn ? Theme.textOnPrimary : Theme.primary
                            font { family: Theme.font; pixelSize: 18 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.label
                            color: tile.isOn ? Theme.textOnPrimary : Theme.text
                            elide: Text.ElideRight
                            width: Math.min(implicitWidth, tile.width - 10)
                            horizontalAlignment: Text.AlignHCenter
                            font { family: Theme.font; pixelSize: 10; weight: tile.isOn ? Font.Bold : Font.Medium }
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
                    Text { anchors.centerIn: parent; visible: !cc.player || !cc.player.trackArtUrl; text: "󰝚"; color: Theme.primary; font { family: Theme.font; pixelSize: 24 } }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { Layout.fillWidth: true; text: cc.player ? (cc.player.trackTitle || cc.player.identity) : ""; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
                    Text { Layout.fillWidth: true; text: cc.player ? (cc.player.trackArtist || "") : ""; color: Theme.textDim; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 10 } }
                    Row {
                        spacing: 6
                        Btn { size: 26; icon: "󰒮"; onClicked: if (cc.player) cc.player.previous() }
                        Btn { size: 26; icon: cc.player && cc.player.isPlaying ? "󰏤" : "󰐊"; on: true; onClicked: if (cc.player) cc.player.togglePlaying() }
                        Btn { size: 26; icon: "󰒭"; onClicked: if (cc.player) cc.player.next() }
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
                Text {
                    text: "󰏩  Тихо и уютно — уведомлений нет"
                    color: Theme.textDim
                    Layout.fillWidth: true
                    font { family: Theme.font; pixelSize: 11 }
                }
                Rectangle {
                    visible: Notifs.dnd
                    implicitWidth: dndMini.implicitWidth + 12; implicitHeight: 20; radius: 10
                    color: Theme.alpha(Theme.primary, 0.22); border.width: 1; border.color: Theme.primary
                    Text { id: dndMini; anchors.centerIn: parent; text: "󰂛 Тишина"; color: Theme.primary; font { family: Theme.font; pixelSize: 10; weight: Font.Bold } }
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
                Text {
                    Layout.fillWidth: true
                    text: "󰏩  Уведомления  ·  " + Notifs.history.length
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                }
                Rectangle {
                    visible: Notifs.dnd
                    implicitWidth: dndLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                    color: Theme.alpha(Theme.primary, 0.22); border.width: 1; border.color: Theme.primary
                    Text { id: dndLbl; anchors.centerIn: parent; text: "󰂛 Тишина"; color: Theme.primary; font { family: Theme.font; pixelSize: 10; weight: Font.Bold } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.setDnd(false) }
                }
                Text {
                    text: "Очистить"
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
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
