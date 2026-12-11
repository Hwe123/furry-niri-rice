import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// 🐾 the session lock (ext-session-lock): one lock screen on every monitor.
// Start: qs -c furry ipc call furry lock. Unlock only with the password.
// If the shell ever crashes while locked, niri stays locked (that is the protocol's safety):
// go to a TTY (Ctrl+Alt+F3), log in, run  noctalia msg session lock , come back and unlock there.
Scope {
    WlSessionLock {
        id: lock
        locked: LockState.locked

        WlSessionLockSurface {
            color: "#0b0710"
            LockScreen {
                anchors.fill: parent
            }
        }
    }
}
