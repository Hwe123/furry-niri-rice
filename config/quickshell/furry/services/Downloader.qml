pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 ⬇ FFmpeg & Stream Downloader service (replaces the GTK4 Python app).
// Supports YouTube/Twitch/VK/TikTok via yt-dlp, direct HLS/DASH (.m3u8/.mpd) via ffmpeg,
// and pasted `ffmpeg ... -i <url> ...` commands from browser DevTools.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    property string saveDir: home + "/Downloads"
    property string quality: "best"      // best | 1080 | 720 | 480 | mp3 | opus
    property string filename: ""

    readonly property var qualities: [
        { id: "best", label: "Лучшее" },
        { id: "1080", label: "1080p" },
        { id: "720",  label: "720p" },
        { id: "480",  label: "480p" },
        { id: "mp3",  label: "MP3" },
        { id: "opus", label: "Opus" }
    ]

    property bool running: dlProc.running
    property real progress: 0            // 0..1
    property string speed: ""
    property string eta: ""
    property string sizeText: ""
    property string status: "Вставь ссылку или команду ffmpeg"
    property string log: ""
    property string lastFile: ""
    property var history: []             // [{ name, path, kind, time }]

    property real _durationSec: 0
    property string _pendingOut: ""

    Component.onCompleted: detectDirProc.running = true

    Process {
        id: detectDirProc
        command: ["sh", "-c", 'for d in "$(xdg-user-dir DOWNLOAD 2>/dev/null)" "$HOME/Загрузки" "$HOME/Downloads" "$HOME/Videos"; do [ -n "$d" ] && [ -d "$d" ] && { echo "$d"; exit 0; }; done; mkdir -p "$HOME/Downloads"; echo "$HOME/Downloads"']
        stdout: StdioCollector {
            onStreamFinished: {
                const d = text.trim()
                if (d) root.saveDir = d
            }
        }
    }

    function pickFolder() {
        if (!dirProc.running) dirProc.running = true
    }

    Process {
        id: dirProc
        command: ["sh", "-c", `
            if command -v zenity >/dev/null 2>&1; then
                zenity --file-selection --directory --title="Папка сохранения" 2>/dev/null
            elif command -v kdialog >/dev/null 2>&1; then
                kdialog --getexistingdirectory "$HOME" 2>/dev/null
            fi
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = text.trim()
                if (d && d.startsWith("/")) root.saveDir = d
            }
        }
    }

    function parseInput(raw) {
        const text = (raw || "").trim()
        const res = { url: text, referer: "", userAgent: "", headers: [], name: "", isCmd: false }
        if (!text) return res
        if (/^(sudo\s+)?ffmpeg\b/.test(text)) {
            res.isCmd = true
            const toks = text.match(/(?:[^\s"']+|"[^"]*"|'[^']*')+/g) || []
            const unq = s => s.replace(/^['"]|['"]$/g, "")
            for (let i = 1; i < toks.length; i++) {
                const t = unq(toks[i])
                const nxt = i + 1 < toks.length ? unq(toks[i + 1]) : ""
                if (t === "-i" && nxt) { res.url = nxt; i++ }
                else if ((t === "-referer" || t === "--referer") && nxt) { res.referer = nxt; i++ }
                else if ((t === "-user_agent" || t === "-user-agent") && nxt) { res.userAgent = nxt; i++ }
                else if (t === "-headers" && nxt) {
                    for (const line of nxt.replace(/\\r\\n/g, "\n").split("\n")) {
                        const l = line.trim()
                        if (!l) continue
                        if (/^referer:/i.test(l)) res.referer = l.slice(8).trim()
                        else if (/^user-agent:/i.test(l)) res.userAgent = l.slice(11).trim()
                        else res.headers.push(l)
                    }
                    i++
                } else if (!t.startsWith("-") && t !== "ffmpeg" && !toks[i - 1].startsWith("-")) {
                    res.name = t.split("/").pop().replace(/\.[^.]+$/, "")
                }
            }
        }
        if (!res.name && /^https?:\/\//i.test(res.url)) {
            const clean = res.url.split("?")[0].replace(/\/+$/, "")
            const leaf = decodeURIComponent(clean.split("/").pop() || "").replace(/\.[^.]+$/, "")
            if (leaf && !/^(index|master|playlist|manifest|chunklist|video|stream)$/i.test(leaf)) res.name = leaf
        }
        return res
    }

    function isDirectStream(url) {
        const low = (url || "").toLowerCase()
        const base = low.split("?")[0]
        return /\.(m3u8|mpd|ts|mp4|mkv|webm|mov|mp3|m4a|aac|flac)$/.test(base) || low.includes(".m3u8") || low.includes(".mpd")
    }

    function start(rawInput) {
        if (dlProc.running) return
        const info = parseInput(rawInput)
        if (!info.url) { status = "Укажи ссылку или команду ffmpeg"; return }

        progress = 0; speed = ""; eta = ""; sizeText = ""; log = ""; _durationSec = 0
        const customName = (filename || info.name || "").replace(/[\\/:*?"<>|]+/g, "_").trim()
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        const stem = customName || ("video_" + stamp)

        const direct = info.isCmd || isDirectStream(info.url)
        if (direct) {
            const audioOnly = quality === "mp3" || quality === "opus"
            const ext = quality === "mp3" ? "mp3" : (quality === "opus" ? "opus" : "mp4")
            const outPath = saveDir + "/" + stem + "." + ext
            _pendingOut = outPath
            const cmd = ["ffmpeg", "-hide_banner", "-y"]
            if (info.referer) cmd.push("-referer", info.referer)
            if (info.userAgent) cmd.push("-user_agent", info.userAgent)
            if (info.headers.length) cmd.push("-headers", info.headers.join("\r\n") + "\r\n")
            cmd.push("-i", info.url)
            if (quality === "mp3") cmd.push("-vn", "-c:a", "libmp3lame", "-q:a", "2")
            else if (quality === "opus") cmd.push("-vn", "-c:a", "libopus", "-b:a", "160k")
            else cmd.push("-c", "copy", "-bsf:a", "aac_adtstoasc")
            cmd.push(outPath)
            status = "Загрузка потока через ffmpeg…"
            dlProc.command = cmd
        } else {
            const tpl = customName ? (saveDir + "/" + customName + ".%(ext)s") : (saveDir + "/%(title).120s.%(ext)s")
            _pendingOut = ""
            const cmd = ["yt-dlp", "--newline", "--no-playlist", "-o", tpl, "--print", "after_move:FURRY_OUT:%(filepath)s"]
            if (quality === "mp3") cmd.push("-x", "--audio-format", "mp3", "--audio-quality", "0")
            else if (quality === "opus") cmd.push("-x", "--audio-format", "opus")
            else if (quality === "1080") cmd.push("-f", "bestvideo[height<=1080]+bestaudio/best[height<=1080]/best", "--merge-output-format", "mp4")
            else if (quality === "720") cmd.push("-f", "bestvideo[height<=720]+bestaudio/best[height<=720]/best", "--merge-output-format", "mp4")
            else if (quality === "480") cmd.push("-f", "bestvideo[height<=480]+bestaudio/best[height<=480]/best", "--merge-output-format", "mp4")
            else cmd.push("-f", "bestvideo+bestaudio/best", "--merge-output-format", "mp4")
            if (info.referer) cmd.push("--referer", info.referer)
            if (info.userAgent) cmd.push("--user-agent", info.userAgent)
            cmd.push(info.url)
            status = "Загрузка через yt-dlp…"
            dlProc.command = cmd
        }
        dlProc.running = true
    }

    function cancel() {
        if (!dlProc.running) return
        dlProc.running = false
        status = "Загрузка отменена"
    }

    function openFolder() { Quickshell.execDetached(["xdg-open", saveDir]) }
    function playFile(path) { if (path) Quickshell.execDetached(["mpv", path]) }

    function _parseLine(line) {
        if (!line) return
        if (line.startsWith("FURRY_OUT:")) {
            _pendingOut = line.slice(10).trim()
            return
        }
        log = (log ? log + "\n" : "") + line
        if (log.length > 4000) log = log.slice(-3000)

        // yt-dlp progress
        const ym = line.match(/\[download\]\s+(\d+(?:\.\d+)?)%\s+of\s+~?(\S+)(?:\s+at\s+(\S+))?(?:\s+ETA\s+(\S+))?/)
        if (ym) {
            progress = Math.max(0, Math.min(1, parseFloat(ym[1]) / 100))
            sizeText = ym[2] || ""
            speed = ym[3] || ""
            eta = ym[4] || ""
            status = "Скачивание: " + Math.round(progress * 100) + "%"
            return
        }
        // ffmpeg duration / time
        const dm = line.match(/Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)/)
        if (dm) _durationSec = parseInt(dm[1], 10) * 3600 + parseInt(dm[2], 10) * 60 + parseFloat(dm[3])
        const tm = line.match(/time=\s*(\d+):(\d+):(\d+(?:\.\d+)?)/)
        if (tm) {
            const cur = parseInt(tm[1], 10) * 3600 + parseInt(tm[2], 10) * 60 + parseFloat(tm[3])
            if (_durationSec > 0) progress = Math.max(0, Math.min(1, cur / _durationSec))
            const sm = line.match(/speed=\s*([\d.]+x)/)
            const zm = line.match(/size=\s*(\S+)/)
            if (sm) speed = sm[1]
            if (zm) sizeText = zm[1]
            status = _durationSec > 0 ? ("Поток: " + Math.round(progress * 100) + "%") : ("Поток: " + tm[1] + ":" + tm[2] + ":" + Math.floor(parseFloat(tm[3])))
        }
    }

    Process {
        id: dlProc
        stdout: SplitParser { onRead: l => root._parseLine(l) }
        stderr: SplitParser { onRead: l => root._parseLine(l) }
        onExited: code => {
            if (code === 0) {
                root.progress = 1
                const out = root._pendingOut
                root.lastFile = out
                const name = out ? out.split("/").pop() : "Файл сохранён"
                root.status = "Готово: " + name
                if (out) {
                    const entry = { name: name, path: out, time: Qt.formatDateTime(new Date(), "HH:mm") }
                    root.history = [entry].concat(root.history.filter(x => x.path !== out)).slice(0, 12)
                }
                Quickshell.execDetached(["notify-send", "-a", "Furry Rice", "-i", Ui.icon, "󰇚 Загрузка завершена", name])
            } else if (root.status !== "Загрузка отменена") {
                root.status = "Ошибка загрузки (код " + code + ")"
            }
        }
    }
}
