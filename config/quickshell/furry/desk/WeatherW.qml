import QtQuick
import QtQuick.Layouts
import qs.services

// 🐾 weather now + a few days ahead (Open-Meteo). Click = choose the city.
Item {
    id: root
    property var s: ({})
    readonly property var ru: Qt.locale("ru_RU")
    function deg(v) { return Math.round(v) + "°" }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => {
            Ui.show("weather")
        }
    }

    // no city yet
    Column {
        anchors.centerIn: parent
        visible: !Weather.hasPlace || (!Weather.ok && Weather.error !== "")
        spacing: 6
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "󰖐"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(36) } }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Weather.hasPlace ? Weather.error : "📍 Нажми, чтобы выбрать город"
            color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(14) }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        visible: Weather.hasPlace && Weather.ok
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Text { text: Weather.icon(Weather.code, Weather.day); color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(54) } }
            ColumnLayout {
                spacing: 0
                Text { text: root.deg(Weather.temp); color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(34); weight: Font.Bold } }
                Text { text: Weather.describe(Weather.code) + " · ощущается " + root.deg(Weather.feels); color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(12) } }
            }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                spacing: 2
                Text { Layout.alignment: Qt.AlignRight; text: "󰍎 " + (Weather.place || Weather.city); color: Theme.text; elide: Text.ElideRight; Layout.maximumWidth: 140; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold } }
                Text { Layout.alignment: Qt.AlignRight; text: "󰖝 " + Math.round(Weather.wind) + " км/ч"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) } }
                Text { Layout.alignment: Qt.AlignRight; text: "󰖎 " + Weather.humidity + "%"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) } }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.s.show_forecast !== false
            spacing: 4
            Repeater {
                model: Weather.days.slice(1, 1 + (root.s.forecast_days || 5))
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: Theme.alpha(Theme.surfaceHigh, 0.45)
                    Column {
                        anchors.centerIn: parent
                        spacing: 1
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.ru.dayName(new Date(modelData.date + "T12:00").getDay(), Locale.ShortFormat); color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.icon(modelData.code, true); color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(20) } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.deg(modelData.max) + " " + root.deg(modelData.min); color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(11) } }
                    }
                }
            }
        }
    }
}
