import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.ui

// 🐾 🗕 minimized windows (Mod+Shift+N): click one to bring it back, or bring back all.
Popup {
    id: mm
    name: "min"
    cardWidth: 520
    cardHeight: Math.min(560, 130 + Wins.minimized.length * 56)
    focusItem: list
    onOpened: list.currentIndex = 0

    function pick(i) {
        const w = Wins.minimized[i]
        if (!w) return
        Ui.close()
        Wins.restore(w.id)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            IconText { icon: "window"; text: "Свёрнутые окна"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(20); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            Btn { size: 36; icon: "arrow_up"; onClicked: { Ui.close(); Wins.restoreAll() } }
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: Wins.minimized
            keyNavigationEnabled: true
            Keys.onReturnPressed: mm.pick(currentIndex)
            Keys.onEscapePressed: Ui.close()
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: list.width; height: 50; radius: 14
                readonly property bool sel: ListView.isCurrentItem || ma.containsMouse
                color: sel ? Theme.alpha(Theme.primary, 0.25) : Theme.alpha(Theme.surfaceHigh, 0.6)
                border.width: sel ? 1 : 0; border.color: Theme.primary
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                    spacing: 12
                    IconImage { implicitSize: 28; source: Quickshell.iconPath(row.modelData.app_id || "", "application-x-executable") }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text { Layout.fillWidth: true; text: row.modelData.title || "?"; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(14) } }
                        Text { Layout.fillWidth: true; text: row.modelData.app_id || ""; color: Theme.textDim; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(11) } }
                    }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mm.pick(row.index) }
            }
        }
        Text { Layout.alignment: Qt.AlignHCenter; text: "Enter — вернуть · стрелка вверх — вернуть все · Esc — закрыть"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) } }
    }
}
