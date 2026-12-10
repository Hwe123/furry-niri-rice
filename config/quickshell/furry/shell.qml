//@ pragma UseQApplication
// 🐾 Furry Niri Rice — own shell on Quickshell (QML).
// Bar, Hub, launcher, power menu, control center, Wi-Fi, clipboard, wallpaper picker, notifications, OSD.
// Noctalia still draws the wallpaper, makes the colors, the lock screen and desktop widgets.
// Keys and scripts talk to it with:  qs -c furry ipc call furry <function> [arg]
import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.popups
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Bar {}
    }

    Hub {}
    Launcher {}
    Power {}
    Control {}
    Walls {}
    WifiPanel {}
    Clipboard {}
    Osd {}
    Toasts {}

    IpcHandler {
        target: "furry"
        // hub | launcher | power | control | walls | wifi | clip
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
    }
}
