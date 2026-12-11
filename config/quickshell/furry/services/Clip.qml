pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 clipboard history: wl-paste watches the clipboard, cliphist keeps the history (text and pictures)
Singleton {
    id: root
    property var items: []          // [{id, text, image}] newest first

    // the watcher lives as long as the shell
    // a watcher left over from an earlier start of the shell would store everything twice
    Process {
        running: true
        command: ["pkill", "-f", "^(/usr/bin/)?wl-paste --watch cliphist"]
        onExited: watcher.running = true
    }
    Process {
        id: watcher
        command: ["wl-paste", "--watch", "cliphist", "-max-items", "200", "store"]
        onExited: restart.start()
    }
    Timer { id: restart; interval: 2000; onTriggered: watcher.running = true }

    function refresh() { lister.running = true }
    Process {
        id: lister
        property var acc: []
        command: ["cliphist", "list"]
        onStarted: acc = []
        stdout: SplitParser {
            onRead: l => {
                const i = l.indexOf("\t"); if (i < 0) return
                const t = l.slice(i + 1)
                const img = /^\[\[ binary data .*(png|jpe?g|webp|bmp|gif)/i.exec(t)
                lister.acc.push({ id: l.slice(0, i), text: t, image: !!img })
            }
        }
        onExited: root.items = acc
    }

    // copy an entry back; paste: also type Ctrl+V into the window that has focus
    function use(item, paste) {
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy" + (paste ? " && sleep 0.25 && wtype -M ctrl v -m ctrl" : ""), "sh", item.id + "\t" + item.text])
    }
    function remove(item) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "sh", item.id + "\t" + item.text])
        items = items.filter(x => x !== item)
    }
    function wipe() { Quickshell.execDetached(["cliphist", "wipe"]); items = [] }

    // picture preview: decoded once into the cache
    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/furry-rice/clip"
    function thumb(item) {
        const f = thumbDir + "/" + item.id + ".png"
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$2\"; [ -s \"$3\" ] || printf '%s' \"$1\" | cliphist decode > \"$3\"", "sh", item.id + "\t" + item.text, thumbDir, f])
        return f
    }
}
