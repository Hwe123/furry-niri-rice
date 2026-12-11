import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui

// 🐾 Furry Hub (Mod+X, 🐾 on the bar): the whole rice in one window.
// Tiles still start the rice's tools; one by one they move into this shell.
Popup {
    id: hub
    name: "hub"
    cardWidth: 980
    cardHeight: 770
    focusItem: hubSearch

    property string query: ""
    onOpened: {
        query = ""
        hubSearch.text = ""
        RiceState.refresh()
        if (!DefaultApps.loaded) DefaultApps.refresh()
        grid.currentIndex = 0
        hubSearch.forceActiveFocus()
    }
    onShownChanged: RiceState.watching = shown

    function b(n) { return Ui.bin + n }
    // a name = another window of this shell: switch straight to it (no close + reopen, so the desktop never flashes)
    function go(cmd) {
        if (typeof cmd === "string") { Ui.show(cmd); return }
        if (typeof cmd === "function") { cmd(); return }    // a switch of the shell itself: the Hub stays open
        Ui.launch(cmd)
    }

    readonly property var modes: [["normal", "paw", "Обычный"], ["film", "film", "Кино"], ["night", "moon", "Ночь"], ["focus", "peace_candle", "Фокус"]]

    readonly property var tiles: {
        const s = RiceState
        const other = s.channel === "stable" ? "dev" : "stable"
        // [icon, title, subtitle, action, extra search keywords]
        const t = [
            ["picture", "Обои", s.wallName, "walls", "обои картинка фон wallpaper background"],
            ["sparkle", "Студия обоев", "любые обои + эффекты, фильтры, анимация", "wallfx", "студия эффекты фильтры анимация wallfx shader"],
            ["download", "Загрузчик видео", "YouTube, Twitch, HLS, команды ffmpeg", "downloader", "загрузчик скачать видео youtube twitch tiktok ffmpeg yt-dlp download"],
            ["film", "Живые обои", Live.on ? "включены — нажми, чтобы выключить" : "выключены — нажми, чтобы включить", () => Live.toggle(), "живые видео обои mpvpaper live"],
            ["play", "Выбрать видео", "все живые обои с картинками / вперемешку", "live", "видео живые обои коллекция live"],
            ["plus", "Свои обои", "видео или картинка с компьютера", () => { Ui.close(); Live.add("") }, "добавить свои файл картинка"],
            ["grid", "Виджеты", "на столе: " + DeskLayouts.active.length + " — выбрать раскладку", "widgets", "виджеты стол часы погода плеер widgets desktop"],
            [Terraria.boss.head, "Босс: " + Terraria.boss.name, "нажми — сменить босса (7 боссов Terraria)", () => Terraria.nextBoss(), "босс террария глаз ктулху слизень скелетрон лунный лорд boss terraria"],
            ["gamepad", "Игровой режим", Game.active ? "ВКЛ — всё лишнее выключено" : "выкл · Mod+G", () => Game.toggle(), "игры гейммод фпс game fps gamemode"],
            ["robot", "Авто-игры", Game.auto ? "сам включается при запуске игры" : "только вручную", () => Game.setAuto(!Game.auto), "авто игры game auto"],
            ["eye", "Убрать / вернуть", "все виджеты с рабочего стола", () => DeskLayouts.toggleAll(), "скрыть убрать вернуть виджеты"],
            ["palette", "Цвет системы", Colors.custom ? "свой: " + Colors.custom : "из обоев · любой цвет, пипетка", "color", "цвет палитра тема акцент color theme palette"],
            ["eyedropper", "Пипетка", "взять цвет системы прямо с обоев", () => Colors.pick(), "пипетка цвет picker"],
            ["keyboard", "Бинды и клавиши", Keybinds.count + " биндов по категориям + поиск", "keybinds", "бинды клавиши горячие шпаргалка хоткеи binds keybinds hotkeys shortcuts"],
            ["wrench", "По умолчанию", DefaultApps.summary, "defaults", "по умолчанию браузер терминал файлы видео default apps mime"],
            ["ram", "Монитор системы", "живые графики CPU, GPU, RAM, сеть", "sysmon", "монитор процессор видеокарта температура память sysmon cpu gpu ram btop"],
            ["mic", "Голосовой ввод", "офлайн диктовка · Mod+Ctrl+M", () => { Ui.close(); Ui.run([b("furry-rice-voice")]) }, "голос войс микрофон диктовка whisper voice"],
            ["cloud", "Погода", "свой город, °C / °F, прогноз", "weather", "погода город температура weather"],
            ["wifi", "Wi-Fi", "выбор сети, пароль, сигнал", "wifi", "вайфай сеть интернет wifi network"],
            ["globe", "Языки", Keyboard.layouts.map(c => c.split(":")[0].toUpperCase()).join(" · ") + " · " + Keyboard.switchLabel, "lang", "языки раскладка клавиатура ru en lang keyboard"],
            ["window", "Окна", s.solid ? "обычные — нажми для стекла" : "стеклянные — нажми для обычных", [b("furry-rice-glass"), "toggle"], "окна стекло прозрачность блюр glass blur solid"],
            ["calendar", "Обои дня", Daily.on ? "вкл — каждый день новые" : "выкл — нажми, чтобы включить", () => Daily.setOn(!Daily.on), "обои дня daily"],
            ["paw", "Интро", s.intro ? "заставка-лапка при входе: вкл" : "заставка-лапка при входе: выкл", [b("furry-rice-intro"), s.intro ? "off" : "on"], "интро заставка лапка intro"],
            ["heart", "Проверка системы", "службы, диск, GPU, ядро, Niri (Rust)", "syscheck", "проверка диагностика ошибки система doctor syscheck"],
            ["arrow_up", "Обновления", s.version + " · канал " + s.channel, "update", "обновления апдейт версия update release"],
            ["rocket", "Обновить всё", "райс + pacman + AUR + flatpak, со снапшотом", () => { Ui.show("update"); Updates.all() }, "обновить всё pacman aur flatpak update all"],
            ["branch", "Канал: " + s.channel, "нажми — " + other + (other === "stable" ? " (только релизы)" : " (каждый коммит)"), [b("furry-rice-update"), "--channel", other], "канал stable dev channel"],
            ["undo", "Откатить", "вернуть прошлую версию райса", "update", "откат rollback вернуть версию"],
        ]
        if (s.owner) t.push(["upload", "Опубликовать", "отправить мои изменения на GitHub", [b("furry-rice-publish"), "--auto"], "опубликовать гитхаб github publish"])
        return t
    }

    readonly property var filteredTiles: {
        const q = query.trim().toLowerCase()
        if (!q) return tiles
        return tiles.filter(item => {
            const hay = (item[1] + " " + item[2] + " " + (item[4] || "")).toLowerCase()
            return q.split(/\s+/).every(word => hay.includes(word))
        })
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        // ── title ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14
                PixelIcon { name: "swords"; size: 32; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "T E R R A R I A   R I C E  ·  v 4 . 2"
                    color: Theme.goldBright
                    font { family: Theme.font; pixelSize: Theme.px(26); weight: Font.Black; letterSpacing: 2 }
                    style: Text.Outline; styleColor: Theme.pixelDark
                }
                PixelIcon { name: "swords"; size: 32; anchors.verticalCenter: parent.verticalCenter }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                readonly property var d: new Date()
                text: (d.getMonth() === 11 && d.getDate() === 31) || (d.getMonth() === 0 && d.getDate() === 1)
                      ? "С Новым годом, искатель приключений!" : "PIXEL WORLD · " + Terraria.boss.name.toUpperCase()
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(13); letterSpacing: 3 }
            }
        }

        // ── card: wallpaper, live numbers, modes ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            radius: 0
            color: Theme.alpha(Theme.slotBlue, 0.85)
            border.width: 2
            border.color: Theme.pixelDark

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 16

                Rectangle {
                    Layout.preferredWidth: 224
                    Layout.preferredHeight: 126
                    radius: 0
                    clip: true
                    color: Theme.pixelDark
                    border.width: 2
                    border.color: Theme.gold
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
                    IconText {
                        icon: "picture"
                        text: RiceState.wallName
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(16); weight: Font.Bold }
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: RiceState.stats || "…"
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.px(13) }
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
                                IconText {
                                    id: modeText
                                    anchors.centerIn: parent
                                    icon: parent.modelData[1]
                                    text: parent.modelData[2]
                                    color: parent.on ? Theme.textOnPrimary : Theme.text
                                    font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.DemiBold }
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

        // ── live search bar ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 40
            radius: 0
            color: Theme.alpha(Theme.slotBlue, 0.92)
            border.width: 2
            border.color: hubSearch.activeFocus ? Theme.gold : Theme.pixelDark

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 12 }
                spacing: 10
                PixelIcon { name: "magnifier"; size: 16 }
                TextInput {
                    id: hubSearch
                    Layout.fillWidth: true
                    color: Theme.text
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.textOnPrimary
                    clip: true
                    font { family: Theme.font; pixelSize: Theme.px(13) }
                    onTextChanged: { hub.query = text; grid.currentIndex = 0 }
                    Keys.onReturnPressed: if (hub.filteredTiles.length > 0) hub.go(hub.filteredTiles[Math.max(0, grid.currentIndex)][3])
                    Keys.onEnterPressed: if (hub.filteredTiles.length > 0) hub.go(hub.filteredTiles[Math.max(0, grid.currentIndex)][3])
                    Keys.onDownPressed: if (grid.count > 0) grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
                    Keys.onUpPressed: if (grid.count > 0) grid.currentIndex = Math.max(0, grid.currentIndex - 1)
                    Keys.onEscapePressed: {
                        if (hubSearch.text) { hubSearch.text = ""; hub.query = "" }
                        else Ui.close()
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !hubSearch.text
                        text: "Найти функцию в Hub… (бинды, обои, игры, wifi, голос, видео…)"
                        color: Theme.alpha(Theme.textDim, 0.72)
                        font { family: Theme.font; pixelSize: Theme.px(12) }
                    }
                }
                PixelIcon {
                    size: 16
                    visible: hubSearch.text !== ""
                    name: "cross"
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: { hubSearch.text = ""; hub.query = "" } }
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
            cellHeight: 82
            model: hub.filteredTiles
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            Keys.onReturnPressed: if (currentIndex >= 0 && currentIndex < hub.filteredTiles.length) hub.go(hub.filteredTiles[currentIndex][3])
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
                        PixelIcon {
                            name: modelData[0]          // ⚔ pixel sprite
                            size: 32
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: modelData[1]
                                color: Theme.text
                                font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold }
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData[2]
                                color: Theme.textDim
                                font { family: Theme.font; pixelSize: Theme.px(11) }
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

        IconText {
            visible: hub.filteredTiles.length === 0
            Layout.alignment: Qt.AlignHCenter
            icon: "magnifier"; text: "По запросу «" + hub.query + "» ничего не найдено"
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.px(13) }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Furry Rice " + RiceState.version + " · канал " + RiceState.channel + "   ·   Enter — открыть   ·   Esc — закрыть"
            color: Theme.alpha(Theme.textDim, 0.8)
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
