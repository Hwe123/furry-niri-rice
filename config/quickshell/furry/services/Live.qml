pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 🎞 live (video) wallpapers through mpvpaper: hardware decoding, no sound, 30 fps.
// Every normal wallpaper has a live version too (furry-rice-animate makes them in Live/anim).
// The matching still becomes the "real" wallpaper, so the system colours fit the video.
// While a game, game mode or any fullscreen window is on a visible workspace, the player is stopped
// completely (0 CPU/GPU, VRAM freed) and the still picture stays; it comes back afterwards.
// The choice is kept in ~/.config/furry-rice/live: a video path or "shuffle" (a new one every 10 minutes).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string st: (Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/furry-rice"
    readonly property string rt: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string liveDir: home + "/Pictures/Wallpapers/Live"
    readonly property string walls: home + "/Pictures/Wallpapers/Furry"
    readonly property string animate: home + "/.local/bin/furry-rice-animate"
    readonly property string mpvOpts: "no-audio loop-file=inf hwdec=auto-safe panscan=1.0 vf=fps=30 profile=fast"
    readonly property var videoExt: [".mp4", ".webm", ".mkv", ".mov", ".avi", ".m4v", ".gif"]
    readonly property var imageExt: [".png", ".jpg", ".jpeg", ".webp", ".bmp"]

    property string state: ""        // "" off | video path | "shuffle"
    property string cur: ""          // the video on screen now
    property var videos: []          // [{path, kind: live|custom|anim, name, poster}]
    property int stillCount: 0
    property bool ready: false
    readonly property bool on: state !== ""
    readonly property bool shuffling: state === "shuffle"
    readonly property bool animMissing: videos.filter(v => v.kind === "anim").length < stillCount

    function stem(p) { return String(p).split("/").pop().replace(/\.[^.]+$/, "") }
    function pretty(p) { return stem(p).replace(/^(live|my)-/, "").replace(/-/g, " ").replace(/^[0-9 ]+/, "") }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function notify(t, b) { Quickshell.execDetached(["notify-send", "-a", "Furry Rice", "-i", Ui.icon, t, b || ""]) }

    // ── what is there ──
    function refresh() { lister.running = true }
    Process {
        id: lister
        command: ["sh", "-c", `
            L="$HOME/Pictures/Wallpapers/Live"; W="$HOME/Pictures/Wallpapers/Furry"
            for kind in live custom anim; do
                d="$L"; [ $kind = live ] || d="$L/$kind"
                ls "$d" 2>/dev/null | grep -iE '\\.(mp4|webm|mkv|mov|avi|m4v|gif)$' | grep -v '\\.part\\.' | sort | while read -r f; do
                    s="\${f%.*}"; p=""
                    for x in "$d/$s" "$W/$s"; do for e in png jpg jpeg webp; do [ -z "$p" ] && [ -e "$x.$e" ] && p="$x.$e"; done; done
                    printf 'V\\t%s\\t%s\\t%s\\n' "$kind" "$d/$f" "$p"
                done
            done
            printf '%s\\t%s\\n' S "$(ls "$W" 2>/dev/null | grep -ciE '\\.(png|jpe?g|webp)$')"
            printf '%s\\t%s\\n' T "$(cat "$HOME/.config/furry-rice/live" 2>/dev/null)"
            printf '%s\\t%s\\n' C "$(cat "\${XDG_RUNTIME_DIR:-/tmp}/furry-rice-live.playing" 2>/dev/null)"`]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = []
                for (const line of text.split("\n")) {
                    const f = line.split("\t")
                    if (f[0] === "V" && f[1] === "anim" && !f[3]) continue   // left from a wallpaper that is gone
                    if (f[0] === "V") v.push({ kind: f[1], path: f[2], poster: f[3] || "", name: root.pretty(f[2]) })
                    else if (f[0] === "S") root.stillCount = parseInt(f[1]) || 0
                    else if (f[0] === "T" && !root.ready) root.state = f[1] || ""
                    else if (f[0] === "C" && !root.ready) root.cur = f[1] || ""
                }
                root.videos = v
                if (!root.ready) { root.ready = true; root.restore() }
            }
        }
    }
    Component.onCompleted: refresh()

    // ── the player ──
    function stopScript() { return `pkill -x mpvpaper; for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x mpvpaper >/dev/null || break; sleep 0.05; done; pkill -9 -x mpvpaper; true` }
    function launch(video) {
        Quickshell.execDetached(["sh", "-c", stopScript() + `; setsid -f mpvpaper -f -p -o ${q(mpvOpts)} ALL ${q(video)} >/dev/null 2>&1`])
    }
    function stopPlayer() { Quickshell.execDetached(["sh", "-c", stopScript()]) }

    // Noctalia's own slideshow must pause while a video plays
    function automation(on) {
        return `T="\${XDG_CONFIG_HOME:-$HOME/.config}/noctalia/config.toml"
            [ -f "$T" ] && awk -v v="${on ? "true" : "false"}" '
                /^\\[/ { sec = ($0 ~ /^\\[wallpaper\\.automation\\][ \\t]*$/); done = 0 }
                sec && !done && /^enabled[ \\t]*=/ { print "enabled            = " v; done = 1; next } { print }' "$T" > "$T.new" \\
            && if cmp -s "$T" "$T.new"; then rm -f "$T.new"; else mv "$T.new" "$T"; pgrep -x noctalia >/dev/null && noctalia msg config-reload; fi; true`
    }

    function play(video, quiet) {
        if (!video) return
        cur = video
        if (state !== "shuffle") state = video
        const v = videos.find(x => x.path === video)
        const poster = v ? v.poster : ""
        // CUR before wallpaper-set: the colour hook must know this change is ours
        Quickshell.execDetached(["sh", "-c", `command -v mpvpaper >/dev/null || { notify-send -a "Furry Rice" "Нужен mpvpaper" "Установи: sudo pacman -S --needed mpvpaper"; exit 1; }
            S="$0"; printf '%s\\n' "$1" > "\${XDG_RUNTIME_DIR:-/tmp}/furry-rice-live.playing"
            if [ -n "$2" ] && pgrep -x noctalia >/dev/null; then
                w=$(noctalia msg wallpaper-get)
                [ -e "$S/live" ] || { [ -n "$w" ] && printf '%s\\n' "$w" > "$S/live-prev-wallpaper"; }
                [ "$w" = "$2" ] || noctalia msg wallpaper-set "$2"
            fi
            ${automation(false)}
            mkdir -p "$S"; printf '%s\\n' "$3" > "$S/live"`, st, video, poster, state])
        if (!blocked) launch(video)
        if (!quiet) notify("🎞 Живые обои: " + pretty(video), "Останавливаются, пока открыта игра или окно на весь экран")
    }

    function off(quiet) {
        shuffleTimer.stop()
        state = ""; cur = ""
        Quickshell.execDetached(["sh", "-c", `S="$0"; rm -f "$S/live"; ${stopScript()}
            ${automation(true)}
            prev=$(cat "$S/live-prev-wallpaper" 2>/dev/null); rm -f "$S/live-prev-wallpaper" "\${XDG_RUNTIME_DIR:-/tmp}/furry-rice-live.game"
            if [ -n "$prev" ] && [ -e "$prev" ] && pgrep -x noctalia >/dev/null; then
                w=$(noctalia msg wallpaper-get); [ -n "$w" ] && [ "$(dirname "$w")" != "$1" ] && noctalia msg wallpaper-set "$prev"
            fi; true`, st, walls])
        if (!quiet) notify("🖼 Анимация обоев выключена", "Включить снова: 🎞 в 🐾 Hub или Mod+Ctrl+V")
    }

    // ── 🎞 on / off for the wallpaper you have now ──
    function toggle() {
        if (on) {
            Quickshell.execDetached(["sh", "-c", `printf '%s\\n' "$1" > "$0/live-last"`, st, shuffling ? "shuffle" : "single"])
            off(false)
            return
        }
        toggler.running = true
    }
    Process {
        id: toggler
        command: ["sh", "-c", `cat "$0/live-last" 2>/dev/null; echo; pgrep -x noctalia >/dev/null && noctalia msg wallpaper-get`, root.st]
        stdout: StdioCollector {
            onStreamFinished: {
                const [last, wall] = text.split("\n")
                if (last.trim() === "shuffle") return root.shuffle(false)
                root.forWallpaper((wall || "").trim(), false)
            }
        }
    }
    // the live version of this wallpaper (made on the spot if it isn't there yet)
    function forWallpaper(wall, quiet) {
        const want = videos.find(v => wall && stem(v.path) === stem(wall))
        if (want) return play(want.path, quiet)
        if (wall && wall.startsWith(walls + "/")) {
            notify("⏳ Делаю живую версию", pretty(wall))
            maker.wall = wall; maker.quiet = quiet
            maker.command = [animate, "--quiet", "--only", stem(wall)]
            maker.running = true
            return
        }
        if (!quiet) shuffle(false)
    }
    Process {
        id: maker
        property string wall: ""
        property bool quiet: false
        onExited: { root.afterMake = wall; root.refresh() }
    }
    property string afterMake: ""
    onVideosChanged: if (afterMake) { const w = afterMake; afterMake = ""; const v = videos.find(x => stem(x.path) === stem(w)); if (v) play(v.path, maker.quiet) }

    // a wallpaper was picked elsewhere while a video plays: switch to its live version
    function follow(wall) {
        if (!on || !wall || stem(cur) === stem(wall)) return
        shuffleTimer.stop()
        if (state === "shuffle") state = cur || "single"     // a chosen wallpaper ends the shuffle
        if (videos.some(v => stem(v.path) === stem(wall)) || wall.startsWith(walls + "/")) { forWallpaper(wall, true); return }
        // a picture from somewhere else: show it as a normal wallpaper
        state = ""; cur = ""
        Quickshell.execDetached(["sh", "-c", `rm -f "$0/live"; ${stopScript()}; ${automation(true)}`, st])
    }

    // ── 🔀 a new one every 10 minutes ──
    function shuffle(quiet) {
        if (!videos.length) return notify("Нет живых обоев", "Сначала: ⏳ Анимировать все обои")
        state = "shuffle"
        nextShuffle()
        shuffleTimer.restart()
        if (!quiet) notify("🔀 Живые обои вперемешку", "Новые каждые 10 минут")
    }
    function nextShuffle() {
        const pool = videos.filter(v => v.path !== cur)
        const list = pool.length ? pool : videos
        if (list.length) play(list[Math.floor(Math.random() * list.length)].path, true)
    }
    Timer { id: shuffleTimer; interval: 600000; repeat: true; onTriggered: if (root.shuffling) root.nextShuffle(); else stop() }

    function animateAll() {
        Quickshell.execDetached(["setsid", "-f", animate])
        notify("⏳ Анимирую обои", "Пара минут в фоне, потом они появятся в 📼 Живых обоях")
    }

    // a path from a script: a video already in Live plays as it is, anything else is added first
    function open(path) {
        const isVideo = videoExt.some(e => path.toLowerCase().endsWith(e))
        if (isVideo && path.startsWith(liveDir + "/")) { shuffleTimer.stop(); state = path; play(path, false) }
        else add(path)
    }

    // ── ➕ your own video or picture ──
    function add(src) {
        adder.environment = { SRC: src || "" }
        adder.running = true
    }
    Process {
        id: adder
        command: ["sh", "-c", `
            L="$HOME/Pictures/Wallpapers/Live/custom"; W="$HOME/Pictures/Wallpapers/Furry"
            src="$SRC"
            [ -n "$src" ] || src=$(zenity --file-selection --title="➕ Своё видео или картинка на обои" \\
                --file-filter="Видео и картинки | *.mp4 *.webm *.mkv *.mov *.avi *.m4v *.gif *.png *.jpg *.jpeg *.webp *.bmp *.MP4 *.PNG *.JPG" 2>/dev/null) || exit 0
            [ -f "$src" ] || exit 0
            name=$(basename "$src"); ext=$(printf %s "\${name##*.}" | tr A-Z a-z)
            base=$(printf %s "\${name%.*}" | sed 's/[^[:alnum:]_.-]\\{1,\\}/-/g; s/^[-.]*//; s/[-.]*$//')
            size=$(stat -c %s "$src")
            case "$ext" in
            png|jpg|jpeg|webp|bmp)
                mkdir -p "$W"; base="my-\${base:-picture}"
                if [ "$(dirname "$src")" = "$W" ]; then printf '%s\\t%s\\n' IMAGE "$src"; exit; fi
                for f in "$W/$base"*; do [ -f "$f" ] && [ "$(stat -c %s "$f")" = "$size" ] && { printf '%s\\t%s\\n' IMAGE "$f"; exit; }; done
                dst="$W/$base.$ext"; i=2; while [ -e "$dst" ]; do dst="$W/$base-$i.$ext"; i=$((i+1)); done
                cp "$src" "$dst.part.tmp" && mv "$dst.part.tmp" "$dst" && printf '%s\\t%s\\n' IMAGE "$dst" || printf '%s\\t%s\\n' ERR "Не получилось скопировать" ;;
            mp4|webm|mkv|mov|avi|m4v|gif)
                mkdir -p "$L"; base="\${base:-video}"
                if [ "$(dirname "$src")" = "$L" ]; then dst="$src"
                else
                    for f in "$L/$base"* "$L/../$base"* "$L/../my-$base"*; do [ -f "$f" ] && [ "$(stat -c %s "$f")" = "$size" ] && { printf '%s\\t%s\\n' VIDEO "$f"; exit; }; done
                    dst="$L/$base.$ext"; i=2; while [ -e "$dst" ]; do dst="$L/$base-$i.$ext"; i=$((i+1)); done
                    ln "$src" "$dst" 2>/dev/null || { cp "$src" "$dst.part.tmp" && mv "$dst.part.tmp" "$dst"; } || { printf '%s\\t%s\\n' ERR "Не получилось скопировать"; exit; }
                fi
                p="\${dst%.*}.png"   # a still from the video: the system colours follow it
                [ -s "$p" ] || for at in 1 0; do ffmpeg -y -loglevel error -ss $at -i "$dst" -frames:v 1 -vf "scale='min(1920,iw)':-2" "$p" && [ -s "$p" ] && break; done
                printf '%s\\t%s\\n' VIDEO "$dst" ;;
            *) printf '%s\\t%s\\n' ERR "$name — это не видео и не картинка" ;;
            esac`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [kind, path] = text.trim().split("\t")
                if (kind === "ERR") root.notify("➕ " + path, "Подойдут видео (mp4, webm, mkv…) и картинки (png, jpg, webp)")
                else if (kind === "IMAGE") root.showImage(path)
                else if (kind === "VIDEO") { root.addedVideo = path; root.refresh() }
            }
        }
    }
    property string addedVideo: ""
    Connections {
        target: root
        function onVideosChanged() {
            if (!root.addedVideo) return
            const p = root.addedVideo; root.addedVideo = ""
            shuffleTimer.stop(); root.state = p
            root.play(p, true)
            root.notify("🎞 Твоё видео на обоях: " + root.pretty(p), "Оно теперь всегда в 📼 Живых обоях (🐾 Hub)")
        }
    }
    // a picture as the wallpaper: it stays in 🖼 Обои and the slideshow; a playing video stops
    function showImage(path) {
        if (on) { shuffleTimer.stop(); state = ""; cur = "" }
        Quickshell.execDetached(["sh", "-c", `rm -f "$0/live" "$0/live-prev-wallpaper"; ${stopScript()}; ${automation(true)}
            noctalia msg wallpaper-set "$1"`, st, path])
        notify("🖼 Твоя картинка на обоях: " + pretty(path), "Она теперь всегда в 🖼 Обои (🐾 Hub) и в автосмене обоев")
    }

    // ── at login (and after a reload of the shell): bring the last choice back ──
    function restore() {
        if (!on) return
        if (shuffling) waitWall.then = () => { if (!playingNow || !cur) nextShuffle(); shuffleTimer.restart() }
        else {
            const v = state
            if (!videos.some(x => x.path === v) && v.includes("/Live/anim/")) {   // not made yet: make it now
                waitWall.then = () => forWallpaper(walls + "/" + stem(v) + ".png", true)
            } else waitWall.then = () => { if (!playingNow) play(v, true) }
        }
        waitWall.n = 0
        waitWall.restart()
    }
    property bool playingNow: false
    // wait until Noctalia's picture is on screen, so the video lands on top of it
    Timer {
        id: waitWall
        property var then: null
        property int n: 0
        interval: 1000; repeat: true
        onTriggered: { n++; wallCheck.running = true }
    }
    Process {
        id: wallCheck
        command: ["sh", "-c", "niri msg layers | grep -q noctalia-wallpaper && echo UP; pgrep -x mpvpaper >/dev/null && echo PLAYING; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.playingNow = text.includes("PLAYING")
                if (text.includes("UP") || waitWall.n >= 30) { waitWall.stop(); if (waitWall.then) waitWall.then(); waitWall.then = null }
            }
        }
    }

    // ── the guard: games and fullscreen windows stop the video ──
    readonly property bool fullscreen: {
        const sizes = Quickshell.screens.map(s => Math.round(s.width) + "x" + Math.round(s.height))
        const active = new Set(Niri.workspaces.filter(w => w.is_active).map(w => w.id))
        return Object.values(Niri.windows).some(w => {
            const s = (w.layout || {}).window_size
            return s && active.has(w.workspace_id) && sizes.includes(Math.round(s[0]) + "x" + Math.round(s[1]))
        })
    }
    // a game in the background (another workspace) does not stop it: only one you can see, or game mode
    readonly property bool gameVisible: {
        const active = new Set(Niri.workspaces.filter(w => w.is_active).map(w => w.id))
        return Object.values(Niri.windows).some(w => active.has(w.workspace_id) && Game.isGame(w))
    }
    readonly property bool blocked: Game.active || gameVisible || fullscreen
    onBlockedChanged: guardNow()
    function guardNow() {
        if (!ready || !on) return
        const flag = rt + "/furry-rice-live.game"
        if (blocked) { stopPlayer(); Quickshell.execDetached(["sh", "-c", `echo 1 > "$0"`, flag]) }
        else { Quickshell.execDetached(["rm", "-f", flag]); if (cur) launch(cur) }
    }
    // every 5 s while a video is on: never two players, and put it back if Noctalia restarted under it
    Timer {
        interval: 5000; repeat: true
        running: root.ready && root.on && !root.blocked
        onTriggered: health.running = true
    }
    property string noctaliaPid: ""
    Process {
        id: health
        command: ["sh", "-c", "echo $(pgrep -xc mpvpaper) $(pgrep -x noctalia | head -1)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [n, pid] = text.trim().split(" ")
                const count = parseInt(n) || 0
                const restarted = root.noctaliaPid && pid && pid !== root.noctaliaPid
                if (pid) root.noctaliaPid = pid
                if (!root.cur || !pid) return
                if (count !== 1 || restarted) root.launch(root.cur)
            }
        }
    }

    // the playing file was remade (furry-rice-animate): show the new version
    function reload() { if (on && cur && !blocked) launch(cur) }
}
