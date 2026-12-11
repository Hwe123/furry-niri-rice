import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.ui

// 🐾 ⬇ FFmpeg & yt-dlp Video / Stream Downloader (Mod+Alt+D, 🐾 Hub → Загрузчик видео) — pure QML UI.
Popup {
    id: dlWin
    name: "downloader"
    cardWidth: 740
    cardHeight: 620
    focusItem: urlInput

    property bool showLog: false
    onOpened: urlInput.forceActiveFocus()

    Process {
        id: pasteProc
        command: ["wl-paste", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim()
                if (t) {
                    urlInput.text = t
                    const parsed = Downloader.parseInput(t)
                    if (parsed.name && !nameInput.text) nameInput.text = parsed.name
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Btn { size: 36; icon: "arrow_left"; onClicked: Ui.show("hub") }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                IconText {
                    icon: "download"; text: "Загрузчик видео и потоков"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(19); weight: Font.Bold }
                }
                Text {
                    text: "YouTube · Twitch · VK · TikTok · HLS (.m3u8) · команды ffmpeg"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Btn { size: 36; icon: "chest"; onClicked: Downloader.openFolder() }
        }

        // ── URL / command input card ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: inputCol.implicitHeight + 22
            radius: 18
            color: Theme.alpha(Theme.surfaceHigh, 0.65)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.75)

            ColumnLayout {
                id: inputCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 11 }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true
                        height: 38; radius: 12
                        color: Theme.alpha(Theme.surface, 0.85)
                        border.width: 1
                        border.color: urlInput.activeFocus ? Theme.primary : Theme.outline
                        TextInput {
                            id: urlInput
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            verticalAlignment: Text.AlignVCenter
                            color: Theme.text
                            selectionColor: Theme.primary
                            selectedTextColor: Theme.textOnPrimary
                            clip: true
                            font { family: Theme.font; pixelSize: Theme.px(13) }
                            Keys.onReturnPressed: if (!Downloader.running) Downloader.start(urlInput.text)
                            Keys.onEscapePressed: Ui.close()
                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: !urlInput.text
                                text: "Вставь URL видео или команду ffmpeg -i …"
                                color: Theme.alpha(Theme.textDim, 0.7)
                                font { family: Theme.font; pixelSize: Theme.px(12) }
                            }
                        }
                    }
                    Btn { size: 38; icon: "clipboard"; onClicked: if (!pasteProc.running) pasteProc.running = true }
                    Btn { size: 38; icon: "cross"; onClicked: { urlInput.text = ""; nameInput.text = ""; Downloader.filename = "" } }
                }

                // filename + save directory
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true
                        height: 34; radius: 11
                        color: Theme.alpha(Theme.surface, 0.7)
                        border.width: 1
                        border.color: nameInput.activeFocus ? Theme.primary : Theme.outline
                        TextInput {
                            id: nameInput
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            verticalAlignment: Text.AlignVCenter
                            color: Theme.text
                            clip: true
                            font { family: Theme.font; pixelSize: Theme.px(12) }
                            onTextChanged: Downloader.filename = text
                            Keys.onEscapePressed: Ui.close()
                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: !nameInput.text
                                text: "Имя файла (необязательно)"
                                color: Theme.alpha(Theme.textDim, 0.65)
                                font { family: Theme.font; pixelSize: Theme.px(11) }
                            }
                        }
                    }
                    Rectangle {
                        implicitWidth: Math.min(240, dirRow.implicitWidth + 20)
                        height: 34; radius: 11
                        color: Theme.alpha(dirMa.containsMouse ? Theme.primary : Theme.surface, dirMa.containsMouse ? 0.25 : 0.7)
                        border.width: 1; border.color: dirMa.containsMouse ? Theme.primary : Theme.outline
                        Row {
                            id: dirRow
                            anchors.centerIn: parent
                            spacing: 6
                            PixelIcon { name: "chest"; size: 16 }
                            Text {
                                text: Downloader.saveDir.replace(Downloader.home, "~")
                                color: Theme.text
                                elide: Text.ElideMiddle
                                width: Math.min(implicitWidth, 190)
                                font { family: Theme.font; pixelSize: Theme.px(11) }
                            }
                        }
                        MouseArea { id: dirMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Downloader.pickFolder() }
                    }
                }

                // quality selector + action button
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: Downloader.qualities
                        delegate: Rectangle {
                            id: qChip
                            required property var modelData
                            readonly property bool on: Downloader.quality === modelData.id
                            implicitWidth: qTxt.implicitWidth + 18
                            height: 32; radius: 16
                            color: on ? Theme.primary : Theme.alpha(Theme.surface, qMa.containsMouse ? 0.9 : 0.6)
                            border.width: 1; border.color: on ? Theme.primary : Theme.outline
                            Text {
                                id: qTxt
                                anchors.centerIn: parent
                                text: qChip.modelData.label
                                color: qChip.on ? Theme.textOnPrimary : Theme.text
                                font { family: Theme.font; pixelSize: Theme.px(11); weight: qChip.on ? Font.Bold : Font.Medium }
                            }
                            MouseArea { id: qMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Downloader.quality = qChip.modelData.id }
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: 136; height: 36; radius: 18
                        color: Downloader.running ? Theme.danger : Theme.primary
                        IconText {
                            anchors.centerIn: parent
                            icon: Downloader.running ? "stop" : "download"
                            text: Downloader.running ? "Стоп" : "Скачать"
                            color: Theme.textOnPrimary
                            font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Downloader.running ? Downloader.cancel() : Downloader.start(urlInput.text)
                        }
                    }
                }
            }
        }

        // ── live progress card ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: progCol.implicitHeight + 20
            radius: 16
            color: Theme.alpha(Theme.surfaceHigh, 0.58)
            border.width: 1
            border.color: Downloader.running ? Theme.primary : Theme.alpha(Theme.outline, 0.65)

            ColumnLayout {
                id: progCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: Downloader.status
                        color: Downloader.running ? Theme.primary : Theme.text
                        elide: Text.ElideRight
                        font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                    }
                    Text {
                        visible: Downloader.sizeText !== "" || Downloader.speed !== ""
                        text: [Downloader.sizeText, Downloader.speed, Downloader.eta ? ("ETA " + Downloader.eta) : ""].filter(Boolean).join("  ·  ")
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(11) }
                    }
                    Text {
                        visible: Downloader.log !== ""
                        text: dlWin.showLog ? "Скрыть лог" : "Лог"
                        color: Theme.primary
                        font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dlWin.showLog = !dlWin.showLog }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 8; radius: 4
                    color: Theme.alpha(Theme.surface, 0.8)
                    Rectangle {
                        width: parent.width * Downloader.progress
                        height: parent.height; radius: 4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.primary }
                            GradientStop { position: 1; color: Theme.secondary }
                        }
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                }

                Flickable {
                    visible: dlWin.showLog && Downloader.log !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: 96
                    clip: true
                    contentWidth: width
                    contentHeight: logText.implicitHeight
                    Text {
                        id: logText
                        width: parent.width
                        text: Downloader.log
                        color: Theme.textDim
                        wrapMode: Text.WrapAnywhere
                        font { family: Theme.font; pixelSize: Theme.px(10) }
                    }
                }
            }
        }

        // ── recent downloads ──
        Text {
            text: "Недавние загрузки" + (Downloader.history.length ? "  ·  " + Downloader.history.length : "")
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: Downloader.history
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 44; radius: 13
                color: Theme.alpha(Theme.surfaceHigh, 0.55)
                border.width: 1; border.color: Theme.alpha(Theme.outline, 0.6)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 8
                    spacing: 8
                    PixelIcon { name: "film"; size: 16 }
                    Text {
                        Layout.fillWidth: true
                        text: parent.parent.modelData.name
                        color: Theme.text
                        elide: Text.ElideRight
                        font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Medium }
                    }
                    Text {
                        text: parent.parent.modelData.time
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(11) }
                    }
                    Btn { size: 30; icon: "play"; onClicked: Downloader.playFile(parent.parent.modelData.path) }
                    Btn { size: 30; icon: "chest"; onClicked: Downloader.openFolder() }
                }
            }
            IconText {
                anchors.centerIn: parent
                visible: Downloader.history.length === 0
                icon: "download"; text: "Здесь появятся скачанные видео и аудио"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(12) }
            }
        }
    }
}
