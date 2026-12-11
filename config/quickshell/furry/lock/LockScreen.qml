import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.services
import qs.ui

// 🐾 what the lock screen shows: blurred wallpaper, big clock, the paw avatar, password field,
// keyboard layout, sleep / reboot / power off.
Item {
    id: root
    property date now: new Date()
    readonly property var ru: Qt.locale("ru_RU")
    readonly property string face: Ui.home + "/.face"
    property bool hasFace: false
    Process {
        running: true
        command: ["test", "-r", root.face]
        onExited: code => root.hasFace = code === 0
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ── background ──
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.darker(Theme.surface, 1.2) }
            GradientStop { position: 1; color: Theme.alpha(Theme.primary, 0.35) }
        }
    }
    Image {
        id: wall
        anchors.fill: parent
        anchors.margins: -80        // the blur darkens the edges: keep them off screen
        source: RiceState.wallpaper && /\.(jpe?g|png|webp|bmp)$/i.test(RiceState.wallpaper) ? "file://" + RiceState.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        sourceSize.width: 1280      // blurred anyway: a smaller copy is quicker
    }
    MultiEffect {
        anchors.fill: wall
        source: wall
        visible: wall.status === Image.Ready
        blurEnabled: true
        blurMax: 64
        blur: 1
        brightness: -0.18
        saturation: 0.1
    }
    Rectangle { anchors.fill: parent; color: Theme.alpha("#000000", 0.25) }

    // ── clock ──
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.12 }
        spacing: 4
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: Theme.text
            font { family: Theme.font; pixelSize: 128; weight: Font.Bold }
            style: Text.Raised; styleColor: Theme.alpha("#000000", 0.4)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property string day: root.ru.dayName(root.now.getDay(), Locale.LongFormat)
            text: day.charAt(0).toUpperCase() + day.slice(1) + ", " + root.now.getDate() + " " + root.ru.monthName(root.now.getMonth(), Locale.LongFormat)
            color: Theme.textDim
            font { family: Theme.font; pixelSize: 22 }
        }
    }

    // ── card with avatar + password ──
    Rectangle {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: parent.height * 0.1
        width: 420; height: 300
        radius: 28
        color: Theme.alpha(Theme.surface, 0.72)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.6)

        // shake on a wrong password
        property real shift: 0
        transform: Translate { x: card.shift }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "shift"; to: -14; duration: 50 }
            NumberAnimation { target: card; property: "shift"; to: 14; duration: 70 }
            NumberAnimation { target: card; property: "shift"; to: -8; duration: 60 }
            NumberAnimation { target: card; property: "shift"; to: 0; duration: 50 }
        }
        Connections {
            target: LockState
            function onFailed() { shake.restart(); field.text = ""; field.forceActiveFocus() }
            function onLockedChanged() { if (LockState.locked) { field.text = ""; field.forceActiveFocus() } }
        }

        Column {
            anchors.centerIn: parent
            spacing: 14
            width: parent.width - 56

            // avatar: ~/.face or the paw
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96; height: 96; radius: 48
                color: Theme.alpha(Theme.primary, 0.25)
                border.width: 3; border.color: Theme.primary
                clip: true
                Image {
                    id: avatar
                    anchors.fill: parent; anchors.margins: 3
                    source: root.hasFace ? "file://" + root.face : ""
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                }
                MultiEffect {
                    anchors.fill: avatar; source: avatar
                    visible: avatar.status === Image.Ready
                    maskEnabled: true; maskSource: avatarMask
                }
                Item { id: avatarMask; anchors.fill: avatar; layer.enabled: true; visible: false; Rectangle { anchors.fill: parent; radius: width / 2 } }
                Text { anchors.centerIn: parent; visible: avatar.status !== Image.Ready; text: "󰏩"; color: Theme.primary; font { family: Theme.font; pixelSize: 48 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Quickshell.env("USER") || ""
                color: Theme.text
                font { family: Theme.font; pixelSize: 18; weight: Font.Bold }
            }

            // password
            Rectangle {
                width: parent.width; height: 52; radius: 26
                color: Theme.alpha(Theme.surfaceHigh, 0.9)
                border.width: field.activeFocus ? 2 : 1
                border.color: LockState.error ? Theme.danger : (field.activeFocus ? Theme.primary : Theme.outline)

                Text {
                    id: lockIcon
                    anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                    text: LockState.busy ? "󰔟" : "󰌾"
                    color: Theme.primary
                    font { family: Theme.font; pixelSize: 18 }
                }
                TextInput {
                    id: field
                    anchors { left: lockIcon.right; right: eye.left; leftMargin: 12; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    focus: true
                    enabled: !LockState.busy
                    echoMode: showPass.checked ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "●"
                    color: Theme.text
                    selectionColor: Theme.primary
                    font { family: Theme.font; pixelSize: 16 }
                    clip: true
                    Component.onCompleted: forceActiveFocus()
                    onAccepted: LockState.submit(text)
                    Keys.onEscapePressed: text = ""
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === "" && !LockState.busy
                        text: "Пароль…"
                        color: Theme.textDim
                        font: field.font
                    }
                }
                Text {
                    id: eye
                    anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    text: showPass.checked ? "󰈈" : "󰈉"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: 18 }
                    QtObject { id: showPass; property bool checked: false }
                    MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: { showPass.checked = !showPass.checked; field.forceActiveFocus() } }
                }
            }

            // status line + keyboard layout
            Item {
                width: parent.width; height: 22
                Text {
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    text: LockState.busy ? "Проверяю…" : (LockState.error || "Enter — разблокировать")
                    color: LockState.error ? Theme.danger : Theme.textDim
                    font { family: Theme.font; pixelSize: 13 }
                }
                Rectangle {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: lay.implicitWidth + 18; height: 22; radius: 11
                    color: Theme.alpha(Theme.primary, 0.2)
                    border.width: 1; border.color: Theme.alpha(Theme.primary, 0.5)
                    Text { id: lay; anchors.centerIn: parent; text: "󰌌 " + (Niri.layoutShort || "—"); color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Niri.nextLayout(); field.forceActiveFocus() } }
                }
            }
        }
    }

    // ── power ──
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 }
        spacing: 18
        Btn { size: 48; icon: "󰤄"; label: "Сон"; onClicked: Ui.run(["systemctl", "suspend"]) }
        Btn { size: 48; icon: "󰜉"; label: "Перезагрузка"; onClicked: Ui.run(["systemctl", "reboot"]) }
        Btn { size: 48; icon: "󰐥"; label: "Выключить"; danger: true; onClicked: Ui.run(["systemctl", "poweroff"]) }
    }
}
