import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services

// 🐾 menu of a tray icon (right click): the program's own items — open, settings, quit… —
// with check marks and submenus, in the shell's glass. Esc or a click outside closes it.
Popup {
    id: tm
    name: "tray"
    cardWidth: 300
    cardHeight: col.implicitHeight + 40
    cardX: Ui.trayX - 150
    side: true

    // submenus: a stack of menu handles, the last one is shown
    property var stack: []
    readonly property var item: Ui.trayItem
    onOpened: stack = item && item.menu ? [item.menu] : []

    QsMenuOpener {
        id: opener
        menu: tm.stack.length ? tm.stack[tm.stack.length - 1] : null
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: 2

        // header: icon + name, or "back" inside a submenu
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 6
            spacing: 10
            Text {
                visible: tm.stack.length > 1
                text: "󰁍"
                color: Theme.primary
                font { family: Theme.font; pixelSize: Theme.px(18) }
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: tm.stack = tm.stack.slice(0, -1) }
            }
            IconImage { implicitSize: 22; source: tm.item ? tm.item.icon : "" }
            Text {
                Layout.fillWidth: true
                text: tm.item ? (tm.item.tooltipTitle || tm.item.title || tm.item.id) : ""
                color: Theme.text
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold }
            }
        }

        Repeater {
            model: opener.children
            delegate: Item {
                id: entry
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: modelData.isSeparator ? 9 : 36

                Rectangle {
                    visible: entry.modelData.isSeparator
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                    height: 1
                    color: Theme.alpha(Theme.outline, 0.8)
                }
                Rectangle {
                    visible: !entry.modelData.isSeparator
                    anchors.fill: parent
                    radius: 10
                    color: em.containsMouse && entry.modelData.enabled ? Theme.alpha(Theme.primary, 0.25) : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        spacing: 10
                        // check box / radio, else the item's icon
                        Item {
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            readonly property bool checkable: entry.modelData.buttonType !== QsMenuButtonType.None
                            Rectangle {
                                visible: parent.checkable
                                anchors.fill: parent
                                radius: entry.modelData.buttonType === QsMenuButtonType.RadioButton ? 9 : 5
                                color: entry.modelData.checkState === Qt.Checked ? Theme.primary : "transparent"
                                border.width: 2; border.color: Theme.primary
                                Text { anchors.centerIn: parent; visible: entry.modelData.checkState === Qt.Checked; text: "󰄬"; color: Theme.textOnPrimary; font { family: Theme.font; pixelSize: Theme.px(12) } }
                            }
                            IconImage {
                                visible: !parent.checkable && entry.modelData.icon !== ""
                                anchors.fill: parent
                                source: entry.modelData.icon
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: (entry.modelData.text || "").replace(/_(?=[^_])/, "")    // drop the mnemonic underscore
                            color: entry.modelData.enabled ? Theme.text : Theme.alpha(Theme.textDim, 0.6)
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: Theme.px(13) }
                        }
                        Text { visible: entry.modelData.hasChildren; text: "󰅂"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(14) } }
                    }
                    MouseArea {
                        id: em
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: entry.modelData.enabled
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (entry.modelData.hasChildren) { tm.stack = tm.stack.concat([entry.modelData]); return }
                            entry.modelData.triggered()
                            Ui.close()
                        }
                    }
                }
            }
        }

        Text {
            visible: opener.children.values ? opener.children.values.length === 0 : false
            Layout.fillWidth: true
            Layout.topMargin: 6
            horizontalAlignment: Text.AlignHCenter
            text: "Меню пустое"
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.px(12) }
        }
    }
}
