import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui

// 🐾 power menu (Mod+Shift+Q, Ctrl+Alt+Delete, ⏻ on the bar). Arrows + Enter or a click.
Popup {
    id: pw
    name: "power"
    cardWidth: 720
    cardHeight: 250

    readonly property var items: [
        ["lock", "Блокировка", [Ui.bin + "furry-rice-lock"], false],
        ["moon", "Сон", ["systemctl", "suspend"], false],
        ["door", "Выйти", ["niri", "msg", "action", "quit", "--skip-confirmation"], false],
        ["refresh", "Перезагрузка", ["systemctl", "reboot"], true],
        ["power", "Выключить", ["systemctl", "poweroff"], true],
    ]
    property int current: 0
    onOpened: { current = 0; row.forceActiveFocus() }
    function pick(i) { Ui.close(); Ui.run(items[i][2]) }

    ColumnLayout {
        anchors.fill: parent
        spacing: 18
        IconText {
            Layout.alignment: Qt.AlignHCenter
            icon: "paw"; text: "Пока-пока?"
            color: Theme.primary
            font { family: Theme.font; pixelSize: Theme.px(20); weight: Font.Bold }
        }
        Row {
            id: row
            Layout.alignment: Qt.AlignHCenter
            spacing: 22
            focus: true
            Keys.onLeftPressed: pw.current = (pw.current + pw.items.length - 1) % pw.items.length
            Keys.onRightPressed: pw.current = (pw.current + 1) % pw.items.length
            Keys.onReturnPressed: pw.pick(pw.current)
            Keys.onEscapePressed: Ui.close()
            Repeater {
                model: pw.items
                delegate: Btn {
                    required property var modelData
                    required property int index
                    size: 84
                    icon: modelData[0]
                    label: modelData[1]
                    danger: modelData[3]
                    on: pw.current === index
                    onClicked: pw.pick(index)
                }
            }
        }
    }
}
