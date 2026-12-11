import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// ⚔ Terraria Inventory Popup Frame: crisp pixel corners, beveled royal-indigo panel, golden corner rivets.
PanelWindow {
    id: popup
    required property string name
    property alias card: card
    property int cardWidth: 720
    property int cardHeight: 520
    property bool side: false
    property real cardX: -1
    default property alias content: inner.data
    signal opened()
    property Item focusItem: null

    readonly property bool shown: Ui.open === name
    property bool handingOver: false
    visible: shown || handingOver
    Timer { id: handOver; interval: 160; onTriggered: popup.handingOver = false }
    screen: Ui.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "furry-popup-" + name
    BackgroundEffect.blurRegion: Region { item: card; radius: 0 }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onShownChanged: if (!shown && Ui.open !== "") { card.opacity = 0; handingOver = true; handOver.restart() }
    else if (shown) { fade.restart(); opened(); grabFocus.n = 0; grabFocus.restart() }

    Timer {
        id: grabFocus
        property int n: 0
        interval: 30; repeat: true
        onTriggered: {
            if (popup.shown && popup.focusItem && !popup.focusItem.activeFocus) popup.focusItem.forceActiveFocus()
            if (++n >= 10 || !popup.shown) stop()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha("#050814", popup.side ? 0.18 : 0.46)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(popup.cardWidth, popup.width - 40)
        height: Math.min(popup.cardHeight, popup.height - 80)
        x: popup.cardX >= 0 ? Math.max(Theme.barMargin * 2, Math.min(parent.width - width - Theme.barMargin * 2, popup.cardX))
           : popup.side ? parent.width - width - Theme.barMargin * 2 : (parent.width - width) / 2
        y: popup.side ? Theme.barHeight + Theme.barMargin * 3 : (parent.height - height) / 2
        radius: 0
        color: Theme.alpha(Theme.panelBlue, 0.94)
        border.width: 2
        border.color: Theme.gold
        focus: popup.shown
        Keys.onEscapePressed: Ui.close()

        // Inner dark pixel line + top/left highlight bevel + corner gold rivets
        Rectangle {
            anchors { fill: parent; margins: 2 }
            color: "transparent"
            border.width: 2
            border.color: Theme.pixelDark
        }
        Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right; margins: 4 } height: 2; color: Theme.bevelLight }
        Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 4 } height: 2; color: Theme.bevelShadow }
        Rectangle { width: 6; height: 6; x: 2; y: 2; color: Theme.goldBright }
        Rectangle { width: 6; height: 6; x: parent.width - 8; y: 2; color: Theme.goldBright }
        Rectangle { width: 6; height: 6; x: 2; y: parent.height - 8; color: Theme.goldDark }
        Rectangle { width: 6; height: 6; x: parent.width - 8; y: parent.height - 8; color: Theme.goldDark }

        MouseArea { anchors.fill: parent }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: 20
        }

        scale: 0.97
        opacity: 0
        transform: Translate { id: slide }
        ParallelAnimation {
            id: fade
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 130 }
            NumberAnimation { target: card; property: "scale"; from: 0.97; to: 1; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: slide; property: "y"; from: popup.side ? -10 : 8; to: 0; duration: 180; easing.type: Easing.OutCubic }
        }
    }
}
