import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// ⚔ Authentic Terraria 1.4 Boss Health Bar widget!
// Displays the active Terraria Boss head icon, ornate gold/iron pixel border,
// segmented crimson HP fill reacting live to CPU/GPU load + boss clicks, and system vitals.
// Click = switch to next Terraria Boss; Scroll = prev/next boss.
Item {
    id: root
    property var s: ({})

    readonly property var boss: Terraria.boss
    readonly property real hp: Terraria.hpRatio

    ColumnLayout {
        anchors.fill: parent
        spacing: 4

        // Boss Name & Quote / Vitals header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            IconText {
                icon: root.boss.head; text: root.boss.name
                color: Theme.goldBright
                font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Bold }
                style: Text.Outline
                styleColor: Theme.pixelDark
                renderType: Text.NativeRendering
            }
            Item { Layout.fillWidth: true }
            Text {
                text: ma.containsMouse
                      ? root.boss.quote
                      : ("HP " + Terraria.hpCurrent + " / " + root.boss.hpMax + "  ·  CPU " + Math.round(Sysmon.now.cpu_usage || 0) + "%")
                color: ma.containsMouse ? root.boss.accent : Theme.textDim
                font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Medium }
                style: Text.Outline
                styleColor: Theme.pixelDark
                elide: Text.ElideRight
                renderType: Text.NativeRendering
            }
        }

        // Ornate Terraria Boss Bar frame
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            spacing: 0

            // Left ornate Boss Head medallion
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 28
                radius: 0
                color: Theme.alpha("#1b2242", 0.96)
                border.width: 2
                border.color: ma.containsMouse ? Theme.goldBright : Theme.gold

                Rectangle {
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 2 }
                    height: 2; color: Theme.bevelLight
                }
                PixelIcon {
                    anchors.centerIn: parent
                    name: root.boss.head
                    size: 22
                }
            }

            // Segmented Crimson Boss HP Bar
            Rectangle {
                id: barFrame
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                radius: 0
                color: "#150a12"
                border.width: 2
                border.color: ma.containsMouse ? Theme.goldBright : Theme.gold

                // Dark inner track
                Rectangle {
                    id: track
                    anchors { fill: parent; margins: 2 }
                    color: "#29101a"

                    // Delayed gold/white damage trail
                    Rectangle {
                        height: parent.height
                        width: Math.max(0, Math.round(parent.width * root.hp))
                        color: "#ffca28"
                        Behavior on width { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
                    }

                    // Main crimson Terraria Boss HP fill
                    Rectangle {
                        id: fill
                        height: parent.height
                        width: Math.max(0, Math.round(parent.width * root.hp))
                        color: Terraria.hitFlash ? "#ff8a80" : "#e53935"
                        Behavior on width { NumberAnimation { duration: 140 } }
                        Behavior on color { ColorAnimation { duration: 90 } }

                        // Top pixel gloss highlight stripe (classic 16-bit bar look)
                        Rectangle {
                            anchors { top: parent.top; left: parent.left; right: parent.right }
                            height: 4
                            color: "#ff7961"
                        }
                        // Bottom deep crimson shadow stripe
                        Rectangle {
                            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                            height: 4
                            color: "#8e0000"
                        }
                    }

                    // Pixel segment dividers (every 10%)
                    Repeater {
                        model: 9
                        Rectangle {
                            required property int index
                            x: Math.round(track.width * (index + 1) / 10)
                            width: 2
                            height: track.height
                            color: Theme.alpha("#0b0f1e", 0.42)
                        }
                    }
                }

                // Centered HP percentage
                Text {
                    anchors.centerIn: parent
                    text: Math.round(root.hp * 100) + "%"
                    color: "#ffffff"
                    font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
                    style: Text.Outline
                    styleColor: "#1a0408"
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: Terraria.nextBoss()
        onWheel: e => {
            if (e.angleDelta.y > 0) Terraria.prevBoss()
            else Terraria.nextBoss()
        }
    }
}
