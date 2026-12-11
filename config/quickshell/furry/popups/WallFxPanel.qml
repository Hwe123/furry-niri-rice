import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 ✨ Wallpaper & Effects Studio (Mod+Ctrl+A, 🐾 Hub → Студия обоев) — 100% native QML UI.
Popup {
    id: studio
    name: "wallfx"
    cardWidth: 980
    cardHeight: 740

    onOpened: { WallFx.refresh(); body.forceActiveFocus() }

    // compact horizontal chip selector row for effects / filters / camera / light / tint
    component PickerSection: Rectangle {
        id: sec
        property string title: ""
        property var items: []
        property string currentId: ""
        property bool showSwatch: false
        signal picked(string id)

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: col.implicitHeight + 18
        radius: 16
        clip: true
        color: Theme.alpha(Theme.surfaceHigh, 0.58)
        border.width: 1
        border.color: Theme.alpha(Theme.outline, 0.65)

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9 }
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: sec.title
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.Bold }
                }
                Item { Layout.fillWidth: true }
                IconText {
                    readonly property var hit: sec.items.find(x => x.id === sec.currentId) || null
                    icon: hit ? hit.icon || "" : ""
                    text: hit ? hit.label : sec.currentId
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold }
                }
            }

            ListView {
                Layout.fillWidth: true
                implicitHeight: 30
                orientation: ListView.Horizontal
                spacing: 6
                clip: true
                model: sec.items
                boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool on: sec.currentId === modelData.id
                    width: chipRow.implicitWidth + 18
                    height: 28
                    radius: 14
                    color: on ? Theme.primary : Theme.alpha(Theme.surface, chipMa.containsMouse ? 0.92 : 0.65)
                    border.width: 1
                    border.color: on ? Theme.primary : (chipMa.containsMouse ? Theme.primary : Theme.outline)
                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle {
                            visible: sec.showSwatch && chip.modelData.hex !== ""
                            width: 10; height: 10; radius: 5
                            anchors.verticalCenter: parent.verticalCenter
                            color: chip.modelData.hex || Theme.primary
                            border.width: 1
                            border.color: Theme.alpha("#ffffff", 0.5)
                        }
                        IconText {
                            icon: sec.showSwatch && chip.modelData.hex ? "" : chip.modelData.icon || ""
                            text: chip.modelData.label
                            color: chip.on ? Theme.textOnPrimary : Theme.text
                            font { family: Theme.font; pixelSize: Theme.px(11); weight: chip.on ? Font.Bold : Font.Medium }
                        }
                    }
                    MouseArea {
                        id: chipMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sec.picked(chip.modelData.id)
                    }
                }
            }
        }
    }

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
            Btn { size: 36; icon: "arrow_left"; onClicked: Ui.show("hub") }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                IconText {
                    icon: "sparkle"; text: "Студия обоев и эффектов"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(19); weight: Font.Bold }
                }
                Text {
                    text: "39 живых эффектов · 30 фильтров · 9 камер · 8 светов · Rust + FFmpeg"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Rectangle {
                implicitWidth: syncRow.implicitWidth + 18
                implicitHeight: 32
                radius: 16
                color: WallFx.syncColors ? Theme.alpha(Theme.primary, 0.22) : Theme.alpha(Theme.surfaceHigh, 0.7)
                border.width: 1
                border.color: WallFx.syncColors ? Theme.primary : Theme.outline
                Row {
                    id: syncRow
                    anchors.centerIn: parent
                    spacing: 6
                    PixelIcon { name: "palette"; size: 16 }
                    Text { text: WallFx.syncColors ? "Цвета: авто" : "Цвета: выкл"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold } }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: WallFx.syncColors = !WallFx.syncColors }
            }
        }

        // ── presets strip ──
        ListView {
            Layout.fillWidth: true
            implicitHeight: 32
            orientation: ListView.Horizontal
            spacing: 8
            clip: true
            model: WallFx.presets
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: pre
                required property var modelData
                width: preTxt.implicitWidth + 20
                height: 30
                radius: 15
                color: Theme.alpha(preMa.containsMouse ? Theme.primary : Theme.surfaceHigh, preMa.containsMouse ? 0.28 : 0.75)
                border.width: 1
                border.color: preMa.containsMouse ? Theme.primary : Theme.outline
                IconText {
                    id: preTxt
                    anchors.centerIn: parent
                    icon: pre.modelData.icon || ""
                    text: pre.modelData.label
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold }
                }
                MouseArea {
                    id: preMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WallFx.applyPreset(pre.modelData)
                }
            }
        }

        // ── main split: left (preview + gallery), right (controls + actions) ──
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14

            // LEFT COLUMN
            ColumnLayout {
                Layout.preferredWidth: 400
                Layout.minimumWidth: 400
                Layout.maximumWidth: 400
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 10

                // preview card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 238
                    radius: 16
                    clip: true
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.primary

                    Image {
                        anchors.fill: parent
                        source: WallFx.previewPath
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        asynchronous: true
                    }

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 34
                        color: Theme.alpha(Theme.surface, 0.78)
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            Text {
                                Layout.fillWidth: true
                                text: WallFx.pretty(WallFx.selected)
                                color: Theme.text
                                elide: Text.ElideRight
                                font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                            }
                            Text {
                                text: WallFx.flt !== "original" ? WallFx.flt : ""
                                color: Theme.primary
                                font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 17
                        color: Theme.alpha(fileMa.containsMouse ? Theme.primary : Theme.surfaceHigh, fileMa.containsMouse ? 0.25 : 0.75)
                        border.width: 1; border.color: fileMa.containsMouse ? Theme.primary : Theme.outline
                        IconText { anchors.centerIn: parent; icon: "plus"; text: "Свой файл…"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold } }
                        MouseArea { id: fileMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: WallFx.pickCustomFile() }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 17
                        color: Theme.alpha(rndMa.containsMouse ? Theme.primary : Theme.surfaceHigh, rndMa.containsMouse ? 0.25 : 0.75)
                        border.width: 1; border.color: rndMa.containsMouse ? Theme.primary : Theme.outline
                        IconText { anchors.centerIn: parent; icon: "dice"; text: "Случайные"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold } }
                        MouseArea { id: rndMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: WallFx.pickRandom() }
                    }
                }

                // wallpaper gallery
                GridView {
                    id: gal
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: width / 3
                    cellHeight: 82
                    model: WallFx.wallpapers
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        required property string modelData
                        width: gal.cellWidth
                        height: gal.cellHeight
                        readonly property bool sel: WallFx.selected === modelData
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: 10
                            clip: true
                            color: Theme.surface
                            border.width: parent.sel ? 2 : 1
                            border.color: parent.sel ? Theme.primary : Theme.alpha(Theme.outline, 0.7)
                            Image {
                                anchors.fill: parent
                                source: "file://" + parent.parent.modelData
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 240
                                asynchronous: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WallFx.selectWallpaper(parent.parent.modelData)
                            }
                        }
                    }
                }
            }

            // RIGHT COLUMN
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                spacing: 8

                PickerSection {
                    title: "ЖИВОЙ ЭФФЕКТ"
                    items: WallFx.fxList
                    currentId: WallFx.fx
                    onPicked: id => WallFx.fx = id
                }
                PickerSection {
                    title: "ЦВЕТОВОЙ ФИЛЬТР (сразу на превью)"
                    items: WallFx.filterList
                    currentId: WallFx.flt
                    onPicked: id => { WallFx.flt = id; WallFx.updatePreview() }
                }
                PickerSection {
                    title: "ДВИЖЕНИЕ КАМЕРЫ"
                    items: WallFx.camList
                    currentId: WallFx.cam
                    onPicked: id => WallFx.cam = id
                }
                PickerSection {
                    title: "СВЕТ И АНИМАЦИЯ"
                    items: WallFx.lightList
                    currentId: WallFx.light
                    onPicked: id => WallFx.light = id
                }
                PickerSection {
                    title: "ОТТЕНОК ЧАСТИЦ"
                    items: WallFx.tintList
                    currentId: WallFx.tint
                    showSwatch: true
                    onPicked: id => WallFx.tint = id
                }

                Item { Layout.fillHeight: true }

                // status line
                Text {
                    visible: WallFx.status !== ""
                    Layout.fillWidth: true
                    text: WallFx.status
                    color: WallFx.busy ? Theme.primary : Theme.textDim
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold }
                }

                // apply buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true; height: 42; radius: 21
                        opacity: WallFx.busy ? 0.5 : 1
                        color: Theme.alpha(stMa.containsMouse ? Theme.primary : Theme.surfaceHigh, stMa.containsMouse ? 0.25 : 0.85)
                        border.width: 1; border.color: Theme.primary
                        IconText { anchors.centerIn: parent; icon: "picture"; text: "Поставить фото"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold } }
                        MouseArea { id: stMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !WallFx.busy; onClicked: WallFx.applyStatic() }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 42; radius: 21
                        opacity: WallFx.busy ? 0.5 : 1
                        color: Theme.primary
                        IconText { anchors.centerIn: parent; icon: WallFx.busy ? "hourglass" : "film"; text: WallFx.busy ? "Рендер…" : "Живые обои"; color: Theme.textOnPrimary; font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Bold } }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: !WallFx.busy; onClicked: WallFx.applyLive() }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 17
                    opacity: WallFx.animatingAll ? 0.55 : 1
                    color: Theme.alpha(anMa.containsMouse ? Theme.primary : Theme.surfaceHigh, anMa.containsMouse ? 0.2 : 0.65)
                    border.width: 1; border.color: Theme.outline
                    IconText {
                        anchors.centerIn: parent
                        icon: WallFx.animatingAll ? "hourglass" : "rocket"
                        text: WallFx.animatingAll ? "Анимирую все обои в фоне…" : "Анимировать всю коллекцию в фоне"
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.DemiBold }
                    }
                    MouseArea { id: anMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !WallFx.animatingAll; onClicked: WallFx.animateAll(false) }
                }
            }
        }
    }
}
