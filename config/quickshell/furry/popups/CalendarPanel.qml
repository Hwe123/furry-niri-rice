import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

// 📅 a click on the clock: the time with seconds, the date, a month calendar (wheel or ‹ › = other months).
Popup {
    id: cal
    name: "calendar"
    side: true
    cardWidth: 360
    cardHeight: 430
    cardX: (width - cardWidth) / 2
    onOpened: { shift = 0 }

    SystemClock { id: clock; precision: SystemClock.Seconds }
    property int shift: 0                     // months away from now
    readonly property date month: { const d = clock.date; return new Date(d.getFullYear(), d.getMonth() + shift, 1) }
    readonly property var days: {
        const y = month.getFullYear(), m = month.getMonth()
        const first = (new Date(y, m, 1).getDay() + 6) % 7          // Monday first
        const out = []
        for (let i = 0; i < 42; i++) out.push(new Date(y, m, 1 - first + i))
        return out
    }
    function same(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate() }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(clock.date, "HH:mm:ss")
            color: Theme.primary
            font { family: Theme.fontPixel; pixelSize: 32 }   // crisp pixel digits
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: clock.date.toLocaleDateString(Qt.locale(), "dddd, d MMMM yyyy")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.px(13) }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 6
            Text {
                text: "‹"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold }
                MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift-- }
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().standaloneMonthName(cal.month.getMonth(), Locale.LongFormat) + " " + cal.month.getFullYear()
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.DemiBold; capitalization: Font.Capitalize }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift = 0 }
            }
            Text {
                text: "›"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold }
                MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift++ }
            }
        }

        Grid {
            id: grid
            Layout.alignment: Qt.AlignHCenter
            columns: 7
            columnSpacing: 4; rowSpacing: 4
            Repeater {
                model: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
                delegate: Text {
                    required property string modelData
                    required property int index
                    width: 42; height: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: index >= 5 ? Theme.primary : Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Repeater {
                model: cal.days
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool today: cal.same(modelData, clock.date)
                    readonly property bool inMonth: modelData.getMonth() === cal.month.getMonth()
                    width: 42; height: 34; radius: 10
                    color: today ? Theme.primary : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData.getDate()
                        color: parent.today ? Theme.textOnPrimary : parent.inMonth ? Theme.text : Theme.alpha(Theme.textDim, 0.4)
                        font { family: Theme.font; pixelSize: Theme.px(13); weight: parent.today ? Font.Bold : Font.Normal }
                    }
                }
            }
            WheelHandler { onWheel: e => cal.shift += e.angleDelta.y < 0 ? 1 : -1 }
        }
        Item { Layout.fillHeight: true }
    }
}
