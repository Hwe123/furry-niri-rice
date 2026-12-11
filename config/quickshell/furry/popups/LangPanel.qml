import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 🌐 keyboard languages: click one to switch, ✕ removes it, search to add any language (up to 4),
// which keys switch the language, how fast keys repeat. Open: 🌐 on the bar, Mod+Ctrl+I, 🐾 Hub → Языки.
Popup {
    id: lp
    name: "lang"
    cardWidth: 640
    cardHeight: 640
    focusItem: search
    onOpened: { Keyboard.loadAll(); search.text = "" }

    readonly property var found: {
        const q = search.text.trim().toLowerCase()
        if (!q) return []
        return Keyboard.all.filter(l => !Keyboard.layouts.includes(l.code) && (l.name.toLowerCase().includes(q) || l.code.toLowerCase().startsWith(q))).slice(0, 40)
    }

    component Segment: Rectangle {
        id: seg
        property var items: []        // [[key, label, hint]]
        property string current: ""
        signal chose(string key)
        Layout.fillWidth: true
        implicitHeight: 42
        radius: 21
        color: Theme.alpha(Theme.surfaceHigh, 0.8)
        border.width: 1; border.color: Theme.outline
        Row {
            anchors.fill: parent; anchors.margins: 4
            Repeater {
                model: seg.items
                Rectangle {
                    required property var modelData
                    width: (seg.width - 8) / seg.items.length; height: parent.height
                    radius: height / 2
                    color: seg.current === modelData[0] ? Theme.primary : (ma.containsMouse ? Theme.alpha(Theme.primary, 0.2) : "transparent")
                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData[1]
                        color: seg.current === parent.modelData[0] ? Theme.textOnPrimary : Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold }
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: seg.chose(parent.modelData[0]) }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            IconText { icon: "globe"; text: "Языки"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            Text { text: "переключение: " + Keyboard.switchLabel; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(12) } }
        }

        // the languages you have
        Flow {
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: Keyboard.layouts
                Rectangle {
                    id: chip
                    required property string modelData
                    required property int index
                    readonly property bool cur: Niri.layoutIndex === index
                    width: Math.min(290, row.implicitWidth + 28); height: 52
                    radius: 18
                    color: cur ? Theme.alpha(Theme.primary, 0.9) : Theme.alpha(Theme.surfaceHigh, chipMa.containsMouse ? 1 : 0.75)
                    border.width: 1; border.color: cur ? Theme.primary : Theme.outline
                    MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Keyboard.switchTo(chip.index) }
                    RowLayout {
                        id: row
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10
                        spacing: 8
                        Rectangle {
                            implicitWidth: Math.max(38, flagA.implicitWidth + 12); implicitHeight: 24; radius: 0
                            color: Theme.alpha(Theme.slotBlue, 0.95); border.width: 2; border.color: Theme.gold
                            Text { id: flagA; anchors.centerIn: parent; text: Keyboard.flag(chip.modelData); color: Theme.goldBright; font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold } }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: Keyboard.nameOf(chip.modelData)
                            elide: Text.ElideRight
                            color: chip.cur ? Theme.textOnPrimary : Theme.text
                            font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold }
                        }
                        PixelIcon {
                            size: 16
                            visible: Keyboard.layouts.length > 1
                            name: "cross"
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Keyboard.remove(chip.modelData) }
                         }
                    }
                }
            }
        }

        // add one
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 46
            radius: 23
            color: Theme.alpha(Theme.surfaceHigh, 0.85)
            border.width: 1; border.color: search.activeFocus ? Theme.primary : Theme.outline
            opacity: Keyboard.layouts.length >= 4 ? 0.5 : 1
            PixelIcon {
                size: 16
                anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                name: "plus"
             }
            TextInput {
                id: search
                anchors.fill: parent; anchors.leftMargin: 44; anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text; selectionColor: Theme.primary; selectedTextColor: Theme.textOnPrimary
                font { family: Theme.font; pixelSize: Theme.px(14) }
                Keys.onReturnPressed: if (lp.found.length) { Keyboard.add(lp.found[list.currentIndex].code); text = "" }
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onEscapePressed: Ui.close()
                onTextChanged: list.currentIndex = 0
                Text {
                    visible: !search.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: Keyboard.layouts.length >= 4 ? "уже 4 языка — убери один, чтобы добавить" : "Добавить язык: начни печатать (German, Japanese, de…)"
                    color: Theme.textDim; font: search.font
                }
            }
        }
        ListView {
            id: list
            visible: lp.found.length > 0
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 4
            model: lp.found
            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index
                width: list.width; height: 40; radius: 12
                color: ListView.isCurrentItem || im.containsMouse ? Theme.alpha(Theme.primary, 0.22) : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                    spacing: 10
                    Rectangle {
                            implicitWidth: Math.max(38, flagB.implicitWidth + 12); implicitHeight: 24; radius: 0
                            color: Theme.alpha(Theme.slotBlue, 0.95); border.width: 2; border.color: Theme.gold
                            Text { id: flagB; anchors.centerIn: parent; text: Keyboard.flag(item.modelData.code); color: Theme.goldBright; font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold } }
                        }
                    Text { Layout.fillWidth: true; text: item.modelData.name; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13) } }
                    Text { text: item.modelData.code; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) } }
                }
                MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Keyboard.add(item.modelData.code); search.text = "" } }
            }
        }
        Item { visible: !list.visible; Layout.fillHeight: true }

        IconText { icon: "keyboard"; text: "Клавиши переключения языка"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold } }
        Segment {
            items: Keyboard.switchKeys.map(k => [k[0], k[2]])
            current: Keyboard.switchKey
            onChose: k => Keyboard.setSwitchKey(k)
        }
        IconText { icon: "clock"; text: "Повтор клавиш при удержании"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold } }
        Segment {
            items: Keyboard.repeats.map(r => [r[0], r[3]])
            current: Keyboard.repeat
            onChose: k => Keyboard.setRepeat(k)
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.Wrap
            text: "Alt+Shift — ещё и сочетание в редакторах кода и Studio: там язык может переключиться сам. Ctrl+Shift или Caps Lock ни с чем не спорят."
            color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
