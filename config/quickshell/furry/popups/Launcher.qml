import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services

// 🐾 app launcher (Mod+Space, 󰀻 on the bar): type to search, ↑↓ Enter, Esc
Popup {
    id: la
    name: "launcher"
    cardWidth: 640
    cardHeight: 560

    property string query: ""
    readonly property var apps: {
        const q = query.toLowerCase().trim()
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay)
        if (!q) return all.slice().sort((a, b) => a.name.localeCompare(b.name))
        const score = e => {
            const n = (e.name || "").toLowerCase()
            if (n.startsWith(q)) return 0
            if (n.includes(q)) return 1
            if ((e.genericName || "").toLowerCase().includes(q)) return 2
            if ((e.keywords || []).join(" ").toLowerCase().includes(q) || (e.comment || "").toLowerCase().includes(q)) return 3
            if ((e.id || "").toLowerCase().includes(q)) return 4
            return 9
        }
        return all.map(e => [score(e), e]).filter(x => x[0] < 9)
                  .sort((a, b) => a[0] - b[0] || a[1].name.localeCompare(b[1].name)).map(x => x[1])
    }
    focusItem: input
    onOpened: { query = ""; input.text = ""; list.currentIndex = 0; input.forceActiveFocus() }
    function launch(e) { if (!e) return; Ui.close(); e.execute() }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: 24
            color: Theme.alpha(Theme.surfaceHigh, 0.85)
            border.width: 1
            border.color: input.activeFocus ? Theme.primary : Theme.outline
            Text {
                id: lens
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                text: "󰏩"
                color: Theme.primary
                font { family: Theme.font; pixelSize: 20 }
            }
            TextInput {
                id: input
                anchors { left: lens.right; right: parent.right; leftMargin: 12; rightMargin: 18; verticalCenter: parent.verticalCenter }
                color: Theme.text
                selectionColor: Theme.primary
                font { family: Theme.font; pixelSize: 16 }
                clip: true
                onTextChanged: { la.query = text; list.currentIndex = 0 }
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onTabPressed: list.incrementCurrentIndex()
                Keys.onReturnPressed: la.launch(la.apps[list.currentIndex])
                Keys.onEnterPressed: la.launch(la.apps[list.currentIndex])
                Keys.onEscapePressed: Ui.close()
                Text {
                    visible: !input.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Найти программу…"
                    color: Theme.textDim
                    font: input.font
                }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: la.apps
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 90
            highlight: Rectangle { radius: 14; color: Theme.alpha(Theme.primary, 0.22); border.width: 1; border.color: Theme.primary }
            delegate: Item {
                required property var modelData
                required property int index
                width: list.width
                height: 54
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12
                    IconImage {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        asynchronous: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Theme.text
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: modelData.comment || modelData.genericName || ""
                            color: Theme.textDim
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: 11 }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: list.currentIndex = index
                    onClicked: la.launch(modelData)
                }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: la.apps.length + " программ   ·   ↑↓ выбрать   ·   Enter запустить   ·   Esc закрыть"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: 11 }
        }
    }
}
