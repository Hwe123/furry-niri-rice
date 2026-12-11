import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 ▦ desktop widgets: a little picture of every layout drawn over your wallpaper — click one to apply it;
// below, every widget on / off one by one; move and resize them (🖐) or hide them for now (👁).
// Open: Mod+Ctrl+D, 🐾 Hub → Виджеты, `furry-rice-widgets pick`.
Popup {
    id: wp
    name: "widgets"
    cardWidth: 1180
    cardHeight: 720
    onOpened: RiceState.refresh()

    readonly property string wall: RiceState.wallpaper ? "file://" + RiceState.wallpaper : ""

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            IconText { icon: "grid"; text: "Виджеты рабочего стола"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            Text { text: "сейчас: " + DeskLayouts.active.length; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(13) } }
        }

        // every layout, drawn to scale over the wallpaper
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            rowSpacing: 12; columnSpacing: 12
            Repeater {
                model: DeskLayouts.variants
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool cur: DeskLayouts.isCurrent(modelData)
                    Layout.fillWidth: true
                    Layout.preferredHeight: shot.height + 62
                    radius: 16
                    color: cur ? Theme.alpha(Theme.primary, 0.22) : Theme.alpha(Theme.surfaceHigh, ma.containsMouse ? 0.95 : 0.6)
                    border.width: cur ? 2 : 1
                    border.color: cur || ma.containsMouse ? Theme.primary : Theme.outline
                    scale: ma.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: 90 } }

                    Rectangle {
                        id: shot
                        x: 8; y: 8; width: parent.width - 16; height: width * 9 / 16
                        radius: 10; clip: true
                        color: Theme.surface
                        Image { anchors.fill: parent; source: wp.wall; fillMode: Image.PreserveAspectCrop; sourceSize.width: 400; asynchronous: true; cache: true }
                        readonly property real k: width / 1920
                        Repeater {
                            model: card.modelData.ids
                            Rectangle {
                                required property string modelData
                                readonly property var b: card.modelData.over[modelData] || DeskLayouts.byId[modelData].box
                                x: (b[0] - b[2] / 2) * shot.k; y: (b[1] - b[3] / 2) * shot.k
                                width: b[2] * shot.k; height: b[3] * shot.k
                                radius: 4
                                color: modelData === "banner" || modelData === "visualizer" ? "transparent" : Theme.alpha(Theme.surface, 0.72)
                                border.width: 1; border.color: Theme.alpha(Theme.primary, 0.8)
                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - 2
                                    horizontalAlignment: Text.AlignHCenter
                                    text: DeskLayouts.short[parent.modelData] || ""
                                    elide: Text.ElideRight
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: Theme.px(8); weight: Font.Bold }
                                }
                            }
                        }
                    }
                    Column {
                        anchors { left: parent.left; right: parent.right; top: shot.bottom; margins: 10; topMargin: 6 }
                        spacing: 1
                        Text {
                            width: parent.width
                            text: card.modelData.key + "  ·  " + DeskLayouts.variantName(card.modelData)
                            elide: Text.ElideRight
                            color: card.cur ? Theme.primary : Theme.text
                            font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold }
                        }
                        Text {
                            width: parent.width
                            text: DeskLayouts.variantAbout(card.modelData) || " "
                            elide: Text.ElideRight
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.px(10) }
                        }
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: DeskLayouts.applyPreset(card.modelData.key, false) }
                }
            }
        }

        // one by one
        Text { text: "Свой набор — включай и выключай по одному:"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold } }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: DeskLayouts.catalog
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool on: DeskLayouts.active.includes(modelData.id)
                    width: t.implicitWidth + 28; height: 34; radius: 17
                    color: on ? Theme.primary : Theme.alpha(Theme.surfaceHigh, cm.containsMouse ? 1 : 0.75)
                    border.width: 1; border.color: on ? Theme.primary : Theme.outline
                    IconText {
                        id: t
                        anchors.centerIn: parent
                        icon: chip.on ? "check" : (DeskLayouts.typeIcon[chip.modelData.type] || "")
                        text: chip.modelData.label.replace(/\s*\(.*\)$/, "")
                        color: chip.on ? Theme.textOnPrimary : Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold }
                    }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: DeskLayouts.toggleOne(chip.modelData.id) }
                }
            }
        }

        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Pill { icon: "move"; text: "Положение и размер"; onClicked: { Ui.close(); Desk.setEditing(true) } }
            Pill { icon: Desk.hidden ? "eye" : "eye_off"; text: Desk.hidden ? "Показать" : "Спрятать на время"; onClicked: Desk.setHidden("toggle") }
            Item { Layout.fillWidth: true }
            Text { text: "Mod+Ctrl+E — двигать · Mod+Ctrl+D — это окно"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(11) } }
        }
    }
}
