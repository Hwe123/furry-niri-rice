import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 weather: choose the city (suggestions while you type), recent cities, by IP, °C / °F, and the forecast.
// Open: Mod+Ctrl+O, 🐾 Hub → Погода, a click on the weather widget.
Popup {
    id: wp
    name: "weather"
    cardWidth: 560
    cardHeight: 600
    focusItem: input
    onOpened: { input.text = ""; Weather.found = []; Weather.refresh() }

    function pick(m) {
        if (typeof m === "string") Weather.setCity(m)
        else Weather.setCity(m.name, m.lat, m.lon)
        input.text = ""; Weather.found = []
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Text { text: "󰖐  Погода"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            // °C / °F
            Rectangle {
                width: 104; height: 34; radius: 17
                color: Theme.alpha(Theme.surfaceHigh, 0.9)
                border.width: 1; border.color: Theme.outline
                Row {
                    anchors.centerIn: parent
                    Repeater {
                        model: [["°C", false], ["°F", true]]
                        Rectangle {
                            required property var modelData
                            width: 48; height: 28; radius: 14
                            color: Weather.imperial === modelData[1] ? Theme.primary : "transparent"
                            Text { anchors.centerIn: parent; text: parent.modelData[0]; color: Weather.imperial === parent.modelData[1] ? Theme.textOnPrimary : Theme.text; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Weather.setImperial(parent.modelData[1]) }
                        }
                    }
                }
            }
        }

        // now
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            radius: 18
            color: Theme.alpha(Qt.tint(Theme.surface, Theme.alpha(Theme.primary, 0.25)), 0.9)
            border.width: 1; border.color: Theme.alpha(Theme.primary, 0.5)
            RowLayout {
                anchors.fill: parent; anchors.margins: 16
                spacing: 14
                Text { text: Weather.ok ? Weather.icon(Weather.code, Weather.day) : "󰖐"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(48) } }
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: !Weather.hasPlace ? "Город не выбран" : Weather.busy && !Weather.ok ? "Загружаю…" : Weather.ok ? Math.round(Weather.temp) + "° · " + Weather.describe(Weather.code) : (Weather.error || "—")
                        color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(20); weight: Font.Bold }
                    }
                    Text {
                        text: Weather.autoLocate ? "󰍎 по IP: " + (Weather.place || "…") : Weather.city ? "󰍎 " + (Weather.place || Weather.city) : "Найди свой город ниже"
                        color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(13) }
                    }
                }
                Item { Layout.fillWidth: true }
                Btn { size: 36; icon: "󰑐"; onClicked: Weather.refresh() }
            }
        }

        // search
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            radius: 23
            color: Theme.alpha(Theme.surfaceHigh, 0.9)
            border.width: input.activeFocus ? 2 : 1
            border.color: input.activeFocus ? Theme.primary : Theme.outline
            Text { id: glass; anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                text: Weather.searching ? "󰔟" : "󰍉"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(17) } }
            TextInput {
                id: input
                anchors { left: glass.right; right: parent.right; leftMargin: 10; rightMargin: 16; verticalCenter: parent.verticalCenter }
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.px(15) }
                clip: true
                onTextChanged: Weather.search(text)
                onAccepted: wp.pick(Weather.found.length ? Weather.found[0] : text)
                Keys.onEscapePressed: Ui.close()
                Text { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Город: Москва, Sofia, Київ…"; color: Theme.textDim; font: input.font }
            }
        }

        // suggestions, or recent cities + by IP
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            readonly property bool searching: input.text.trim().length >= 2
            model: searching ? Weather.found
                             : [{ auto: true }].concat(Weather.recent.map(c => ({ name: c, recent: true })))
            delegate: Rectangle {
                id: row
                required property var modelData
                width: list.width
                height: 48; radius: 14
                readonly property bool current: modelData.auto ? Weather.autoLocate : (!Weather.autoLocate && modelData.name === Weather.city)
                color: rm.containsMouse ? Theme.alpha(Theme.primary, 0.22) : Theme.alpha(Theme.surfaceHigh, current ? 0.95 : 0.6)
                border.width: current ? 1 : 0; border.color: Theme.primary
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    spacing: 10
                    Text { text: row.modelData.auto ? "󰆤" : row.modelData.recent ? "󰋚" : "󰍎"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(17) } }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: row.modelData.auto ? "Определять город автоматически (по IP)" : row.modelData.name
                        color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(14); weight: row.current ? Font.Bold : Font.Normal }
                    }
                    Text {
                        visible: !!row.modelData.country
                        text: [row.modelData.admin, row.modelData.country].filter(x => x).join(", ")
                        color: Theme.textDim; elide: Text.ElideRight; Layout.maximumWidth: 220
                        font { family: Theme.font; pixelSize: Theme.px(12) }
                    }
                    Text { visible: row.current; text: "󰄬"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(16) } }
                }
                MouseArea {
                    id: rm
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: row.modelData.auto ? Weather.setAuto() : wp.pick(row.modelData.recent ? row.modelData.name : row.modelData)
                }
            }
            Text {
                anchors.centerIn: parent
                visible: list.searching && !Weather.searching && Weather.found.length === 0
                text: "Не нашёл такой город. Попробуй по-английски."
                color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(13) }
            }
        }
    }
}
