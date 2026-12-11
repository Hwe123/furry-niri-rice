import QtQuick
import qs.services

// ⚔ Animated floating Terraria Boss Guardian desktop widget!
// - Smooth floating idle bob + 2-frame animation (auto-enrages when CPU >= 62% or GPU >= 75%)
// - Left click = Terraria critical strike (-DMG! floating pixel number + shake + Boss Bar HP drop!)
// - Scroll wheel = switch boss (Eye of Cthulhu, King Slime, Skeletron, Moon Lord, Queen Bee, Empress of Light, Wall of Flesh)
// - Optional s.boss_id overrides the shared Terraria.boss so you can place two different bosses at once.
Item {
    id: root
    property var s: ({})

    readonly property bool fixedBoss: !!(s && s.boss_id && String(s.boss_id).length > 0)
    readonly property var bossObj: {
        if (fixedBoss) {
            const found = Terraria.bosses.find(b => b.id === s.boss_id)
            if (found) return found
        }
        return Terraria.boss
    }

    property bool animFrame: false
    property real bobPhase: 0
    property real shakeX: 0
    property bool localHit: false
    property int localDmg: 0
    property real dmgY: 0
    property real dmgOpacity: 0

    readonly property bool enragedNow: localHit || (!fixedBoss && Terraria.enraged) || ((Sysmon.now.cpu_usage || 0) >= 62)
    readonly property string spriteName: (enragedNow || animFrame) ? bossObj.s2 : bossObj.s1

    // Smooth idle hover & 2-frame pixel animation timer
    Timer {
        interval: 60
        running: root.visible
        repeat: true
        onTriggered: {
            root.bobPhase += 0.14
            if (root.shakeX !== 0) root.shakeX = Math.abs(root.shakeX) < 1 ? 0 : -root.shakeX * 0.65
        }
    }
    Timer {
        interval: root.enragedNow ? 260 : 750
        running: root.visible
        repeat: true
        onTriggered: root.animFrame = !root.animFrame
    }
    Timer {
        id: hitClear
        interval: 380
        onTriggered: root.localHit = false
    }

    // Subtle glowing aura pixel shadow under the boss
    Rectangle {
        anchors.centerIn: spriteWrap
        width: spriteWrap.width * 0.72
        height: spriteWrap.height * 0.72
        radius: width / 2
        color: Theme.alpha(root.bossObj.accent, root.enragedNow ? 0.24 : 0.12)
        Behavior on color { ColorAnimation { duration: 180 } }
    }

    Item {
        id: spriteWrap
        width: Math.min(root.width, root.height - 26)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Math.round(Math.sin(root.bobPhase) * 7) - 6
        x: (root.width - width) / 2 + Math.round(root.shakeX)

        Image {
            id: img
            anchors.fill: parent
            source: Theme.sprite(root.spriteName)
            fillMode: Image.PreserveAspectFit
            smooth: false
            mipmap: false
            scale: ma.containsMouse ? 1.07 : 1.0
            Behavior on scale { NumberAnimation { duration: 120 } }
        }

        // Brief crimson/white pixel damage flash on hit
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.6
            height: parent.height * 0.6
            visible: root.localHit
            color: Theme.alpha("#ffca28", 0.22)
        }
    }

    // Floating Terraria damage number ("-420!")
    Text {
        id: dmgLabel
        visible: root.dmgOpacity > 0.02
        opacity: root.dmgOpacity
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(root.height * 0.18 + root.dmgY)
        text: "-" + root.localDmg + "!"
        color: "#ffca28"
        font { family: Theme.fontPixel; pixelSize: Theme.px(16); weight: Font.Bold }
        style: Text.Outline
        styleColor: "#3a0707"
        renderType: Text.NativeRendering
    }
    ParallelAnimation {
        id: dmgAnim
        NumberAnimation { target: root; property: "dmgY"; from: 0; to: -34; duration: 680; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "dmgOpacity"; from: 1.0; to: 0.0; duration: 680 }
    }

    // Pixel nameplate underneath on hover (or always when s.show_name is true)
    Rectangle {
        visible: ma.containsMouse || (root.s && root.s.show_name === true)
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        width: Math.min(parent.width, nameRow.implicitWidth + 16)
        height: 24
        radius: 0
        color: Theme.alpha(Theme.panelBlue, 0.92)
        border.width: 2
        border.color: ma.containsMouse ? Theme.gold : Theme.pixelDark

        Text {
            id: nameRow
            anchors.centerIn: parent
            text: root.bossObj.name + (ma.containsMouse ? " · ⚔" : "")
            color: Theme.goldBright
            font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Bold }
            style: Text.Outline
            styleColor: Theme.pixelDark
            renderType: Text.NativeRendering
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Terraria.hitBoss()
            root.localDmg = Terraria.lastHitDmg
            root.localHit = true
            root.shakeX = 12
            hitClear.restart()
            dmgAnim.restart()
        }
        onWheel: e => {
            if (e.angleDelta.y > 0) Terraria.prevBoss()
            else Terraria.nextBoss()
        }
    }
}
