import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

// 🐾 Furry Hub (Mod+X, 🐾 on the bar): the whole rice in one window.
// Tiles still start the rice's tools; one by one they move into this shell.
Popup {
    id: hub
    name: "hub"
    cardWidth: 980
    cardHeight: 760

    onOpened: { RiceState.refresh(); if (!DefaultApps.loaded) DefaultApps.refresh(); grid.forceActiveFocus() }
    onShownChanged: RiceState.watching = shown

    function b(n) { return Ui.bin + n }
    // a name = another window of this shell: switch straight to it (no close + reopen, so the desktop never flashes)
    function go(cmd) {
        if (typeof cmd === "string") { Ui.show(cmd); return }
        if (typeof cmd === "function") { cmd(); return }    // a switch of the shell itself: the Hub stays open
        Ui.launch(cmd)
    }

    readonly property var modes: [["normal", "󰏩  Обычный"], ["film", "󰎁  Кино"], ["night", "󰖔  Ночь"], ["focus", "󱅻  Фокус"]]

    readonly property var tiles: {
        const s = RiceState
        const other = s.channel === "stable" ? "dev" : "stable"
        const t = [
            ["󰋩", "Обои", s.wallName, "walls"],
            ["󰙴", "Студия обоев", "любые обои + эффекты, фильтры, анимация", "wallfx"],
            ["󰇚", "Загрузчик видео", "YouTube, Twitch, HLS, команды ffmpeg", "downloader"],
            ["󰈰", "Живые обои", Live.on ? "включены — нажми, чтобы выключить" : "выключены — нажми, чтобы включить", () => Live.toggle()],
            ["󰿎", "Выбрать видео", "все живые обои с картинками / вперемешку", "live"],
            ["󰐗", "Свои обои", "видео или картинка с компьютера", () => { Ui.close(); Live.add("") }],
            ["󰕮", "Виджеты", "на столе: " + DeskLayouts.active.length + " — выбрать раскладку", "widgets"],
            ["󰊗", "Игровой режим", Game.active ? "ВКЛ — всё лишнее выключено" : "выкл · Mod+G", () => Game.toggle()],
            ["󰚩", "Авто-игры", Game.auto ? "сам включается при запуске игры" : "только вручную", () => Game.setAuto(!Game.auto)],
            ["󰈈", "Убрать / вернуть", "все виджеты с рабочего стола", () => DeskLayouts.toggleAll()],
            ["󰏘", "Цвет системы", Colors.custom ? "свой: " + Colors.custom : "из обоев · любой цвет, пипетка", "color"],
            ["󰈊", "Пипетка", "взять цвет системы прямо с обоев", () => Colors.pick()],
            ["󰖐", "Погода", "свой город, °C / °F, прогноз", "weather"],
            ["󰖩", "Wi-Fi", "выбор сети, пароль, сигнал", "wifi"],
            ["󰖟", "Языки", Keyboard.layouts.map(c => c.split(":")[0].toUpperCase()).join(" · ") + " · " + Keyboard.switchLabel, "lang"],
            ["󰀻", "По умолчанию", DefaultApps.summary, "defaults"],
            ["󰌌", "Клавиши", "шпаргалка всех горячих клавиш", ["niri", "msg", "action", "show-hotkey-overlay"]],
            ["󰖲", "Окна", s.solid ? "обычные — нажми для стекла" : "стеклянные — нажми для обычных", [b("furry-rice-glass"), "toggle"]],
            ["󰃶", "Обои дня", Daily.on ? "вкл — каждый день новые" : "выкл — нажми, чтобы включить", () => Daily.setOn(!Daily.on)],
            ["󰏩", "Интро", s.intro ? "заставка-лапка при входе: вкл" : "заставка-лапка при входе: выкл", [b("furry-rice-intro"), s.intro ? "off" : "on"]],
            ["󰗶", "Проверка системы", "службы, диск, GPU, ядро, Niri (Rust)", "syscheck"],
            ["󰁟", "Обновления", s.version + " · канал " + s.channel, "update"],
            ["󱓞", "Обновить всё", "райс + pacman + AUR + flatpak, со снапшотом", () => { Ui.show("update"); Updates.all() }],
            ["󰘬", "Канал: " + s.channel, "нажми — " + other + (other === "stable" ? " (только релизы)" : " (каждый коммит)"), [b("furry-rice-update"), "--channel", other]],
            ["󰕍", "Откатить", "вернуть прошлую версию райса", "update"],
        ]
        if (s.owner) t.push(["󰅧", "Опубликовать", "отправить мои изменения на GitHub", [b("furry-rice-publish"), "--auto"]])
        return t
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        // ── title ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "󰏩  F U R R Y   R I C E  󰏩"
                color: Theme.primary
                font { family: Theme.font; pixelSize: 26; weight: Font.Black; letterSpacing: 2 }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                readonly property var d: new Date()
                text: (d.getMonth() === 11 && d.getDate() === 31) || (d.getMonth() === 0 && d.getDate() === 1)
                      ? "С Новым годом, пушистик!" : "STAY SOFT · STAY WILD"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: 13; letterSpacing: 4 }
            }
        }

        // ── card: wallpaper, live numbers, modes ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            radius: 18
            color: Theme.alpha(Theme.surfaceHigh, 0.7)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.9)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 16

                Rectangle {
                    Layout.preferredWidth: 224
                    Layout.preferredHeight: 126
                    radius: 12
                    clip: true
                    color: Theme.surface
                    Image {
                        anchors.fill: parent
                        source: RiceState.wallpaper ? "file://" + RiceState.wallpaper : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 448
                        asynchronous: true
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.go("walls") }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "<font color=\"" + Theme.primary + "\">󰋩</font>  " + RiceState.wallName
                        textFormat: Text.StyledText
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: RiceState.stats || "…"
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: 13 }
                    }
                    Row {
                        spacing: 8
                        Repeater {
                            model: hub.modes
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool on: Modes.mode === modelData[0]
                                width: modeText.implicitWidth + 24
                                height: 32
                                radius: 16
                                color: on ? Theme.primary : Theme.alpha(Theme.surface, modeMouse.containsMouse ? 0.9 : 0.6)
                                border.width: 1
                                border.color: on ? Theme.primary : Theme.outline
                                Text {
                                    id: modeText
                                    anchors.centerIn: parent
                                    text: parent.modelData[1]
                                    color: parent.on ? Theme.textOnPrimary : Theme.text
                                    font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                                }
                                MouseArea {
                                    id: modeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Modes.set(parent.modelData[0])
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── tiles ──
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: width / 4
            cellHeight: 84
            model: hub.tiles
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            Keys.onReturnPressed: if (currentIndex >= 0) hub.go(hub.tiles[currentIndex][3])
            Keys.onEscapePressed: Ui.close()

            delegate: Item {
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    id: tile
                    anchors.fill: parent
                    anchors.margins: 5
                    radius: 16
                    readonly property bool hot: tileMouse.containsMouse || grid.currentIndex === parent.index
                    color: Theme.alpha(hot ? Theme.primary : Theme.surfaceHigh, hot ? 0.22 : 0.6)
                    border.width: 1
                    border.color: hot ? Theme.primary : Theme.alpha(Theme.outline, 0.8)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10
                        Text {
                            text: modelData[0]
                            color: Theme.primary          // Nerd Font glyphs, not emoji: they take the wallpaper colour
                            font { family: Theme.font; pixelSize: 26 }
                            Layout.preferredWidth: 32
                            horizontalAlignment: Text.AlignHCenter
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: modelData[1]
                                color: Theme.text
                                font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData[2]
                                color: Theme.textDim
                                font { family: Theme.font; pixelSize: 11 }
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: hub.go(modelData[3])
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Furry Rice " + RiceState.version + " · канал " + RiceState.channel + "   ·   Esc — закрыть"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: 11 }
        }
    }
}
