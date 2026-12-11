import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.ui

// 🐾 wallpaper picker (Mod+Shift+Return, Mod+Ctrl+W): every picture in ~/Pictures/Wallpapers.
// Picking one sets it for all screens; the colors of the whole rice follow it.
Popup {
    id: wp
    name: "walls"
    cardWidth: 1120
    cardHeight: 760

    property var files: []
    property string filter: ""
    readonly property var found: filter ? files.filter(f => f.toLowerCase().includes(filter.toLowerCase())) : files
    focusItem: grid
    onOpened: { RiceState.refresh(); lister.running = true; search.text = ""; grid.forceActiveFocus() }

    Process {
        id: lister
        property var acc: []
        command: ["sh", "-c", "find \"$HOME/Pictures/Wallpapers\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) ! -path '*/Live/*' | sort"]
        onStarted: acc = []
        stdout: SplitParser { onRead: l => lister.acc.push(l) }
        onExited: { wp.files = lister.acc; const i = wp.found.indexOf(RiceState.wallpaper); if (i >= 0) grid.currentIndex = i }
    }
    function pick(f) {
        if (!f) return
        RiceState.wallpaper = f
        Ui.run(["noctalia", "msg", "wallpaper-set", f])
        Ui.close()
    }
    function pretty(f) { return f.split("/").pop().replace(/\.[^.]+$/, "").replace(/^[0-9-]+/, "").replace(/-/g, " ") }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            IconText {
                icon: "picture"; text: "Обои"
                color: Theme.primary
                font { family: Theme.font; pixelSize: Theme.px(20); weight: Font.Bold }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 300; Layout.preferredHeight: 36; radius: 18
                color: Theme.alpha(Theme.surfaceHigh, 0.85)
                border.width: 1; border.color: search.activeFocus ? Theme.primary : Theme.outline
                TextInput {
                    id: search
                    anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(13) }
                    onTextChanged: wp.filter = text
                    Keys.onEscapePressed: Ui.close()
                    Keys.onDownPressed: grid.forceActiveFocus()
                    Text { visible: !search.text; anchors.verticalCenter: parent.verticalCenter; text: "поиск…"; color: Theme.textDim; font: search.font }
                }
            }
            Rectangle {
                Layout.preferredWidth: 120; Layout.preferredHeight: 36; radius: 18
                color: rm.containsMouse ? Theme.primary : Theme.alpha(Theme.surfaceHigh, 0.85)
                IconText { anchors.centerIn: parent; icon: "dice"; text: "Случайные"; color: rm.containsMouse ? Theme.textOnPrimary : Theme.text; font { family: Theme.font; pixelSize: Theme.px(12) } }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: wp.pick(wp.found[Math.floor(Math.random() * wp.found.length)]) }
            }
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: width / 4
            cellHeight: cellWidth * 0.62
            model: wp.found
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            Keys.onReturnPressed: wp.pick(wp.found[currentIndex])
            Keys.onEscapePressed: Ui.close()
            delegate: Item {
                required property var modelData
                required property int index
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    id: frame
                    anchors.fill: parent; anchors.margins: 6
                    radius: 14
                    clip: true
                    readonly property bool cur: modelData === RiceState.wallpaper
                    readonly property bool hot: tm.containsMouse || grid.currentIndex === parent.index
                    color: Theme.surface
                    border.width: cur || hot ? 3 : 1
                    border.color: cur ? Theme.primary : hot ? Theme.secondary : Theme.outline
                    scale: hot ? 1.0 : 0.97
                    Behavior on scale { NumberAnimation { duration: 110 } }
                    Image {
                        anchors.fill: parent; anchors.margins: frame.border.width
                        source: "file://" + modelData
                        sourceSize.width: 400
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: frame.border.width }
                        height: 26
                        color: Theme.alpha(Theme.surface, 0.7)
                        visible: frame.hot || frame.cur
                        IconText {
                            anchors.centerIn: parent
                            width: parent.width - 12
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            icon: frame.cur ? "paw" : ""
                            text: wp.pretty(modelData)
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.px(11) }
                        }
                    }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onEntered: grid.currentIndex = index; onClicked: wp.pick(modelData) }
                }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: wp.found.length + " обоев   ·   стрелки + Enter   ·   живые обои и эффекты — в Hub"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
