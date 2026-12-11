import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 ⬆ Update Center: version, channel, check / update the rice / update everything with live progress,
// roll back, conflicts of your files, «Что нового» with release notes, and the log.
// Open: ⬆ on the bar, 🐾 Hub → Обновления, `furry-rice-update-center`.
Popup {
    id: uc
    name: "update"
    cardWidth: 860
    cardHeight: 680
    property string tab: "main"       // main | news | log
    property string diffOf: ""
    onOpened: { Updates.refresh(); diffOf = "" }

    function open(which) { tab = which; if (which === "log") Updates.loadLog(); Ui.show("update") }

    component Section: Rectangle {
        Layout.fillWidth: true
        radius: 18
        color: Theme.alpha(Theme.surfaceHigh, 0.55)
        border.width: 1; border.color: Theme.alpha(Theme.outline, 0.8)
    }
    component Caption: Text { color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(12) } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        // ── header + tabs ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            PixelIcon { name: "arrow_up"; size: 32 }
            ColumnLayout {
                spacing: 0
                Text { text: "Furry Rice " + (Updates.st.version || "?"); color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(20); weight: Font.Bold } }
                Caption {
                    text: {
                        const s = Updates.st, lc = s.last_check || {}
                        let t = "канал " + s.channel
                        if (lc.latest) t += " · на GitHub " + lc.latest + " (проверено " + (lc.time || "").slice(5, 16) + ")"
                        if (s.owner) t += " · ПК автора"
                        return t
                    }
                }
            }
            Item { Layout.fillWidth: true }
            Repeater {
                model: [["main", "Главное"], ["news", "Что нового"], ["log", "Лог"]]
                Pill {
                    required property var modelData
                    small: true
                    text: modelData[1]
                    accent: uc.tab === modelData[0]
                    onClicked: uc.open(modelData[0])
                }
            }
        }

        // ── progress of the running engine (stays after it finished) ──
        Section {
            visible: Updates.busy || Updates.result >= 0
            Layout.preferredHeight: Updates.out ? 190 : 64
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 14
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    IconText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        icon: Updates.busy ? "hourglass" : Updates.result === 0 ? "check" : "cross"
                        text: Updates.busy ? Updates.title + "  " + Math.round(Updates.percent) + "%" + (Updates.stage ? " · " + Updates.stage : "")
                                           : Updates.result === 0 ? "Готово" : "Ошибка — подробности ниже и в логе"
                        color: !Updates.busy && Updates.result > 0 ? Theme.danger : Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 8; radius: 4
                    color: Theme.alpha(Theme.surface, 0.8)
                    Rectangle {
                        height: parent.height; radius: 4
                        width: parent.width * Updates.percent / 100
                        color: !Updates.busy && Updates.result > 0 ? Theme.danger : Theme.primary
                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                    }
                }
                Flickable {
                    id: outFlick
                    visible: Updates.out !== ""
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true
                    contentHeight: outText.implicitHeight
                    onContentHeightChanged: if (Updates.busy) contentY = Math.max(0, contentHeight - height)
                    Text {
                        id: outText
                        width: outFlick.width
                        text: Updates.out
                        wrapMode: Text.WrapAnywhere
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(11) }
                    }
                }
            }
        }

        // ── main ──
        ColumnLayout {
            visible: uc.tab === "main"
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Pill { icon: "magnifier"; text: "Проверить"; enabled: !Updates.busy; onClicked: Updates.check() }
                Pill { icon: "paw"; text: "Обновить райс"; accent: true; enabled: !Updates.busy; onClicked: Updates.applyRice() }
                Pill { icon: "arrow_up"; text: "Обновить всё"; enabled: !Updates.busy; onClicked: Updates.all() }
                Item { Layout.fillWidth: true }
            }

            Section {
                Layout.preferredHeight: 104
                GridLayout {
                    anchors.fill: parent; anchors.margins: 16
                    columns: 2; rowSpacing: 10; columnSpacing: 14
                    Text { Layout.fillWidth: true; text: "Канал dev — каждый коммит (stable — только релизы)"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13) } }
                    Toggle { on: Updates.st.channel === "dev"; onToggled: v => Updates.setChannel(v) }
                    Text { Layout.fillWidth: true; text: "Обновлять райс само (не во время игры)"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13) } }
                    Toggle { on: Updates.st.auto_apply === "yes"; onToggled: v => Updates.setAutoApply(v) }
                }
            }

            // roll back
            Section {
                Layout.preferredHeight: 64
                RowLayout {
                    anchors.fill: parent; anchors.margins: 12
                    spacing: 8
                    IconText { icon: "undo"; text: "Откатить на:"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold } }
                    Caption { visible: !Updates.rollbackTargets.length; text: "нет сохранённых версий" }
                    Repeater {
                        model: Updates.rollbackTargets.slice(0, 4)
                        Pill {
                            required property var modelData
                            small: true
                            text: modelData.version + " · " + (modelData.date || "").slice(5, 10)
                            enabled: !Updates.busy
                            onClicked: Updates.rollback(modelData.version)
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
            }

            // conflicts: you and the new version changed the same file
            Section {
                visible: (Updates.st.conflicts || []).length > 0
                Layout.preferredHeight: 52 + (Updates.st.conflicts || []).length * 42 + (uc.diffOf ? 220 : 0)
                border.color: Theme.alpha(Theme.danger, 0.7)
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 14
                    spacing: 6
                    IconText { Layout.fillWidth: true; wrapMode: Text.Wrap; icon: "warning"; text: "Конфликты: ты и новая версия поменяли один файл. Сейчас работает ТВОЙ файл — выбери:"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold } }
                    Repeater {
                        model: Updates.st.conflicts || []
                        RowLayout {
                            required property string modelData
                            Layout.fillWidth: true
                            spacing: 6
                            Text { Layout.fillWidth: true; text: "~/.config/" + modelData; elide: Text.ElideMiddle; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(12) } }
                            Pill { small: true; text: "Diff"; onClicked: { uc.diffOf = modelData; Updates.diff(modelData) } }
                            Pill { small: true; text: "Оставить моё"; onClicked: Updates.resolve(modelData, "mine") }
                            Pill { small: true; text: "Взять новое"; accent: true; onClicked: Updates.resolve(modelData, "new") }
                            Pill { small: true; text: "Объединить"; onClicked: Updates.resolve(modelData, "merge") }
                        }
                    }
                    Flickable {
                        id: diffFlick
                        visible: uc.diffOf !== ""
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true
                        contentHeight: diffText.implicitHeight; contentWidth: diffText.implicitWidth
                        Text {
                            id: diffText
                            text: Updates.diffText
                            textFormat: Text.PlainText
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.px(11) }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
            Caption {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "«Обновить всё» = райс → новости Arch → снапшот snapper → pacman -Syu → AUR → flatpak → прошивки. Перед каждым обновлением райса сохраняется прошлая версия: если сессия упадёт сразу после него, она вернётся сама."
            }
        }

        // ── what's new: every update with its changes and the release notes ──
        ListView {
            id: news
            visible: uc.tab === "news"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            spacing: 12
            model: Updates.history
            Caption { anchors.centerIn: parent; visible: !Updates.history.length; text: "История появится после первого обновления." }
            delegate: Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property var rel: Updates.notes[modelData.version] || null
                width: news.width
                height: col.implicitHeight + 28
                radius: 18
                color: index === 0 ? Theme.alpha(Qt.tint(Theme.surface, Theme.alpha(Theme.primary, 0.22)), 0.9) : Theme.alpha(Theme.surfaceHigh, 0.55)
                border.width: 1; border.color: index === 0 ? Theme.alpha(Theme.primary, 0.6) : Theme.alpha(Theme.outline, 0.8)
                ColumnLayout {
                    id: col
                    x: 16; y: 14; width: parent.width - 32
                    spacing: 6
                    IconText {
                        icon: "paw"; text: card.modelData.version + "   ·   " + (card.modelData.date || "").slice(0, 16) + "   ·   " + (card.modelData.how || "")
                        color: Theme.primary
                        font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: card.rel !== null && card.rel.body !== ""
                        text: card.rel ? Theme.paw(card.rel.body) : ""
                        textFormat: Text.MarkdownText
                        wrapMode: Text.Wrap
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(12) }
                        onLinkActivated: url => Qt.openUrlExternally(url)
                    }
                    Repeater {
                        model: card.rel ? [] : (card.modelData.changes || []).slice(0, 12)
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: "• " + modelData
                            wrapMode: Text.Wrap
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.px(12) }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        visible: card.index === 0 && card.rel !== null && card.rel.shots.length > 0
                        Repeater {
                            model: card.index === 0 && card.rel ? card.rel.shots : []
                            Rectangle {
                                required property string modelData
                                width: (col.width - 16) / 3; height: width * 9 / 16
                                radius: 10; clip: true
                                color: Theme.alpha(Theme.surface, 0.6)
                                Image { anchors.fill: parent; source: parent.modelData; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 640 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally(parent.modelData) }
                            }
                        }
                    }
                }
            }
        }

        // ── log ──
        Section {
            visible: uc.tab === "log"
            Layout.fillHeight: true
            Flickable {
                id: logFlick
                anchors.fill: parent; anchors.margins: 12
                clip: true
                contentHeight: logText.implicitHeight
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                Text {
                    id: logText
                    width: logFlick.width
                    text: Updates.log
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
        }
    }
}
