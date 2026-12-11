import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 🩺 System Diagnostics Panel (Mod+Ctrl+Shift+D, 🐾 Hub → Проверка системы) — QML UI + Rust engine.
Popup {
    id: scWin
    name: "syscheck"
    cardWidth: 820
    cardHeight: 680

    property string filter: "all"     // all | issues | ok

    readonly property var filtered: {
        if (filter === "issues") return SysCheck.items.filter(x => x.level !== "ok")
        if (filter === "ok") return SysCheck.items.filter(x => x.level === "ok")
        return SysCheck.items
    }

    onOpened: {
        body.forceActiveFocus()
        if (!SysCheck.items.length && !SysCheck.running) SysCheck.runCheck(true)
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
            Btn { size: 36; icon: "󰁍"; onClicked: Ui.show("hub") }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: "󰗶  Проверка системы"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(19); weight: Font.Bold }
                }
                Text {
                    text: SysCheck.running ? "Сканирование (Rust)…"
                          : (SysCheck.lastRun ? ("Обновлено в " + SysCheck.lastRun + "  ·  " + (SysCheck.quick ? "быстрая" : "полная")) : "Службы, журнал, диск, GPU, Niri, Noctalia, пакеты")
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.px(11) }
                }
            }
            Btn { size: 36; icon: "󰆏"; onClicked: SysCheck.copyReport() }
            Btn { size: 36; icon: "󰑐"; onClicked: SysCheck.runCheck(SysCheck.quick) }
        }

        // ── summary + filter pills ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { id: "all",    label: "Все · " + SysCheck.items.length },
                    { id: "issues", label: "Проблемы · " + (SysCheck.warnCount + SysCheck.badCount) },
                    { id: "ok",     label: "В порядке · " + SysCheck.okCount }
                ]
                delegate: Rectangle {
                    id: fChip
                    required property var modelData
                    readonly property bool on: scWin.filter === modelData.id
                    implicitWidth: fTxt.implicitWidth + 22
                    height: 32; radius: 16
                    color: on ? Theme.primary : Theme.alpha(Theme.surfaceHigh, fMa.containsMouse ? 0.95 : 0.7)
                    border.width: 1; border.color: on ? Theme.primary : Theme.outline
                    Text {
                        id: fTxt
                        anchors.centerIn: parent
                        text: fChip.modelData.label
                        color: fChip.on ? Theme.textOnPrimary : Theme.text
                        font { family: Theme.font; pixelSize: Theme.px(12); weight: fChip.on ? Font.Bold : Font.Medium }
                    }
                    MouseArea { id: fMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: scWin.filter = fChip.modelData.id }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: qTxt.implicitWidth + 22
                height: 32; radius: 16
                color: Theme.alpha(qMa.containsMouse ? Theme.primary : Theme.surfaceHigh, qMa.containsMouse ? 0.25 : 0.75)
                border.width: 1; border.color: Theme.primary
                Text {
                    id: qTxt
                    anchors.centerIn: parent
                    text: SysCheck.quick ? "󱓞  Полная проверка" : "󰅐  Быстрая проверка"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.DemiBold }
                }
                MouseArea {
                    id: qMa
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    enabled: !SysCheck.running
                    onClicked: SysCheck.runCheck(!SysCheck.quick)
                }
            }
        }

        // ── results list ──
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: scWin.filtered
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                implicitHeight: row.implicitHeight + 16
                radius: 14
                color: Theme.alpha(Theme.surfaceHigh, 0.58)
                border.width: 1
                border.color: modelData.level === "bad" ? Theme.danger
                            : modelData.level === "warn" ? Theme.tertiary
                            : Theme.alpha(Theme.outline, 0.55)

                RowLayout {
                    id: row
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                    spacing: 10

                    Text {
                        text: parent.parent.modelData.level === "ok" ? "󰄬"
                            : parent.parent.modelData.level === "warn" ? "󰀪" : "󰅙"
                        color: parent.parent.modelData.level === "ok" ? Theme.primary
                             : parent.parent.modelData.level === "warn" ? Theme.tertiary : Theme.danger
                        font { family: Theme.font; pixelSize: Theme.px(16); weight: Font.Bold }
                    }
                    Text {
                        Layout.preferredWidth: 132
                        text: parent.parent.modelData.section
                        color: Theme.textDim
                        elide: Text.ElideRight
                        font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: parent.parent.modelData.message
                        color: Theme.text
                        wrapMode: Text.WordWrap
                        font { family: Theme.font; pixelSize: Theme.px(12) }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: scWin.filtered.length === 0
                text: SysCheck.running ? "⏳  Запускаю нативную проверку на Rust…"
                      : (scWin.filter === "issues" ? "󰄬  Проблем и предупреждений нет!" : "Нет данных")
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(13) }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "furry-rice-rs (Rust)  ·  ✅ " + SysCheck.okCount + "  ⚠ " + SysCheck.warnCount + "  ❌ " + SysCheck.badCount + "   ·   Esc — закрыть"
            color: Theme.alpha(Theme.textDim, 0.85)
            font { family: Theme.font; pixelSize: Theme.px(11) }
        }
    }
}
