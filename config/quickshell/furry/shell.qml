//@ pragma UseQApplication
// 🐾 Furry Niri Rice — own shell on Quickshell (QML). Stage 1: the bar.
// Start: qs -c furry   ·   Noctalia still draws menus, notifications, lock screen and desktop widgets
// until the next stages move them here. Noctalia's own bar is off by ~/.config/noctalia/zz-qml-shell.toml (install.sh).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Bar {}
    }

    // `qs -c furry ipc call bar reload` etc. later stages hook in here
    IpcHandler {
        target: "furry"
        function noctaliaBar(show: bool): void {
            Quickshell.execDetached(["noctalia", "msg", show ? "bar-show" : "bar-hide"])
        }
    }
}
