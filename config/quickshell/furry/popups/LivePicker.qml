import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 📼 live wallpapers: every video with its picture — click one to play it; on / off, shuffle,
// your own video or picture, animate every wallpaper. Open: Mod+Ctrl+V, 🐾 Hub → Выбрать видео.
Popup {
    id: lp
    name: "live"
    cardWidth: 1100
    cardHeight: 720
    onOpened: Live.refresh()

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            IconText { icon: "film"; text: "Живые обои"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            IconText {
                icon: Live.blocked && Live.on ? "pause" : Live.shuffling ? "dice" : Live.on ? "play" : ""
                text: Live.blocked && Live.on ? "на паузе: игра или окно на весь экран" : Live.shuffling ? "вперемешку" : Live.on ? Live.pretty(Live.cur) : "выключены"
                color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(12) }
            }
            Toggle { on: Live.on; onToggled: Live.toggle() }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Pill { icon: Live.shuffling ? "check" : "dice"; text: Live.shuffling ? "Вперемешку" : "Вперемешку (каждые 10 мин)"; accent: Live.shuffling; onClicked: Live.shuffle(false) }
            Pill { icon: "plus"; text: "Своё видео или картинка"; onClicked: { Ui.close(); Live.add("") } }
            Pill { visible: Live.animMissing; icon: "hourglass"; text: "Анимировать все обои"; onClicked: Live.animateAll() }
            Item { Layout.fillWidth: true }
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: width / 4
            cellHeight: cellWidth * 9 / 16 + 44
            model: Live.videos
            delegate: Item {
                id: cell
                required property var modelData
                readonly property bool cur: Live.on && Live.cur === modelData.path
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 6
                    radius: 14
                    color: cell.cur ? Theme.alpha(Theme.primary, 0.22) : Theme.alpha(Theme.surfaceHigh, ma.containsMouse ? 0.95 : 0.6)
                    border.width: cell.cur ? 2 : 1
                    border.color: cell.cur || ma.containsMouse ? Theme.primary : Theme.outline
                    scale: ma.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    Rectangle {
                        id: pic
                        x: 6; y: 6; width: parent.width - 12; height: width * 9 / 16
                        radius: 10; clip: true
                        color: Theme.surface
                        Image {
                            anchors.fill: parent
                            source: cell.modelData.poster ? "file://" + cell.modelData.poster : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 360; asynchronous: true
                        }
                        PixelIcon { visible: !cell.modelData.poster; anchors.centerIn: parent; name: "film"; size: 32 }
                        Rectangle {
                            anchors { right: parent.right; top: parent.top; margins: 6 }
                            width: badge.implicitWidth + 12; height: 20; radius: 10
                            color: Theme.alpha(Theme.surface, 0.8)
                            Text {
                                id: badge
                                anchors.centerIn: parent
                                text: cell.modelData.kind === "custom" ? "своё" : cell.modelData.kind === "anim" ? "из обоев" : "видео"
                                color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(10) }
                            }
                        }
                        PixelIcon { visible: cell.cur; anchors.centerIn: parent; name: "play"; size: 32 }
                    }
                    Text {
                        anchors { left: parent.left; right: parent.right; top: pic.bottom; margins: 10; topMargin: 6 }
                        text: cell.modelData.name || "видео"
                        elide: Text.ElideRight
                        color: cell.cur ? Theme.primary : Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Live.state = cell.modelData.path; Live.play(cell.modelData.path, false) }
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: !Live.videos.length
                text: "Живых обоев пока нет — нажми «Анимировать все обои» или «Своё видео»"
                color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(13) }
            }
        }
        Text {
            Layout.fillWidth: true
            text: "Видео без звука, 30 кадров/с. Пока открыта игра или окно на весь экран, видео остановлено полностью — остаётся картинка."
            color: Theme.textDim; wrapMode: Text.Wrap; font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
