//@ pragma UseQApplication
// 🐾 Furry Niri Rice — own shell on Quickshell (QML).
// Bar, Hub, launcher, power menu, control center, Wi-Fi, clipboard, wallpaper picker, notifications, OSD.
// Desktop widgets and the lock screen too. Noctalia still draws the wallpaper and makes the colors.
// Keys and scripts talk to it with:  qs -c furry ipc call furry <function> [arg]
import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.desk
import qs.lock
import qs.popups
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Bar {}
    }

    // desktop widgets under the windows, and their edit mode
    Variants {
        model: Desk.widgets
        delegate: DeskWindow {}
    }
    Variants {
        model: Quickshell.screens
        delegate: EditOverlay {}
    }

    Lock {}
    Hub {}
    Launcher {}
    Power {}
    Control {}
    Walls {}
    WifiPanel {}
    WeatherPanel {}
    TrayMenu {}
    Clipboard {}
    Osd {}
    Toasts {}

    IpcHandler {
        target: "furry"
        // hub | launcher | power | control | walls | wifi | weather | clip
        function toggle(name: string): void { Ui.toggle(name) }
        function close(): void { Ui.close() }
        function volume(how: string): void {
            if (how === "up") Audio.step(0.05)
            else if (how === "down") Audio.step(-0.05)
            else if (how === "mute") Audio.toggleMute()
            else if (how === "mic") Audio.toggleMic()
        }
        function brightness(how: string): void { Brightness.step(how === "down" ? -0.05 : 0.05) }
        // on | off | toggle
        function dnd(how: string): void { Notifs.setDnd(how === "toggle" ? !Notifs.dnd : how === "on") }
        function clearNotifications(): void { Notifs.clearAll() }
        // lock screen (unlocks only with the password)
        function lock(): void { LockState.lock() }
        // desktop widgets: on | off | toggle | edit | done
        function widgets(how: string): void {
            if (how === "edit") Desk.setEditing(!Desk.editing)
            else if (how === "done") Desk.finishEdit(true)
            else Desk.setHidden(how)
        }
    }
}
