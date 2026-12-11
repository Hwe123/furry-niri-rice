import QtQuick
import QtQuick.Layouts
import qs.services

// 🐾 this month; today is a filled circle. The wheel flips months, a click on the title goes back to today.
Item {
    id: root
    property var s: ({})
    readonly property var ru: Qt.locale("ru_RU")
    property date today: new Date()
    property int shift: 0
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (month.getDay() + 6) % 7          // Monday first
    readonly property int daysIn: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()

    Timer { interval: 60000; repeat: true; running: true; onTriggered: root.today = new Date() }

    MouseArea {
        anchors.fill: parent
        onWheel: e => root.shift += e.angleDelta.y > 0 ? -1 : 1
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.ru.standaloneMonthName(root.month.getMonth()) + " " + root.month.getFullYear()
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Bold; capitalization: Font.Capitalize }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.shift = 0 }
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            rowSpacing: 0; columnSpacing: 0
            Repeater {
                model: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
                Text {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: index >= 5 ? Theme.primary : Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Repeater {
                model: 42
                Item {
                    required property int index
                    readonly property int day: index - root.lead + 1
                    readonly property bool real: day >= 1 && day <= root.daysIn
                    readonly property bool isToday: real && root.shift === 0 && day === root.today.getDate()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 2; height: width; radius: width / 2
                        visible: parent.isToday
                        color: Theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: parent.real
                        text: parent.day
                        color: parent.isToday ? Theme.textOnPrimary : (index % 7 >= 5 ? Theme.primary : Theme.text)
                        font { family: Theme.font; pixelSize: Theme.px(12); weight: parent.isToday ? Font.Bold : Font.Normal }
                    }
                }
            }
        }
    }
}
