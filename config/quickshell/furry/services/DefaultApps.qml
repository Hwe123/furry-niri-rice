pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 default applications manager (🐾 Hub → По умолчанию):
// scans installed .desktop entries and reads/writes xdg-mime, xdg-settings, and ~/.config/xdg-terminals.list.
Singleton {
    id: root

    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string termList: cfg + "/xdg-terminals.list"

    readonly property var categories: [
        { id: "browser",  icon: "globe", title: "Браузер",     mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"] },
        { id: "terminal", icon: "app_terminal", title: "Терминал",    mimes: [] },
        { id: "files",    icon: "chest", title: "Файлы",       mimes: ["inode/directory"] },
        { id: "image",    icon: "picture", title: "Картинки",    mimes: ["image/png", "image/jpeg", "image/webp", "image/gif"] },
        { id: "video",    icon: "film", title: "Видео",       mimes: ["video/mp4", "video/x-matroska", "video/webm", "video/avi"] },
        { id: "text",     icon: "doc", title: "Текст и код", mimes: ["text/plain", "application/json", "text/markdown"] }
    ]

    // map: category id -> current .desktop id
    property var current: ({ browser: "", terminal: "", files: "", image: "", video: "", text: "" })
    // map: category id -> array of { id: "foo.desktop", name: "Foo" }
    property var apps: ({ browser: [], terminal: [], files: [], image: [], video: [], text: [] })
    // map: .desktop id -> human name
    property var names: ({})
    property bool loading: false
    property bool loaded: false

    readonly property string summary: {
        const b = prettyName(current.browser), t = prettyName(current.terminal)
        if (b && t) return b + " · " + t
        return "браузер, терминал, файлы, медиа"
    }

    function prettyName(desktopId) {
        if (!desktopId) return "не задано"
        if (names[desktopId]) return names[desktopId]
        return desktopId.replace(/\.desktop$/, "").replace(/^org\.[^.]+\./, "")
    }

    function refresh() {
        if (scanProc.running) return
        loading = true
        scanProc.running = true
    }

    function setDefault(catId, desktopId) {
        if (!desktopId || current[catId] === desktopId) return
        const next = Object.assign({}, current)
        next[catId] = desktopId
        current = next

        const cat = categories.find(c => c.id === catId)
        const appName = prettyName(desktopId)
        if (catId === "terminal") {
            Quickshell.execDetached([
                "sh", "-c",
                `mkdir -p "$(dirname "$1")"; { printf '%s\\n' "$2"; grep -vxF "$2" "$1" 2>/dev/null; } > "$1.tmp" && mv "$1.tmp" "$1"`,
                "sh", root.termList, desktopId
            ])
        } else if (catId === "browser") {
            const mimes = cat ? cat.mimes : ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"]
            Quickshell.execDetached([
                "sh", "-c",
                `xdg-settings set default-web-browser "$1" >/dev/null 2>&1; shift; d="$1"; shift; xdg-mime default "$d" "$@" >/dev/null 2>&1; true`,
                "sh", desktopId, desktopId, ...mimes
            ])
        } else if (cat && cat.mimes.length) {
            Quickshell.execDetached(["xdg-mime", "default", desktopId, ...cat.mimes])
        }

        Quickshell.execDetached([
            "notify-send", "-a", "Furry Rice", "-i", Ui.icon, "-t", "2600",
            "По умолчанию: " + (cat ? cat.title : catId),
            appName
        ])
    }

    Process {
        id: scanProc
        command: ["sh", "-c", `
            echo "CUR|browser|$(xdg-settings get default-web-browser 2>/dev/null || xdg-mime query default x-scheme-handler/http 2>/dev/null)"
            echo "CUR|terminal|$(grep -v '^[[:space:]]*#' "$HOME/.config/xdg-terminals.list" 2>/dev/null | grep -v '^[[:space:]]*$' | head -n 1)"
            echo "CUR|files|$(xdg-mime query default inode/directory 2>/dev/null)"
            echo "CUR|image|$(xdg-mime query default image/png 2>/dev/null)"
            echo "CUR|video|$(xdg-mime query default video/mp4 2>/dev/null)"
            echo "CUR|text|$(xdg-mime query default text/plain 2>/dev/null)"
            for dir in "$HOME/.local/share/applications" /usr/share/applications "$HOME/.local/share/flatpak/exports/share/applications" /var/lib/flatpak/exports/share/applications; do
                [ -d "$dir" ] || continue
                for f in "$dir"/*.desktop; do
                    [ -f "$f" ] || continue
                    grep -qiE '^(NoDisplay|Hidden)=true' "$f" && continue
                    id=$(basename "$f")
                    name=$(sed -n '/^\\[Desktop Entry\\]/,/^\\[/ { /^Name=/{ s/^Name=//; p; q; } }' "$f")
                    [ -n "$name" ] || continue
                    cats=$(sed -n '/^\\[Desktop Entry\\]/,/^\\[/ { /^Categories=/{ s/^Categories=//; p; q; } }' "$f")
                    mime=$(sed -n '/^\\[Desktop Entry\\]/,/^\\[/ { /^MimeType=/{ s/^MimeType=//; p; q; } }' "$f")
                    matched=""
                    case ";$cats;$mime;" in
                        *";WebBrowser;"*|*";x-scheme-handler/http;"*|*";x-scheme-handler/https;"*) matched="$matched,browser" ;;
                    esac
                    case ";$cats;" in
                        *";TerminalEmulator;"*) matched="$matched,terminal" ;;
                    esac
                    case ";$cats;$mime;" in
                        *";FileManager;"*|*";inode/directory;"*) matched="$matched,files" ;;
                    esac
                    case ";$mime;" in
                        *";image/png;"*|*";image/jpeg;"*|*";image/webp;"*) matched="$matched,image" ;;
                    esac
                    case ";$mime;" in
                        *";video/mp4;"*|*";video/x-matroska;"*|*";video/webm;"*) matched="$matched,video" ;;
                    esac
                    case ";$cats;$mime;" in
                        *";TextEditor;"*|*";text/plain;"*) matched="$matched,text" ;;
                    esac
                    [ -n "$matched" ] && printf 'APP|%s|%s|%s\\n' "$id" "$name" "\${matched#,}"
                done
            done
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const cur = { browser: "", terminal: "", files: "", image: "", video: "", text: "" }
                const byCat = { browser: [], terminal: [], files: [], image: [], video: [], text: [] }
                const seen = { browser: {}, terminal: {}, files: {}, image: {}, video: {}, text: {} }
                const nm = {}

                for (const raw of text.split("\n")) {
                    if (!raw) continue
                    const p = raw.split("|")
                    if (p[0] === "CUR" && p.length >= 3) {
                        cur[p[1]] = p[2].trim()
                    } else if (p[0] === "APP" && p.length >= 4) {
                        const id = p[1].trim(), name = p[2].trim(), cats = p[3].trim().split(",")
                        if (!nm[id]) nm[id] = name
                        for (const c of cats) {
                            if (!byCat[c] || seen[c][id]) continue
                            seen[c][id] = true
                            byCat[c].push({ id: id, name: name })
                        }
                    }
                }

                for (const c in byCat) {
                    byCat[c].sort((a, b) => a.name.localeCompare(b.name))
                    if (cur[c] && !seen[c][cur[c]]) {
                        byCat[c].unshift({ id: cur[c], name: nm[cur[c]] || cur[c].replace(/\.desktop$/, "") })
                    }
                }

                root.names = nm
                root.current = cur
                root.apps = byCat
                root.loading = false
                root.loaded = true
            }
        }
    }
}
