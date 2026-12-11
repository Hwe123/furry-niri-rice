pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 🎮 game mode: every FPS goes to the game (Mod+G, 🐾 Hub, right click on 🐾 in the bar).
// On = niri animations, blur and shadows off (cfg/gamemode.kdl), desktop widgets hidden,
// live video wallpaper stopped (the still picture stays), the wallpaper encoder paused.
// Auto: switches on by itself when a game window opens and off 3 s after the last one closes.
// The flag file $XDG_RUNTIME_DIR/furry-niri-gamemode ("auto" / "manual") is read by the live wallpaper and the updater.
Singleton {
    id: root

    readonly property string rt: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string flag: rt + "/furry-niri-gamemode"
    readonly property string autoOffFile: cfg + "/furry-niri/game-auto-off"

    property bool active: false
    property string how: ""          // "auto" | "manual"
    property bool auto: true
    property bool ready: false

    // what counts as a game: app id or window title
    readonly property var appRe: /^(steam_app_\d+|gamescope|.*\.exe|minecraft.*|com\.mojang\..*|cs2|dota2|factorio|osu!?|hl2_linux|.*\.x86_64|Roblox.*|org\.vinegarhq\.(Sober|Vinegar)|io\.github\.catpieleaf\.stud\..+|retroarch|steam_proton|lutris|heroic)$/i
    readonly property var titleRe: /(roblox|studstrap|\bsober\b|counter-strike|dota 2|minecraft|valorant|genshin)/i
    function isGame(w) { return appRe.test(w.app_id || "") || titleRe.test(w.title || "") }
    readonly property bool gameOpen: Object.values(Niri.windows).some(w => isGame(w))

    readonly property string idleRules: "// 🎮 Furry Niri game mode is off (Mod+G writes its rules here)\n"
    readonly property string gameRules: `// 🎮 Furry Niri game mode — removed again when game mode is turned off.
animations {
    off
}
blur {
    off
}
window-rule {
    opacity 1.0
    geometry-corner-radius 0
    clip-to-geometry false
    background-effect {
        blur false
        xray false
    }
    shadow {
        off
    }
}
layer-rule {
    background-effect {
        blur false
    }
}
`

    FileView { id: rules; path: root.cfg + "/niri/cfg/gamemode.kdl"; printErrors: false; blockLoading: true }

    // at start: is it on (and really applied)? is auto off? a flag without the niri rules is left from a crash
    Process {
        running: true
        command: ["sh", "-c", `cat "${root.flag}" 2>/dev/null; echo; [ -e "${root.autoOffFile}" ] && echo AUTOOFF; grep -q animations "${root.cfg}/niri/cfg/gamemode.kdl" 2>/dev/null && echo APPLIED; true`]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text
                const h = t.split("\n")[0].trim()
                root.auto = !t.includes("AUTOOFF")
                if (h && t.includes("APPLIED")) { root.active = true; root.how = h }
                else {
                    Quickshell.execDetached(["rm", "-f", root.flag])
                    if (!t.includes("APPLIED")) rules.setText(root.idleRules)
                }
                root.ready = true
                root.react()
            }
        }
    }

    function notify(title, body) { Quickshell.execDetached(["notify-send", "-a", "Furry Niri", "-i", Ui.icon, title, body]) }

    function enable(mode, quiet) {
        if (active) return
        active = true; how = mode
        Quickshell.execDetached(["sh", "-c", `printf '%s\\n' "$1" > "${root.flag}"; echo 1 > "${root.rt}/furry-niri-live.game"
            pkill -x mpvpaper; for i in 1 2 3 4 5 6 7 8; do pgrep -x mpvpaper >/dev/null || break; sleep 0.05; done; pkill -9 -x mpvpaper
            for p in $(pgrep -f furry-niri-animate); do pkill -STOP -P "$p"; kill -STOP "$p"; done; true`, "sh", mode])
        rules.setText(gameRules)          // niri reloads its config by itself
        Desk.setHidden("hide")
        if (!quiet) notify("🎮 Игровой режим включён", "Анимации, размытие, виджеты, видео-обои и фоновый рендер выключены. Выключить: Mod+G")
    }

    function disable(quiet) {
        if (!active) return
        active = false; how = ""
        rules.setText(idleRules)          // kept (empty), so niri never warns about a missing include
        Quickshell.execDetached(["sh", "-c", `rm -f "${root.flag}" "${root.rt}/furry-niri-live.game"
            for p in $(pgrep -f furry-niri-animate); do pkill -CONT -P "$p"; kill -CONT "$p"; done
            [ -e "${root.cfg}/furry-niri/live" ] && setsid -f "$HOME/.local/bin/furry-niri-live" reload >/dev/null 2>&1; true`])
        if (Modes.mode !== "film" && Modes.mode !== "focus") Desk.setHidden("on")   // those modes keep widgets hidden
        if (!quiet) notify("🐾 Игровой режим выключен", "Всё вернулось как было")
    }

    function toggle() { active ? disable(false) : enable("manual", false) }

    function setAuto(want) {
        auto = want
        Quickshell.execDetached(["sh", "-c", want ? `rm -f "${root.autoOffFile}"` : `mkdir -p "$(dirname "${root.autoOffFile}")"; : > "${root.autoOffFile}"`])
        notify("🎮 Авто-игровой режим: " + (want ? "вкл" : "выкл"), want ? "Сам включается при запуске игры" : "Только вручную: Mod+G")
    }

    // ── auto mode ──
    onGameOpenChanged: react()
    function react() {
        if (!ready || !auto) return
        if (gameOpen) {
            offLater.stop()
            if (!active) { enable("auto", true); notify("🎮 Игра запущена — игровой режим", "Всё лишнее выключено, вернётся после игры") }
        } else if (active && how === "auto") offLater.restart()
    }
    // a launcher often closes right before the game opens: wait 3 s before switching off
    Timer { id: offLater; interval: 3000; onTriggered: if (!root.gameOpen && root.how === "auto") root.disable(true) }
}
