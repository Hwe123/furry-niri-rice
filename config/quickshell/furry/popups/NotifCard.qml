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
    color: Theme.alpha(Theme.surface, popup ? 0.9 : 0.6)
    border.width: 1
    border.color: critical ? Theme.danger : (hover.hovered ? Theme.primary : Theme.alpha(Theme.outline, 0.9))
    HoverHandler { id: hover }

    Timer {
        running: nc.popup && !nc.critical && !hover.hovered
        interval: nc.notif && nc.notif.expireTimeout > 0 ? Math.max(3000, nc.notif.expireTimeout) : 6000
        onTriggered: nc.done()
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
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Item {
                Layout.preferredWidth: 44; Layout.preferredHeight: 44
                Layout.alignment: Qt.AlignTop
                ClippingRectangle {
                    anchors.fill: parent; radius: 12; color: Theme.alpha(Theme.surfaceHigh, 0.8)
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
                        text: nc.notif ? (nc.notif.appName || "Уведомление") : ""
                        color: nc.critical ? Theme.danger : Theme.primary
                        elide: Text.ElideRight
                        font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
                    }
                    Text {
                        text: "✕"
                        color: Theme.onSurfaceVariant
                        font { family: Theme.font; pixelSize: 13 }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: nc.notif.dismiss() }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: nc.notif ? nc.notif.summary : ""
                    color: Theme.onSurface
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: nc.notif ? nc.notif.body : ""
                    textFormat: Text.StyledText
                    color: Theme.onSurfaceVariant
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
                    color: am.containsMouse ? Theme.primary : Theme.alpha(Theme.surfaceHigh, 0.9)
                    Text {
                        id: at
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        color: am.containsMouse ? Theme.onPrimary : Theme.onSurface
                        font { family: Theme.font; pixelSize: 12 }
                    }
                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { parent.modelData.invoke(); nc.done() } }
                }
            }
        }
    }
}
