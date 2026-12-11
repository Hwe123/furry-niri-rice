import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 ⌨ Interactive Keybinds Explorer (🐾 Hub → Бинды и клавиши):
// live parsed from ~/.config/niri/cfg/keybinds.kdl + user.kdl, with category tabs & instant search.
Popup {
    id: kbWin
    name: "keybinds"
    cardWidth: 880
    cardHeight: 690
    focusItem: searchInput

    property string activeCat: "all"
    property string query: ""

    onOpened: {
        query = ""
        searchInput.text = ""
        Keybinds.refresh()
        searchInput.forceActiveFocus()
    }

    readonly property var filtered: {
        const q = query.trim().toLowerCase()
        return Keybinds.items.filter(it => {
            if (activeCat === "custom" && !it.custom) return false
            if (activeCat !== "all" && activeCat !== "custom" && it.cat !== activeCat) return false
            if (!q) return true
            return it.key.toLowerCase().includes(q)
                || it.title.toLowerCase().includes(q)
                || it.action.toLowerCase().includes(q)
                || it.catLabel.toLowerCase().includes(q)
        })
    }

    function catCount(cid) {
        if (cid === "all") return Keybinds.items.length
        if (cid === "custom") return Keybinds.items.filter(x => x.custom).length
        return Keybinds.items.filter(x => x.cat === cid).length
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Btn { size: 36; icon: "󰁍"; onClicked: Ui.show("hub") }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: "󰌌  Бинды и горячие клавиши"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(19); weight: Font.Bold }
                }
                Text {
                    text: "Читается вживую из keybinds.kdl + user.kdl  ·  всего: " + Keybinds.count
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Btn { size: 36; icon: "󰑐"; onClicked: Keybinds.refresh() }
        }

        // ── instant search bar ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 42
            radius: 21
            color: Theme.alpha(Theme.surfaceHigh, 0.8)
            border.width: 1
            border.color: searchInput.activeFocus ? Theme.primary : Theme.outline

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 12 }
                spacing: 10
                Text { text: "󰍉"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(17) } }
                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    color: Theme.text
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.textOnPrimary
                    clip: true
                    font { family: Theme.font; pixelSize: Theme.px(14) }
                    onTextChanged: kbWin.query = text
                    Keys.onEscapePressed: {
                        if (searchInput.text) { searchInput.text = ""; kbWin.query = "" }
                        else Ui.close()
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !searchInput.text
                        text: "Поиск по клавишам или действию (например: скрин, голос, Mod+G, стол…)"
                        color: Theme.alpha(Theme.textDim, 0.72)
                        font { family: Theme.font; pixelSize: Theme.px(12) }
                    }
                }
                Text {
                    visible: searchInput.text !== ""
                    text: "󰅖"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(15) }
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: { searchInput.text = ""; kbWin.query = "" } }
                }
            }
        }

        // ── category pills ──
        ListView {
            Layout.fillWidth: true
            implicitHeight: 34
            orientation: ListView.Horizontal
            spacing: 7
            clip: true
            model: Keybinds.categories
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: cPill
                required property var modelData
                readonly property bool on: kbWin.activeCat === modelData.id
                readonly property int cnt: kbWin.catCount(modelData.id)
                width: cRow.implicitWidth + 20
                height: 32
                radius: 16
                color: on ? Theme.primary : Theme.alpha(Theme.surfaceHigh, cMa.containsMouse ? 0.92 : 0.65)
                border.width: 1
                border.color: on ? Theme.primary : (cMa.containsMouse ? Theme.primary : Theme.outline)
                Behavior on color { ColorAnimation { duration: 120 } }

                Row {
                    id: cRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: cPill.modelData.icon; color: cPill.on ? Theme.textOnPrimary : Theme.primary; font { family: Theme.font; pixelSize: Theme.px(13) } }
                    Text { text: cPill.modelData.label; color: cPill.on ? Theme.textOnPrimary : Theme.text; font { family: Theme.font; pixelSize: Theme.px(12); weight: cPill.on ? Font.Bold : Font.Medium } }
                    Text { text: String(cPill.cnt); color: cPill.on ? Theme.alpha(Theme.textOnPrimary, 0.8) : Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(10) } }
                }
                MouseArea {
                    id: cMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: kbWin.activeCat = cPill.modelData.id
                }
            }
        }

        // ── keybinds list ──
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: kbWin.filtered
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: kRow
                required property var modelData
                width: ListView.view.width
                implicitHeight: Math.max(46, rowLay.implicitHeight + 14)
                radius: 14
                color: Theme.alpha(Theme.surfaceHigh, rowMa.containsMouse ? 0.82 : 0.56)
                border.width: 1
                border.color: rowMa.containsMouse ? Theme.primary : Theme.alpha(Theme.outline, 0.55)
                Behavior on color { ColorAnimation { duration: 110 } }

                MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true }

                RowLayout {
                    id: rowLay
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                    spacing: 12

                    // styled keycap badges
                    Flow {
                        Layout.preferredWidth: 250
                        spacing: 4
                        Repeater {
                            model: kRow.modelData.keys
                            delegate: Row {
                                required property string modelData
                                required property int index
                                spacing: 4
                                Text {
                                    visible: index > 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "+"
                                    color: Theme.textDim
                                    font { family: Theme.font; pixelSize: Theme.px(10) }
                                }
                                Rectangle {
                                    readonly property bool isMod: modelData === "Mod" || modelData === "Print"
                                    width: capTxt.implicitWidth + 14
                                    height: 24
                                    radius: 7
                                    color: isMod ? Theme.alpha(Theme.primary, 0.25) : Theme.alpha(Theme.surface, 0.9)
                                    border.width: 1
                                    border.color: isMod ? Theme.primary : Theme.outline
                                    Text {
                                        id: capTxt
                                        anchors.centerIn: parent
                                        text: parent.parent.modelData
                                        color: parent.isMod ? Theme.primary : Theme.text
                                        font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.Bold }
                                    }
                                }
                            }
                        }
                    }

                    // description
                    Text {
                        Layout.fillWidth: true
                        text: kRow.modelData.title
                        color: Theme.text
                        wrapMode: Text.WordWrap
                        font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Medium }
                    }

                    // category / custom badge
                    Rectangle {
                        implicitWidth: badgeTxt.implicitWidth + 14
                        implicitHeight: 22
                        radius: 11
                        color: kRow.modelData.custom ? Theme.alpha(Theme.secondary, 0.2) : Theme.alpha(Theme.surface, 0.6)
                        border.width: 1
                        border.color: kRow.modelData.custom ? Theme.secondary : Theme.alpha(Theme.outline, 0.7)
                        Text {
                            id: badgeTxt
                            anchors.centerIn: parent
                            text: (kRow.modelData.custom ? "󰓎 " : "") + kRow.modelData.catLabel
                            color: kRow.modelData.custom ? Theme.secondary : Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.px(10); weight: Font.DemiBold }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: kbWin.filtered.length === 0
                text: "󰍉  Ничего не найдено по запросу «" + kbWin.query + "»"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(13) }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Показано: " + kbWin.filtered.length + " из " + Keybinds.count + "   ·   Mod = клавиша Super / Win   ·   Esc — закрыть"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
