import QtQuick
import qs.services

// 🐾 clock: digital (format like "{:%H:%M}\n{:%a, %d %B}") or analog with hands
Item {
    id: root
    property var s: ({})
    readonly property bool analog: s.clock_style === "analog"
    property date now: new Date()
    readonly property var ru: Qt.locale("ru_RU")

    Timer {
        interval: root.analog && root.s.show_seconds ? 1000 : (root.fmt.includes("%S") ? 1000 : 5000)
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    readonly property string fmt: s.format || "{:%H:%M}\n{:%a, %d %B}"
    function pad(n) { return (n < 10 ? "0" : "") + n }
    function strftime(f, d) {
        return f.replace(/%([a-zA-Z%])/g, (m, c) => {
            switch (c) {
            case "H": return pad(d.getHours())
            case "I": return pad(d.getHours() % 12 || 12)
            case "M": return pad(d.getMinutes())
            case "S": return pad(d.getSeconds())
            case "p": return d.getHours() < 12 ? "AM" : "PM"
            case "a": return ru.dayName(d.getDay(), Locale.ShortFormat)
            case "A": return ru.dayName(d.getDay(), Locale.LongFormat)
            case "d": return pad(d.getDate())
            case "e": return String(d.getDate())
            case "b": return ru.monthName(d.getMonth(), Locale.ShortFormat)
            case "B": return ru.monthName(d.getMonth(), Locale.LongFormat)
            case "m": return pad(d.getMonth() + 1)
            case "Y": return String(d.getFullYear())
            case "y": return pad(d.getFullYear() % 100)
            case "%": return "%"
            }
            return m
        })
    }
    readonly property var lines: fmt.replace(/\{:([^}]*)\}/g, (m, f) => strftime(f, now)).split("\n")

    // ── digital ──
    Column {
        visible: !root.analog
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: root.lines
            Text {
                required property string modelData
                required property int index
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData
                color: index === 0 ? Theme.goldBright : Theme.textDim
                font { family: Theme.font; pixelSize: index === 0 ? Math.min(58, root.height * 0.54) : 16; weight: index === 0 ? Font.Bold : Font.Normal }
                style: Text.Outline
                styleColor: Theme.pixelDark
                renderType: Text.NativeRendering
            }
        }
    }

    // ── analog ──
    Item {
        visible: root.analog
        anchors.centerIn: parent
        width: Math.min(root.width, root.height); height: width
        readonly property real r: width / 2

        Rectangle {
            anchors.fill: parent; radius: width / 2
            visible: root.s.circle !== false
            color: "transparent"
            border.width: 2; border.color: Theme.alpha(Theme.primary, 0.55)
        }
        Repeater {
            model: 60
            Rectangle {
                required property int index
                readonly property bool hour: index % 5 === 0
                visible: hour || parent.width > 180
                width: hour ? 4 : 1.5; height: hour ? 12 : 5; radius: width / 2
                color: hour ? Theme.primary : Theme.alpha(Theme.textDim, 0.6)
                x: parent.r - width / 2; y: 6
                transform: Rotation { origin.x: width / 2; origin.y: parent.r - 6; angle: index * 6 }
            }
        }
        component Hand: Rectangle {
            property real len: 0.5
            property real deg: 0
            width: 4; height: parent.r * len; radius: width / 2
            x: parent.r - width / 2; y: parent.r - height + width
            antialiasing: true
            transform: Rotation { origin.x: width / 2; origin.y: height - width; angle: deg }
        }
        Text {
            visible: root.s.show_date === true
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.verticalCenter; topMargin: parent.r * 0.34 }
            text: root.strftime("%a %d", root.now)
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.px(13) }
        }
        Hand { len: 0.5; width: 6; color: Theme.text; deg: (root.now.getHours() % 12) * 30 + root.now.getMinutes() / 2 }
        Hand { len: 0.72; width: 4; color: Theme.text; deg: root.now.getMinutes() * 6 + root.now.getSeconds() / 10 }
        Hand { visible: root.s.show_seconds === true; len: 0.82; width: 2; color: Theme.primary; deg: root.now.getSeconds() * 6 }
        Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Theme.primary; border.width: 2; border.color: Theme.text }
    }
}
