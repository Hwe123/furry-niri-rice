//@ pragma UseQApplication
// 🐾 Furry Rice — own shell on Quickshell (QML).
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
    // services that must run from the start: game auto-detection, wallpaper of the day, mode, live wallpaper, colour, night light
    Component.onCompleted: { Game.ready; Daily.on; Modes.mode; Live.ready; Colors.style; NightLight.active }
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
    // 🖱 right click on the empty desktop or a widget → add / remove widgets
    Variants {
        model: Quickshell.screens
        delegate: DeskClicks {}
    }
    DeskMenu {}

    Lock {}
    Hub {}
    Launcher {}
    Power {}
    Control {}
    SysmonPanel {}
    DefaultAppsPanel {}
    KeybindsPanel {}
    WallFxPanel {}
    DownloaderPanel {}
    SysCheckPanel {}
    CalendarPanel {}
    Walls {}
    WifiPanel {}
    WeatherPanel {}
    MinMenu {}
    Intro { id: introPaw }
    VoiceBubble { id: voiceBubble }
    ColorPicker {}
    LangPanel {}
    WidgetPicker {}
    LivePicker {}
    UpdateCenter { id: updates }
    TrayMenu {}
    Clipboard {}
    Osd {}
    Toasts {}

    IpcHandler {
        target: "furry"
        // hub | launcher | power | control | sysmon | defaults | keybinds | wallfx | downloader | syscheck | walls | wifi | weather | clip | min | color | update | lang | widgets | live | calendar
        function toggle(name: string): void { Ui.toggle(name) }
        function close(): void { Ui.close() }
        // ✨ wallfx studio: open (optionally with an image path)
        function wallfx(path: string): void { WallFx.openWith(path) }
        // 🎞 batch live wallpaper animator
        function animate(how: string): void { WallFx.animateAll(how === "force") }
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
        // 🎞 live wallpapers: menu | toggle | off | shuffle | reload | add | "add <file>" | "follow <wallpaper>" | <video or picture path>
        function live(how: string): void {
            const sp = how.indexOf(" "), cmd = sp < 0 ? how : how.slice(0, sp), arg = sp < 0 ? "" : how.slice(sp + 1)
            if (cmd === "menu" || cmd === "") Ui.toggle("live")
            else if (cmd === "toggle") Live.toggle()
            else if (cmd === "off") Live.off(false)
            else if (cmd === "shuffle") Live.shuffle(false)
            else if (cmd === "reload") Live.reload()
            else if (cmd === "add") Live.add(arg)
            else if (cmd === "follow") Live.follow(arg)
            else if (how.startsWith("/")) Live.open(how)   // a video plays, a picture becomes the wallpaper
        }
        // 🎙 the dictation bubble (called by furry-rice-voice)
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
        // 🌙 night light: toggle | on | off | status | <kelvin>
        function nightlight(how: string): string {
            if (how === "toggle") NightLight.toggle()
            else if (how === "on") NightLight.set(true)
            else if (how === "off") NightLight.set(false)
            else if (/^\d+$/.test(how)) NightLight.setTemp(parseInt(how, 10))
            return NightLight.active ? ("on " + NightLight.temp + "K") : "off"
        }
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
        // ⚔ Terraria v4.0 Boss control: next | prev | hit | eoc | slime | skeletron | moonlord | queenbee | empress | wof
        function boss(how: string): string {
            if (how === "next" || how === "") Terraria.nextBoss()
            else if (how === "prev") Terraria.prevBoss()
            else if (how === "hit") Terraria.hitBoss()
            else if (how !== "status") Terraria.setBoss(how)
            return Terraria.boss.id + " (" + Terraria.boss.name + ")"
        }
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
