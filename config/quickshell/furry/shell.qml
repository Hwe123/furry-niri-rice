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
    // services that must run from the start: game auto-detection, wallpaper of the day, mode
    Component.onCompleted: { Game.ready; Daily.on; Modes.mode }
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
    MinMenu {}
    Intro { id: introPaw }
    VoiceBubble { id: voiceBubble }
    ColorPicker {}
    LangPanel {}
    WidgetPicker {}
    UpdateCenter { id: updates }
    TrayMenu {}
    Clipboard {}
    Osd {}
    Toasts {}

    IpcHandler {
        target: "furry"
        // hub | launcher | power | control | walls | wifi | weather | clip | min | color | update | lang | widgets
        function toggle(name: string): void { Ui.toggle(name) }
        function close(): void { Ui.close() }
        // 🎨 system colour: menu | "#rrggbb" | pick | wallpaper | apply | "follow <wallpaper path>"
        function color(how: string): void { Colors.command(how) }
        // 🌐 languages: menu | next | "add de" | "remove de" | "key alt-shift|ctrl-shift|caps" | "repeat fast|normal|slow"
        function lang(how: string): void {
            const [cmd, arg] = how.split(" ")
            if (cmd === "next") Keyboard.next()
            else if (cmd === "add" && arg) Keyboard.add(arg)
            else if (cmd === "remove" && arg) Keyboard.remove(arg)
            else if (cmd === "key" && arg) Keyboard.setSwitchKey(arg)
            else if (cmd === "repeat" && arg) Keyboard.setRepeat(arg)
            else Ui.toggle("lang")
        }
        // 🎙 the dictation bubble (called by furry-niri-voice)
        function voice(wav: string, state: string): void { voiceBubble.start(wav, state) }
        // 🐾 the paw intro: play | on | off   (on/off = at login)
        function intro(how: string): void {
            if (how === "on" || how === "off") introPaw.setOn(how === "on")
            else introPaw.play()
        }
        // ⬆ Update Center: on | news | log | check | apply | all | rollback
        function update(how: string): void {
            if (how === "news" || how === "log") { updates.open(how); return }
            updates.open("main")
            if (how === "check") Updates.check()
            else if (how === "apply") Updates.applyRice()
            else if (how === "all") Updates.all()
        }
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
        // 🎮 game mode: toggle | on | off | status | auto | auto-on | auto-off   (status prints on / off)
        function game(how: string): string {
            if (how === "on") Game.enable("manual", false)
            else if (how === "off") Game.disable(false)
            else if (how === "toggle") Game.toggle()
            else if (how === "auto") Game.setAuto(!Game.auto)
            else if (how === "auto-on" || how === "auto-off") Game.setAuto(how === "auto-on")
            return Game.active ? "on" : "off"
        }
        // 🎭 modes: next | normal | film | night | focus | status   (prints the current one)
        function mode(how: string): string {
            if (how === "next") Modes.next()
            else if (how !== "status") Modes.set(how)
            return Modes.mode
        }
        // 📅 wallpaper of the day: on | off | now | status
        function daily(how: string): string {
            if (how === "on" || how === "off") Daily.setOn(how === "on")
            else if (how === "now") Daily.pick()
            return Daily.on ? "on" : "off"
        }
        // 🗕 windows: min | menu | last | all ; desktop = Mod+D
        function win(how: string): void {
            if (how === "min") Wins.minimize()
            else if (how === "menu") Wins.menu()
            else if (how === "last") Wins.restoreLast()
            else if (how === "all") Wins.restoreAll()
            else if (how === "desktop") Wins.showDesktop()
        }
        // lock screen (unlocks only with the password)
        function lock(): void { LockState.lock() }
        // desktop widgets: on | off | toggle | edit | done
        // ▦ desktop widgets: pick | swap (all away / back) | "layout 0|2|4|5|6|8|10|11" | "one <id>"
        //   | edit | done | on | off | toggle (hide for now)
        function widgets(how: string): void {
            const [cmd, arg] = how.split(" ")
            if (cmd === "pick") Ui.toggle("widgets")
            else if (cmd === "swap") DeskLayouts.toggleAll()
            else if (cmd === "layout" && arg) DeskLayouts.applyPreset(arg, false)
            else if (cmd === "one" && arg) DeskLayouts.toggleOne(arg)
            else if (how === "edit") Desk.setEditing(!Desk.editing)
            else if (how === "done") Desk.finishEdit(true)
            else Desk.setHidden(how)
        }
    }
}
