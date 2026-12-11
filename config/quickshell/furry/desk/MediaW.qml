import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.services
import qs.ui

// 🐾 player: blurred cover behind, cover, title, artist, progress, buttons, small sound bars
Item {
    id: root
    property var s: ({})
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    readonly property string art: player ? player.trackArtUrl : ""

    // position is not pushed by MPRIS: ask for it every second while playing
    Timer { interval: 1000; repeat: true; running: !!root.player && root.player.isPlaying; onTriggered: root.player.positionChanged() }

    Image {
        id: bg
        visible: false
        anchors.fill: parent
        // past the card on every side: the blur fades out at the edges, the card cuts it to its round corners
        anchors.margins: -(root.s.background_padding ?? 16) - 48
        source: root.s.album_art_background !== false ? root.art : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: bg
        source: bg
        visible: bg.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: Math.min(1, (root.s.album_art_blur ?? 24) / 32)
        opacity: 0.35
    }

    Text {
        anchors.centerIn: parent
        visible: !root.player
        text: "󰝚  Сейчас ничего не играет"
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.px(14) }
    }

    RowLayout {
        anchors.fill: parent
        visible: !!root.player
        spacing: 14

        ClippingRectangle {
            Layout.preferredWidth: Math.min(root.height, 110); Layout.preferredHeight: Layout.preferredWidth
            radius: 16
            color: Theme.alpha(Theme.surfaceHigh, 0.8)
            Image { id: cover; anchors.fill: parent; source: root.art; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Text { anchors.centerIn: parent; visible: cover.status !== Image.Ready; text: "󰝚"; color: Theme.primary; font { family: Theme.font; pixelSize: Theme.px(36) } }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 2
            Text { Layout.fillWidth: true; text: root.player ? (root.player.trackTitle || root.player.identity) : ""; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.Bold } }
            Text { Layout.fillWidth: true; text: root.player ? (root.player.trackArtist || root.player.identity) : ""; color: Theme.textDim; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.px(12) } }

            // progress
            Rectangle {
                Layout.fillWidth: true; Layout.topMargin: 6
                visible: !!root.player && root.player.lengthSupported && root.player.length > 0
                height: 4; radius: 2
                color: Theme.alpha(Theme.surfaceHigh, 0.9)
                Rectangle {
                    height: parent.height; radius: 2
                    width: root.player && root.player.length > 0 ? parent.width * Math.min(1, root.player.position / root.player.length) : 0
                    color: Theme.primary
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -6
                    enabled: !!root.player && root.player.canSeek
                    cursorShape: Qt.PointingHandCursor
                    onClicked: e => root.player.position = root.player.length * Math.max(0, Math.min(1, e.x / width))
                }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                spacing: 6
                Btn { size: 30; icon: "󰒮"; onClicked: if (root.player) root.player.previous() }
                Btn { size: 34; icon: root.player && root.player.isPlaying ? "󰏤" : "󰐊"; on: true; onClicked: if (root.player) root.player.togglePlaying() }
                Btn { size: 30; icon: "󰒭"; onClicked: if (root.player) root.player.next() }
                Item { Layout.fillWidth: true }
                // small bars
                Row {
                    visible: root.s.audio_visualizer === true
                    Layout.alignment: Qt.AlignBottom
                    spacing: 2
                    Repeater {
                        model: 14
                        Rectangle {
                            required property int index
                            width: 3; radius: 1.5
                            anchors.bottom: parent.bottom
                            height: 3 + 22 * (Cava.values[index * 2] || 0)
                            color: Theme.primary
                            Behavior on height { NumberAnimation { duration: 60 } }
                        }
                    }
                }
            }
        }
    }
}
