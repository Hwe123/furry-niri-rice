import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 default applications selector (🐾 Hub → По умолчанию):
// browser, terminal, file manager, image viewer, video player, text editor.
Popup {
    id: dp
    name: "defaults"
    cardWidth: 740
    cardHeight: 660

    onOpened: { DefaultApps.refresh(); body.forceActiveFocus() }

    ColumnLayout {
        id: body
        anchors.fill: parent
        spacing: 12
        focus: true
        Keys.onEscapePressed: Ui.close()

        // ── header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Btn { size: 36; icon: "󰁍"; onClicked: Ui.show("hub") }
            Text {
                Layout.fillWidth: true
                text: "󰀻  Приложения по умолчанию"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.px(20); weight: Font.Bold }
            }
            Btn { size: 36; icon: "󰑐"; onClicked: DefaultApps.refresh() }
        }

        // ── categories list ──
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: listCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: listCol
                width: parent.width
                spacing: 10

                Repeater {
                    model: DefaultApps.categories
                    delegate: Rectangle {
                        id: catCard
                        required property var modelData
                        readonly property string catId: modelData.id
                        readonly property string activeId: DefaultApps.current[catId] || ""
                        readonly property var list: DefaultApps.apps[catId] || []

                        Layout.fillWidth: true
                        implicitHeight: cardCol.implicitHeight + 24
                        radius: 18
                        color: Theme.alpha(Theme.surfaceHigh, 0.65)
                        border.width: 1
                        border.color: Theme.alpha(Theme.outline, 0.7)

                        ColumnLayout {
                            id: cardCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    text: catCard.modelData.icon
                                    color: Theme.primary
                                    font { family: Theme.font; pixelSize: Theme.px(18) }
                                }
                                Text {
                                    text: catCard.modelData.title
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold }
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: DefaultApps.prettyName(catCard.activeId)
                                    color: Theme.primary
                                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold }
                                }
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 8
                                Repeater {
                                    model: catCard.list
                                    delegate: Rectangle {
                                        id: chip
                                        required property var modelData
                                        readonly property bool on: catCard.activeId === modelData.id
                                        width: chipTxt.implicitWidth + 24
                                        height: 32
                                        radius: 16
                                        color: on ? Theme.primary : Theme.alpha(Theme.surface, chipMa.containsMouse ? 0.92 : 0.6)
                                        border.width: 1
                                        border.color: on ? Theme.primary : (chipMa.containsMouse ? Theme.primary : Theme.outline)
                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        Text {
                                            id: chipTxt
                                            anchors.centerIn: parent
                                            text: (chip.on ? "󰄬  " : "") + chip.modelData.name
                                            color: chip.on ? Theme.textOnPrimary : Theme.text
                                            font { family: Theme.font; pixelSize: Theme.px(12); weight: chip.on ? Font.Bold : Font.Medium }
                                        }
                                        MouseArea {
                                            id: chipMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: DefaultApps.setDefault(catCard.catId, chip.modelData.id)
                                        }
                                    }
                                }
                                Text {
                                    visible: catCard.list.length === 0
                                    text: DefaultApps.loading ? "Поиск приложений…" : "Подходящие приложения не найдены"
                                    color: Theme.textDim
                                    font { family: Theme.font; pixelSize: Theme.px(12) }
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "xdg-mime · ~/.config/xdg-terminals.list   ·   Esc — закрыть"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
