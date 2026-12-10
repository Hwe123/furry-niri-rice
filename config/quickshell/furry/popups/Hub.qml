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

    onOpened: { RiceState.refresh(); grid.forceActiveFocus() }
    onShownChanged: RiceState.watching = shown

    function b(n) { return Ui.bin + n }
    function go(cmd) { Ui.close(); Ui.run(cmd) }

    readonly property var modes: [["normal", "🐾 Обычный"], ["film", "🎬 Кино"], ["night", "🌙 Ночь"], ["focus", "🧘 Фокус"]]

    readonly property var tiles: {
        const s = RiceState
        const other = s.channel === "stable" ? "dev" : "stable"
        const t = [
            ["🖼", "Обои", s.wallName, ["qs", "-c", "furry", "ipc", "call", "furry", "toggle", "walls"]],
            ["✨", "Студия обоев", "любые обои + эффекты, фильтры, анимация", [b("furry-niri-wallfx")]],
            ["🎞", "Живые обои", s.live ? "включены — нажми, чтобы выключить" : "выключены — нажми, чтобы включить", [b("furry-niri-live"), "toggle"]],
            ["📼", "Выбрать видео", "конкретные живые обои / перемешать", [b("furry-niri-live")]],
            ["➕", "Свои обои", "видео или картинка с компьютера", [b("furry-niri-live"), "add"]],
            ["▦", "Виджеты", s.widgets >= 0 ? "на столе: " + s.widgets + " — выбрать раскладку" : "выбрать раскладку", [b("furry-niri-widgets"), "pick"]],
            ["🎮", "Игровой режим", s.game ? "ВКЛ — всё лишнее выключено" : "выкл · Mod+G", [b("furry-niri-game"), "toggle"]],
            ["🤖", "Авто-игры", s.gameAuto ? "сам включается при запуске игры" : "только вручную", [b("furry-niri-game"), "auto", s.gameAuto ? "off" : "on"]],
            ["👁", "Убрать / вернуть", "все виджеты с рабочего стола", [b("furry-niri-widgets"), "toggle"]],
            ["🎨", "Цвет системы", "любой цвет / пипетка с обоев", [b("furry-niri-color")]],
            ["💧", "Пипетка", "взять цвет системы прямо с обоев", [b("furry-niri-color"), "pick"]],
            ["☁", "Погода", "свой город, °C / °F", [b("furry-niri-weather")]],
            ["📶", "Wi-Fi", "выбор сети, пароль, сигнал", [b("furry-niri-wifi")]],
            ["🌐", "Языки", "раскладки клавиатуры", [b("furry-niri-lang")]],
            ["⌨", "Клавиши", "шпаргалка всех горячих клавиш", ["niri", "msg", "action", "show-hotkey-overlay"]],
            ["🪟", "Окна", s.solid ? "обычные — нажми для стекла" : "стеклянные — нажми для обычных", [b("furry-niri-glass"), "toggle"]],
            ["📅", "Обои дня", s.daily ? "вкл — каждый день новые" : "выкл — нажми, чтобы включить", [b("furry-niri-daily"), s.daily ? "off" : "on"]],
            ["🐾", "Интро", s.intro ? "заставка-лапка при входе: вкл" : "заставка-лапка при входе: выкл", [b("furry-niri-intro"), s.intro ? "off" : "on"]],
            ["🩺", "Проверка системы", "службы, диск, клавиши, ядро, батарея", ["kitty", "--hold", "--title", "Проверка системы", b("system-check")]],
            ["⬆", "Обновления", s.version + " · канал " + s.channel, [b("furry-niri-update-center")]],
            ["🚀", "Обновить всё", "райс + pacman + AUR + flatpak, со снапшотом", [b("furry-niri-update-center"), "--all"]],
            ["🔀", "Канал: " + s.channel, "нажми — " + other + (other === "stable" ? " (только релизы)" : " (каждый коммит)"), [b("furry-niri-update"), "--channel", other]],
            ["↶", "Откатить", "вернуть прошлую версию райса", [b("furry-niri-update-center"), "--rollback"]],
        ]
        if (s.owner) t.push(["📤", "Опубликовать", "отправить мои изменения на GitHub", [b("furry-niri-publish"), "--auto"]])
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
                text: "🐾  F U R R Y   N I R I  🐾"
                color: Theme.primary
                font { family: Theme.font; pixelSize: 26; weight: Font.Black; letterSpacing: 2 }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                readonly property var d: new Date()
                text: (d.getMonth() === 11 && d.getDate() === 31) || (d.getMonth() === 0 && d.getDate() === 1)
                      ? "С Новым годом, пушистик!" : "STAY SOFT · STAY WILD"
                color: Theme.onSurfaceVariant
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
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.go(["qs", "-c", "furry", "ipc", "call", "furry", "toggle", "walls"]) }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "🖼  " + RiceState.wallName
                        color: Theme.onSurface
                        font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: RiceState.stats || "…"
                        color: Theme.onSurfaceVariant
                        font { family: Theme.font; pixelSize: 13 }
                    }
                    Row {
                        spacing: 8
                        Repeater {
                            model: hub.modes
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool on: RiceState.mode === modelData[0]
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
                                    color: parent.on ? Theme.onPrimary : Theme.onSurface
                                    font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
                                }
                                MouseArea {
                                    id: modeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { RiceState.mode = parent.modelData[0]; Ui.run([hub.b("furry-niri-mode"), parent.modelData[0]]) }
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
                            font.pixelSize: 24
                            Layout.preferredWidth: 32
                            horizontalAlignment: Text.AlignHCenter
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: modelData[1]
                                color: Theme.onSurface
                                font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData[2]
                                color: Theme.onSurfaceVariant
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
            text: "Furry Niri Rice " + RiceState.version + " · канал " + RiceState.channel + "   ·   Esc — закрыть"
            color: Theme.alpha(Theme.onSurfaceVariant, 0.8)
            font { family: Theme.font; pixelSize: 11 }
        }
    }
}
