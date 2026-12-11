pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 🎭 modes: the whole desktop changes its mood in one click (🐾 Hub top row, Mod+Shift+X).
//   normal  everything as usual
//   film    no notifications, desktop widgets hidden — just the picture
//   night   warm night light, no notifications
//   focus   no notifications, desktop widgets hidden, the screen never sleeps
// Every mode is undone exactly when you switch to another one. Not kept over a reboot.
// The current one is also in $XDG_RUNTIME_DIR/furry-niri-mode for the scripts.
Singleton {
    id: root

    readonly property var order: ["normal", "film", "night", "focus"]
    readonly property var names: ({ normal: "🐾 Обычный", film: "🎬 Кино", night: "🌙 Ночь", focus: "🧘 Фокус" })
    readonly property var about: ({
        normal: "Всё как обычно",
        film: "Уведомления молчат, виджеты спрятаны — только картинка",
        night: "Тёплый ночной свет, уведомления молчат",
        focus: "Уведомления молчат, виджеты спрятаны, экран не гаснет"
    })
    readonly property var parts: ({ normal: [], film: ["dnd", "widgets"], night: ["night", "dnd"], focus: ["dnd", "widgets", "caffeine"] })
    readonly property string file: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/furry-niri-mode"

    property string mode: "normal"

    FileView {
        id: state
        path: root.file
        printErrors: false
        onLoaded: { const m = text().trim(); if (root.parts[m]) root.mode = m }
    }

    function apply(part, on) {
        switch (part) {
        case "dnd": Notifs.setDnd(on); break
        case "widgets": if (on || !Game.active) Desk.setHidden(on ? "hide" : "on"); break
        case "night": Quickshell.execDetached(["noctalia", "msg", "nightlight-force-toggle"]); break
        case "caffeine": Quickshell.execDetached(["noctalia", "msg", on ? "caffeine-enable" : "caffeine-disable"]); break
        }
    }

    function set(m) {
        if (!parts[m] || m === mode) return
        const old = parts[mode], now = parts[m]
        for (const p of old) if (!now.includes(p)) apply(p, false)   // undo the old mode first
        for (const p of now) if (!old.includes(p)) apply(p, true)
        mode = m
        if (m === "normal") Quickshell.execDetached(["rm", "-f", file])
        else state.setText(m + "\n")
        // critical, so it shows even with "do not disturb" on
        Quickshell.execDetached(["notify-send", "-a", "Furry Niri", "-i", Ui.icon, "-u", now.includes("dnd") ? "critical" : "normal",
                                 "-t", "3000", "Режим: " + names[m], about[m]])
    }
    function next() { set(order[(order.indexOf(mode) + 1) % order.length]) }
}
