import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// 🐾 a full-screen dimmed layer with a glass card in the middle.
// Esc or a click outside the card closes it. Keyboard goes to the card while it is open.
PanelWindow {
    id: popup
    required property string name
    property alias card: card
    property int cardWidth: 720
    property int cardHeight: 520
    property bool side: false       // true: card under the bar on the right (control center)
    default property alias content: inner.data
    signal opened()
    // what gets the keyboard right after opening (the search field): set by the popup
    property Item focusItem: null

    readonly property bool shown: Ui.open === name
    visible: shown
    screen: Ui.focusedScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "furry-popup-" + name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onShownChanged: if (shown) { fade.restart(); opened(); grabFocus.n = 0; grabFocus.restart() }

    // the keyboard reaches a layer window a moment after it is mapped, and the card takes focus on show:
    // keep putting the cursor into focusItem for a short while, so typing works at once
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
        color: Theme.alpha("#000000", popup.side ? 0.12 : 0.38)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(popup.cardWidth, popup.width - 40)
        height: Math.min(popup.cardHeight, popup.height - 80)
        x: popup.side ? parent.width - width - Theme.barMargin * 2 : (parent.width - width) / 2
        y: popup.side ? Theme.barHeight + Theme.barMargin * 3 : (parent.height - height) / 2
        radius: 24
        color: Theme.alpha(Theme.surface, 0.9)
        border.width: 1
        border.color: Theme.primary
        focus: popup.shown
        Keys.onEscapePressed: Ui.close()

        // swallow clicks on the card itself
        MouseArea { anchors.fill: parent }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: 20
        }

        scale: 0.96
        opacity: 0
        ParallelAnimation {
            id: fade
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 150 }
            NumberAnimation { target: card; property: "scale"; from: 0.96; to: 1; duration: 180; easing.type: Easing.OutCubic }
        }
    }
}
