import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.services
import qs.ui

// 🐾 one notification: icon / picture, app, title, text, buttons. Click = main action, ✕ = close.
Rectangle {
    id: nc
    required property var notif
    property bool popup: false
    signal done()
    implicitHeight: col.implicitHeight + 24
    radius: 0
    readonly property bool critical: notif && notif.urgency === NotificationUrgency.Critical
    readonly property color accent: critical ? Theme.hpRed : Theme.gold
    clip: true
    color: Theme.alpha(Theme.panelBlue, nc.popup ? 0.96 : 0.86)
    border.width: 2
    border.color: hover.hovered || critical ? nc.accent : Theme.pixelDark
    HoverHandler { id: hover }

    // colored pixel stripe on the left
    Rectangle {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 2 }
        width: 4
        radius: 0
        color: nc.accent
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
                    anchors.fill: parent; radius: 0
                    color: Theme.alpha(Theme.slotBlue, 0.9)
                    border.width: 2; border.color: Theme.pixelDark
                    Image {
                        id: pic
                        anchors.fill: parent
                        visible: status === Image.Ready
                        source: nc.notif && nc.notif.image ? nc.notif.image : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    PixelIcon {
                        id: appPix
                        visible: !pic.visible && name !== ""
                        anchors.centerIn: parent
                        size: 32
                        name: nc.notif ? Theme.appSprite([nc.notif.appName, nc.notif.desktopEntry, nc.notif.appIcon].join(" "))
                                         || (/furry|terraria/i.test(nc.notif.appName) ? "paw" : "") : ""
                    }
                    IconImage {
                        visible: !pic.visible && !appPix.visible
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
                        font { family: Theme.font; pixelSize: Theme.px(11); weight: Font.Bold }
                    }
                    PixelIcon {
                        size: 16
                        name: "cross"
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
                    font { family: Theme.font; pixelSize: Theme.px(14); weight: Font.DemiBold }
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
                    font { family: Theme.font; pixelSize: Theme.px(12) }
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
                        font { family: Theme.font; pixelSize: Theme.px(12) }
                    }
                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { parent.modelData.invoke(); nc.done() } }
                }
            }
        }
    }
}
