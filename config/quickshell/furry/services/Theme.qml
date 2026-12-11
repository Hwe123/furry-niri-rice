pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 Colors of the whole shell. Noctalia writes them from the wallpaper (template "furry_qml_colors")
// into ~/.cache/furry-rice/qml-colors.json; this file follows every change live.
Singleton {
    id: root

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/furry-rice"

    readonly property color primary: c.primary
    readonly property color textOnPrimary: c.text_on_primary
    readonly property color secondary: c.secondary
    readonly property color tertiary: c.tertiary
    readonly property color danger: c.error
    readonly property color surface: c.surface
    readonly property color surfaceHigh: c.surface_container_high
    readonly property color text: c.text
    readonly property color textDim: c.text_dim
    readonly property color outline: c.outline_variant

    // look of the bar (same as the Noctalia bar of the rice)
    readonly property int barHeight: 38
    readonly property int barMargin: 6
    readonly property int barRadius: 16
    readonly property real barOpacity: 0.38
    readonly property real pillOpacity: 0.62
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    // the 🐾 emoji is always drawn blue: text from other programs gets the paw glyph, which takes the wallpaper colour
    function paw(s) { return s ? String(s).replace(/🐾/g, "󰏩") : s }

    function alpha(col, a) { return Qt.rgba(col.r, col.g, col.b, a) }

    FileView {
        path: root.cacheDir + "/qml-colors.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false

        JsonAdapter {
            id: c
            // Furry fallback until Noctalia has written the wallpaper colors.
            // (no key may start with "on": QML reads such names as signal handlers and they stay black)
            property string primary: "#ff7ab8"
            property string text_on_primary: "#2b0718"
            property string secondary: "#b46bff"
            property string tertiary: "#7ad7ff"
            property string error: "#ff4d6d"
            property string surface: "#160d1a"
            property string surface_container_high: "#2a1d30"
            property string text: "#f4e9ff"
            property string text_dim: "#d7c6ee"
            property string outline_variant: "#4d3a55"
        }
    }
}
