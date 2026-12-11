pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// ⚔ Terraria Pixel v4.0 — colors, pixel fonts, sprites and Terraria UI palette.
// Still follows Noctalia's dynamic wallpaper palette (~/.cache/furry-rice/qml-colors.json),
// blended with authentic Terraria inventory-panel bevels and golden hotbar highlights.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string cfgDir: Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/furry-rice"
    readonly property string spriteDir: "file://" + cfgDir + "/quickshell/furry/assets/terraria/"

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

    // ⚔ Terraria Pixel UI palette (beveled royal indigo + golden hotbar + life/mana accents)
    readonly property bool pixelMode: true
    readonly property color gold: "#f5c842"
    readonly property color goldBright: "#fff099"
    readonly property color goldDark: "#9e6b10"
    readonly property color hpRed: "#ef233c"
    readonly property color manaBlue: "#29b6f6"
    readonly property color emerald: "#4caf50"
    readonly property color pixelDark: "#0b0f1e"
    readonly property color panelBlue: mix(Qt.rgba(0.16, 0.21, 0.42, 1), surface, 0.35)
    readonly property color slotBlue: mix(Qt.rgba(0.22, 0.28, 0.54, 1), surfaceHigh, 0.32)
    readonly property color bevelLight: alpha(mix(Qt.rgba(0.55, 0.68, 1.0, 1), primary, 0.35), 0.55)
    readonly property color bevelShadow: alpha("#060814", 0.72)

    // ⚔ Pixel HUD bar dimensions (sharp pixel corners, zero rounded blur pills)
    readonly property int barHeight: 42
    readonly property int barMargin: 6
    readonly property int barRadius: 0
    readonly property real barOpacity: 0.84
    readonly property real pillOpacity: 0.88

    // ⚔ one pixel font everywhere: Press Start 2P (Cyrillic included; Nerd Font icons fall back on their own).
    // It is about twice as wide as an ordinary font, so every size goes through px(): the same layouts still fit.
    readonly property string font: "Press Start 2P"
    readonly property string fontPixel: "Press Start 2P"
    readonly property string fontMono: "Press Start 2P"
    readonly property real fontScale: 0.7
    function px(n) { return Math.max(7, Math.round(n * fontScale)) }
    readonly property int fontSize: 10

    function sprite(name) { return spriteDir + name + ".png" }
    // ⚔ a pixel icon for a program (window title, tray): "" when there is none of ours
    readonly property var appSprites: [
        [/claude/i, "app_claude"], [/firefox|librewolf|zen/i, "app_firefox"], [/discord|vesktop|webcord/i, "app_discord"],
        [/steam/i, "app_steam"], [/telegram/i, "app_telegram"], [/kitty|alacritty|foot|terminal|konsole/i, "app_terminal"],
        [/nautilus|thunar|dolphin|nemo|files/i, "app_files"], [/code|codium|zed|sublime/i, "app_code"]
    ]
    function appSprite(id) {
        for (const [re, name] of appSprites) if (re.test(id || "")) return name
        return ""
    }
    function paw(s) { return s ? String(s).replace(/🐾/g, "⚔") : s }
    function alpha(col, a) { return Qt.rgba(col.r, col.g, col.b, a) }
    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }

    FileView {
        path: root.cacheDir + "/qml-colors.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false

        JsonAdapter {
            id: c
            // Terraria Forest Twilight fallback until Noctalia writes wallpaper colors
            property string primary: "#f5c842"
            property string text_on_primary: "#1a1204"
            property string secondary: "#4caf50"
            property string tertiary: "#29b6f6"
            property string error: "#ef233c"
            property string surface: "#141a33"
            property string surface_container_high: "#222c54"
            property string text: "#f4f6ff"
            property string text_dim: "#b8c4e8"
            property string outline_variant: "#4a5c99"
        }
    }
}
