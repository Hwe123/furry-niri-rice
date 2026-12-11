import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

// 🐾 clipboard history (Mod+V): type to search, Enter pastes, Shift+Enter only copies, Delete removes
Popup {
    id: cb
    name: "clip"
    cardWidth: 680
    cardHeight: 620

    property string query: ""
    readonly property var items: {
        const q = query.toLowerCase()
        return q ? Clip.items.filter(i => !i.image && i.text.toLowerCase().includes(q)) : Clip.items
    }
    focusItem: input
    onOpened: { Clip.refresh(); input.text = ""; list.currentIndex = 0; input.forceActiveFocus() }
    function pick(i, paste) { const it = items[i]; if (!it) return; Ui.close(); Clip.use(it, paste) }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 22
                color: Theme.alpha(Theme.surfaceHigh, 0.85)
                border.width: 1
                border.color: input.activeFocus ? Theme.primary : Theme.outline
                Text { id: ic; anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                       text: "󰅌"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(18) } }
                TextInput {
                    id: input
                    anchors { left: ic.right; right: parent.right; leftMargin: 12; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(15) }
                    clip: true
                    onTextChanged: { cb.query = text; list.currentIndex = 0 }
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    Keys.onReturnPressed: e => cb.pick(list.currentIndex, !(e.modifiers & Qt.ShiftModifier))
                    Keys.onEnterPressed: e => cb.pick(list.currentIndex, !(e.modifiers & Qt.ShiftModifier))
                    Keys.onDeletePressed: { const it = cb.items[list.currentIndex]; if (it) Clip.remove(it) }
                    Keys.onEscapePressed: Ui.close()
                    Text { visible: !input.text; anchors.verticalCenter: parent.verticalCenter
                           text: "Буфер обмена — поиск…"; color: Theme.textDim; font: input.font }
                }
            }
            Rectangle {
                Layout.preferredWidth: 110; Layout.preferredHeight: 44; radius: 22
                color: wm.containsMouse ? Theme.danger : Theme.alpha(Theme.surfaceHigh, 0.85)
                Text { anchors.centerIn: parent; text: "󰆴 Очистить"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(12) } }
                MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Clip.wipe() }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: cb.items
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 80
            highlight: Rectangle { radius: 14; color: Theme.alpha(Theme.primary, 0.22); border.width: 1; border.color: Theme.primary }
            delegate: Item {
                required property var modelData
                required property int index
                width: list.width
                height: modelData.image ? 110 : Math.min(84, txt.implicitHeight + 22)
                Rectangle { anchors.fill: parent; radius: 14; color: Theme.alpha(Theme.surfaceHigh, 0.45) }
                Image {
                    visible: modelData.image
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 8 }
                    width: 170
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    source: modelData.image ? "file://" + Clip.thumb(modelData) : ""
                    // the file is written a moment later: try again once
                    onStatusChanged: if (status === Image.Error && !retried) { retried = true; retry.start() }
                    property bool retried: false
                    Timer { id: retry; interval: 400; onTriggered: { const s = parent.source; parent.source = ""; parent.source = s } }
                }
                Text {
                    id: txt
                    anchors { left: parent.left; right: del.left; verticalCenter: parent.verticalCenter; leftMargin: modelData.image ? 190 : 14; rightMargin: 8 }
                    text: modelData.image ? "🖼 картинка" : modelData.text
                    color: Theme.text
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.px(13) }
                }
                Text {
                    id: del
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: "✕"; color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(13) }
                    z: 2
                    MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: Clip.remove(modelData) }
                }
                MouseArea {
                    anchors { fill: parent; rightMargin: 40 }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: list.currentIndex = index
                    onClicked: cb.pick(index, true)
                }
            }
            Text {
                anchors.centerIn: parent
                visible: cb.items.length === 0
                text: "󰏩  Пусто — скопируй что-нибудь"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(13) }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Enter — вставить   ·   Shift+Enter — только скопировать   ·   Delete — удалить   ·   Esc"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
