pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pam

// 🐾 lock screen state: locked or not, and the password check through PAM.
// PAM config: pam/furry-lock next to shell.qml (pam_unix only: no faillock, wrong tries never lock the account).
Singleton {
    id: root

    property bool locked: false
    property bool busy: false
    property string error: ""
    property int fails: 0
    property string _pending: ""
    signal failed()

    function lock() {
        if (locked) return
        Ui.close()
        error = ""; fails = 0
        RiceState.refresh()     // wallpaper path for the background
        locked = true
    }

    function submit(password) {
        if (busy || !locked) return
        if (password === "") { error = "Введи пароль"; failed(); return }
        _pending = password
        error = ""
        busy = true
        if (!pam.start()) { busy = false; _pending = ""; error = "PAM не запустился"; failed() }
    }

    PamContext {
        id: pam
        configDirectory: Quickshell.shellDir + "/pam"
        config: "furry-lock"
        user: Quickshell.env("USER")

        onPamMessage: {
            if (responseRequired) { respond(root._pending); root._pending = "" }
            else if (messageIsError) root.error = message
        }
        onCompleted: result => {
            root.busy = false
            root._pending = ""
            if (result === PamResult.Success) {
                root.locked = false
                root.error = ""
                root.fails = 0
            } else {
                root.fails++
                root.error = result === PamResult.MaxTries ? "Слишком много попыток, подожди" : "Неверный пароль"
                root.failed()
            }
        }
        onError: err => {
            root.busy = false
            root._pending = ""
            root.error = "Ошибка PAM: " + PamError.toString(err)
            root.failed()
        }
    }
}
