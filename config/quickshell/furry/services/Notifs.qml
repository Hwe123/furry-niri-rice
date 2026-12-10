pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// 🐾 notification server of the shell (instead of Noctalia's). Pop-ups + history + do-not-disturb.
Singleton {
    id: root
    property bool dnd: false
    property var popups: []          // notifications shown as pop-ups right now
    property var history: []         // newest first, up to 60
    readonly property var server: srv

    NotificationServer {
        id: srv
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            root.history = [n].concat(root.history).slice(0, 60)
            const critical = n.urgency === NotificationUrgency.Critical
            if (!root.dnd || critical) root.popups = [n].concat(root.popups).slice(0, 5)
            n.closed.connect(() => root._forget(n))
        }
    }

    function _forget(n) {
        popups = popups.filter(x => x !== n)
        history = history.filter(x => x !== n)
    }
    function hidePopup(n) { popups = popups.filter(x => x !== n) }
    function dismiss(n) { n.dismiss() }
    function clearAll() {
        for (const n of history.slice()) n.dismiss()
        history = []; popups = []
    }
    function setDnd(on) { dnd = on; if (on) popups = popups.filter(n => n.urgency === NotificationUrgency.Critical) }
}
