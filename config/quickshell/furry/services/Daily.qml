pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 📅 wallpaper of the day: every new day you log in to a different wallpaper (🐾 Hub → 📅).
// The pick is the same all day and new tomorrow. With live wallpapers on, it comes with its own animation.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string st: (Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/furry-rice"
    property bool on: false

    function today() {
        const d = new Date()
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0")
    }

    // at start of the shell (= at login): a new day -> a new wallpaper, once Noctalia is up
    Process {
        running: true
        command: ["sh", "-c", `[ -e "${root.st}/daily-on" ] && echo ON; cat "${root.st}/daily-day" 2>/dev/null; true`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.on = text.startsWith("ON")
                if (root.on && !text.includes(root.today())) atLogin.start()
            }
        }
    }
    Timer { id: atLogin; interval: 8000; onTriggered: root.pick() }

    function setOn(want) {
        on = want
        Quickshell.execDetached(["sh", "-c", want ? `mkdir -p "${root.st}"; : > "${root.st}/daily-on"` : `rm -f "${root.st}/daily-on"`])
        Quickshell.execDetached(["notify-send", "-a", "Furry Rice", "-i", Ui.icon, "📅 Обои дня: " + (want ? "вкл" : "выкл"),
                                 want ? "Каждый новый день — новые обои при входе" : "Обои меняешь только ты"])
    }

    function pick() { picker.running = true }
    Process {
        id: picker
        environment: ({ TODAY: root.today(), ST: root.st })
        command: ["sh", "-c", `
            W="$HOME/Pictures/Wallpapers/Furry"; A="$HOME/Pictures/Wallpapers/Live/anim"
            cur=$(basename "$(cat "$ST/last-wallpaper" 2>/dev/null)")
            set -- $(ls "$W" 2>/dev/null | grep -iE '\\.(png|jpe?g|webp)$' | grep -vxF "$cur" | sort)
            [ $# -gt 0 ] || exit 0
            n=$(( $(printf %s "$TODAY" | cksum | cut -d' ' -f1) % $# + 1 ))
            eval f=\\\${$n}
            stem=\${f%.*}; live=$(cat "$ST/live" 2>/dev/null)
            if [ -n "$live" ] && [ "$live" != shuffle ] && [ -e "$A/$stem.mp4" ]; then "$HOME/.local/bin/furry-rice-live" "$A/$stem.mp4"
            else noctalia msg wallpaper-set "$W/$f"; fi
            echo "$TODAY" > "$ST/daily-day"
            name=$(printf %s "$stem" | sed 's/^[0-9-]*//; s/-/ /g')
            notify-send -a "Furry Rice" -i "$HOME/.local/share/icons/hicolor/256x256/apps/furry-rice.png" "📅 Обои дня" "$name"
        `]
    }
}
