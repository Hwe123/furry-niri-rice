import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui

// 🐾 Wi-Fi (центр управления → Wi-Fi, 🐾 Hub → Wi-Fi): networks around, saved ones, password, forget
Popup {
    id: wf
    name: "wifi"
    side: true
    cardWidth: 386
    cardHeight: Wifi.enabled ? Math.min(620, Math.max(240, lists.implicitHeight + 120)) : 144

    property string asking: ""      // ssid waiting for a password
    onOpened: { asking = ""; Wifi.error = ""; Wifi.refresh(true); body.forceActiveFocus() }

    function icon(s) { return s >= 75 ? "󰤨" : s >= 50 ? "󰤥" : s >= 25 ? "󰤢" : "󰤟" }
    function tap(n) {
        if (n.active) return
        if (!n.saved && n.secure) { asking = n.ssid; return }   // the password row of that network opens and takes the cursor
        Wifi.connect(n, "")
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        spacing: 12
        focus: true
        Keys.onEscapePressed: Ui.close()

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Btn { size: 34; icon: "󰁍"; onClicked: Ui.show("control") }
            Text {
                Layout.fillWidth: true
                text: "Wi-Fi"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.px(18); weight: Font.Bold }
            }
            Btn { size: 34; icon: Wifi.scanning ? "󰑓" : "󰑐"; onClicked: Wifi.refresh(true)
                  RotationAnimation on rotation { running: Wifi.scanning; loops: Animation.Infinite; from: 0; to: 360; duration: 900 } }
            // on / off switch
            Rectangle {
                width: 54; height: 30; radius: 15
                color: Wifi.enabled ? Theme.primary : Theme.alpha(Theme.surfaceHigh, 0.9)
                border.width: 1; border.color: Wifi.enabled ? Theme.primary : Theme.outline
                Rectangle {
                    width: 22; height: 22; radius: 11; y: 4
                    x: Wifi.enabled ? parent.width - width - 4 : 4
                    color: Wifi.enabled ? Theme.textOnPrimary : Theme.textDim
                    Behavior on x { NumberAnimation { duration: 140 } }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Wifi.setEnabled(!Wifi.enabled) }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: Wifi.error !== ""
            text: "⚠ " + Wifi.error
            color: Theme.danger
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.px(12) }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: !Wifi.enabled
            implicitHeight: 54
            radius: 14
            color: Theme.alpha(Theme.surfaceHigh, 0.55)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.6)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12
                spacing: 10
                Text { text: "󰖪"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(20) } }
                Text {
                    Layout.fillWidth: true
                    text: "Wi-Fi выключен — включи переключателем сверху"
                    color: Theme.textDim
                    wrapMode: Text.WordWrap
                    font { family: Theme.font; pixelSize: Theme.px(12) }
                }
            }
        }

        Item {
            visible: !Wifi.enabled
            Layout.fillHeight: true
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: Wifi.enabled
            clip: true
            contentHeight: lists.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: lists
                width: parent.width
                spacing: 6

                Text {
                    text: "Сети рядом" + (Wifi.networks.length ? "  ·  " + Wifi.networks.length : "")
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                }
                Text {
                    visible: Wifi.networks.length === 0
                    text: Wifi.scanning ? "Ищу сети…" : "Ничего не нашлось"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(13) }
                }

                Repeater {
                    model: Wifi.networks
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool ask: wf.asking === modelData.ssid
                        Layout.fillWidth: true
                        implicitHeight: 54 + (ask ? 50 : 0)
                        radius: 14
                        color: modelData.active ? Theme.alpha(Theme.primary, 0.22) : Theme.alpha(Theme.surfaceHigh, rm.containsMouse ? 0.9 : 0.55)
                        border.width: 1
                        border.color: modelData.active || ask ? Theme.primary : Theme.alpha(Theme.outline, 0.8)

                        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wf.tap(row.modelData) }

                        RowLayout {
                            x: 12; y: 0; width: parent.width - 24; height: 54
                            spacing: 10
                            Text { text: wf.icon(row.modelData.signal); color: row.modelData.active ? Theme.primary : Theme.text
                                   font { family: Theme.font; pixelSize: Theme.px(20) } }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text { Layout.fillWidth: true; text: row.modelData.ssid; color: Theme.text; elide: Text.ElideRight
                                       font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.DemiBold } }
                                Text {
                                    Layout.fillWidth: true
                                    text: Wifi.busy === row.modelData.ssid ? "подключаюсь…"
                                          : row.modelData.active ? "подключено"
                                          : row.modelData.saved ? "сохранена · нажми, чтобы подключиться"
                                          : row.modelData.secure ? "с паролем" : "открытая"
                                    color: row.modelData.active ? Theme.primary : Theme.textDim
                                    font { family: Theme.font; pixelSize: Theme.px(11) }
                                }
                            }
                            Text { visible: row.modelData.secure; text: "󰌾"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(13) } }
                            Text {
                                visible: row.modelData.active || row.modelData.saved
                                text: row.modelData.active ? "Отключить" : "Забыть"
                                color: row.modelData.active ? Theme.primary : Theme.danger
                                font { family: Theme.font; pixelSize: Theme.px(11) }
                                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                                            onClicked: row.modelData.active ? Wifi.disconnect(row.modelData) : Wifi.forget(row.modelData.ssid) }
                            }
                        }

                        // password line
                        RowLayout {
                            visible: row.ask
                            onVisibleChanged: if (visible) { pass.text = ""; pass.forceActiveFocus() }
                            x: 12; y: 54; width: parent.width - 24; height: 40
                            spacing: 8
                            Rectangle {
                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 12
                                color: Theme.alpha(Theme.surface, 0.9); border.width: 1; border.color: Theme.primary
                                TextInput {
                                    id: pass
                                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: show.on ? TextInput.Normal : TextInput.Password
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: Theme.px(13) }
                                    Keys.onReturnPressed: { Wifi.connect(row.modelData, text); wf.asking = "" }
                                    Keys.onEnterPressed: { Wifi.connect(row.modelData, text); wf.asking = "" }
                                    Keys.onEscapePressed: wf.asking = ""
                                    Text { visible: !pass.text; anchors.verticalCenter: parent.verticalCenter; text: "пароль"; color: Theme.textDim; font: pass.font }
                                }
                            }
                            Btn { id: show; size: 34; icon: on ? "󰈈" : "󰈉"; onClicked: on = !on }
                            Btn { size: 34; icon: "󰄬"; on: true; onClicked: { Wifi.connect(row.modelData, pass.text); wf.asking = "" } }
                        }
                    }
                }

                Text {
                    Layout.topMargin: 10
                    visible: Wifi.savedAway.length > 0
                    text: "Сохранённые (сейчас не рядом)  ·  " + Wifi.savedAway.length
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                }
                Repeater {
                    model: Wifi.savedAway
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: 14
                        color: Theme.alpha(Theme.surfaceHigh, 0.4)
                        border.width: 1; border.color: Theme.alpha(Theme.outline, 0.6)
                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10
                            Text { text: "󰤭"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(18) } }
                            Text { Layout.fillWidth: true; text: modelData; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(13) } }
                            Text { text: "Забыть"; color: Theme.danger; font { family: Theme.font; pixelSize: Theme.px(11) }
                                   MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Wifi.forget(modelData) } }
                        }
                    }
                }
            }
        }
    }
}
