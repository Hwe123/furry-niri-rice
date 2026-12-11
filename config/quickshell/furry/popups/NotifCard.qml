import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.services

// 🐾 one notification: icon / picture, app, title, text, buttons. Click = main action, ✕ = close.
Rectangle {
    id: nc
    required property var notif
    property bool popup: false
    signal done()
    implicitHeight: col.implicitHeight + 24
    radius: 18
    readonly property bool critical: notif && notif.urgency === NotificationUrgency.Critical
    // the accent of the card: wallpaper color, red for critical ones
    readonly property color accent: critical ? Theme.danger : Theme.primary
    clip: true
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Theme.alpha(Qt.tint(Theme.surface, Theme.alpha(nc.accent, 0.4)), nc.popup ? 0.95 : 0.7) }
        GradientStop { position: 1; color: Theme.alpha(Qt.tint(Theme.surface, Theme.alpha(Theme.secondary, 0.22)), nc.popup ? 0.92 : 0.62) }
    }
    border.width: hover.hovered || critical ? 2 : 1
    border.color: Theme.alpha(nc.accent, hover.hovered || critical ? 1 : 0.55)
    HoverHandler { id: hover }

    // colored stripe on the left
    Rectangle {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 1 }
        width: 5
        radius: 2.5
        gradient: Gradient {
            GradientStop { position: 0; color: nc.accent }
            GradientStop { position: 1; color: nc.critical ? nc.accent : Theme.secondary }
        }
    }

    readonly property int timeout: notif && notif.expireTimeout > 0 ? Math.max(3000, notif.expireTimeout) : 6000
    Timer {
        running: nc.popup && !nc.critical && !hover.hovered
        interval: nc.timeout
        onTriggered: nc.done()
        onRunningChanged: if (running) { life.restart() } else life.stop()
    }
    // time left before it closes (pauses under the mouse)
    Rectangle {
        id: lifeBar
        visible: nc.popup && !nc.critical
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 6 }
        height: 2
        width: (parent.width - 12) * fill
        property real fill: 1
        color: Theme.alpha(nc.accent, 0.8)
        NumberAnimation on fill { id: life; from: 1; to: 0; duration: nc.timeout; running: false }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const a = (nc.notif.actions || []).find(x => x.identifier === "default")
            if (a) a.invoke(); else nc.done()
            if (a) nc.done()
        }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 16 }
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Item {
                Layout.preferredWidth: 44; Layout.preferredHeight: 44
                Layout.alignment: Qt.AlignTop
                ClippingRectangle {
                    anchors.fill: parent; radius: 12
                    color: Theme.alpha(nc.accent, 0.22)
                    border.width: 1; border.color: Theme.alpha(nc.accent, 0.45)
                    Image {
                        id: pic
                        anchors.fill: parent
                        visible: status === Image.Ready
                        source: nc.notif && nc.notif.image ? nc.notif.image : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    IconImage {
                        visible: !pic.visible
                        anchors.centerIn: parent
                        implicitSize: 30
                        source: nc.notif && nc.notif.appIcon ? Quickshell.iconPath(nc.notif.appIcon, "dialog-information") : Quickshell.iconPath("dialog-information", true)
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: nc.notif ? Theme.paw(nc.notif.appName || "Уведомление") : ""
                        color: nc.critical ? Theme.danger : Theme.primary
                        elide: Text.ElideRight
                        font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
                    }
                    Text {
                        text: "✕"
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: 13 }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: nc.notif.dismiss() }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: nc.notif ? Theme.paw(nc.notif.summary) : ""
                    color: Theme.text
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: nc.notif ? Theme.paw(nc.notif.body) : ""
                    textFormat: Text.StyledText
                    color: Theme.textDim
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    linkColor: Theme.primary
                    onLinkActivated: l => Qt.openUrlExternally(l)
                    font { family: Theme.font; pixelSize: 12 }
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: actionsRep.count > 0
            Repeater {
                id: actionsRep
                model: nc.notif ? (nc.notif.actions || []).filter(a => a.identifier !== "default" && a.text) : []
                delegate: Rectangle {
                    required property var modelData
                    height: 28; radius: 14
                    width: at.implicitWidth + 22
                    color: am.containsMouse ? nc.accent : Theme.alpha(nc.accent, 0.2)
                    border.width: 1; border.color: Theme.alpha(nc.accent, 0.6)
                    Text {
                        id: at
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        color: am.containsMouse ? Theme.textOnPrimary : Theme.text
                        font { family: Theme.font; pixelSize: 12 }
                    }
                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { parent.modelData.invoke(); nc.done() } }
                }
            }
        }
    }
}
