pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 🎨 recolor the whole system with ANY color (🐾 Hub → Цвет системы, Mod+Ctrl+P).
// Builds a full Noctalia palette (dark + light + terminal) from one color, saves it as
// ~/.config/noctalia/palettes/Custom.json and applies it live: bar, panels, Alt+Tab glow, window borders,
// terminals, GTK/Qt. "wallpaper" = colors follow the wallpaper again.
// The choice is kept in ~/.config/furry-rice/style ("custom #rrggbb" | "wallpaper").
Singleton {
    id: root

    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string styleFile: cfg + "/furry-rice/style"
    readonly property string pendingFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/furry-rice-color.pending"

    readonly property var presets: [     // [pixel sprite, name, colour]
        ["gem_ruby", "Blood Red", "#c8102e"], ["blossom", "Sakura Pink", "#ff7eb6"], ["gem_amethyst", "Neon Purple", "#b44bff"],
        ["gem_sapphire", "Cyber Blue", "#2f9bff"], ["drop", "Ice Cyan", "#3ee8ff"], ["gem_emerald", "Matrix Green", "#22ff66"],
        ["flame_potion", "Toxic Lime", "#b6ff3b"], ["gem_amber", "Amber", "#ffb000"], ["flame", "Fox Orange", "#ff7a1a"], ["fallen_star", "Ghost White", "#e8e8f0"]
    ]

    property string style: "wallpaper"            // "wallpaper" | "custom #rrggbb"
    readonly property string custom: style.startsWith("custom ") ? style.slice(7) : ""

    FileView {
        id: styleView
        path: root.styleFile
        printErrors: false
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.style = text().trim() || "wallpaper"
    }

    // the wrapper could not reach the shell (an install before the shell ran): do it now
    Process {
        running: true
        command: ["sh", "-c", `cat "$0" 2>/dev/null && rm -f "$0"`, root.pendingFile]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.command(text.trim()) }
    }

    // ── colour maths (HLS like Python's colorsys) ──
    function clamp(v) { return Math.max(0, Math.min(1, v)) }
    function hex(r, g, b) { return "#" + [r, g, b].map(v => Math.round(clamp(v) * 255).toString(16).padStart(2, "0")).join("") }
    function toHls(c) {
        const r = c.r, g = c.g, b = c.b, mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2
        if (mx === mn) return [0, l, 0]
        const d = mx - mn, s = l <= 0.5 ? d / (mx + mn) : d / (2 - mx - mn)
        const rc = (mx - r) / d, gc = (mx - g) / d, bc = (mx - b) / d
        let h = r === mx ? bc - gc : g === mx ? 2 + rc - bc : 4 + gc - rc
        h = ((h / 6) % 1 + 1) % 1
        return [h, l, s]
    }
    function hls(h, l, s) {
        h = ((h % 1) + 1) % 1; l = clamp(l); s = clamp(s)
        if (s === 0) return hex(l, l, l)
        const m2 = l <= 0.5 ? l * (1 + s) : l + s - l * s, m1 = 2 * l - m2
        const v = hh => { hh = ((hh % 1) + 1) % 1; return hh < 1 / 6 ? m1 + (m2 - m1) * hh * 6 : hh < 0.5 ? m2 : hh < 2 / 3 ? m1 + (m2 - m1) * (2 / 3 - hh) * 6 : m1 }
        return hex(v(h + 1 / 3), v(h), v(h - 1 / 3))
    }
    function parse(s) {
        s = String(s || "").trim()
        let m = s.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/)
        if (m) return hex(m[1] / 255, m[2] / 255, m[3] / 255)
        m = s.match(/^#?([0-9a-fA-F]{6})/)
        return m ? "#" + m[1].toLowerCase() : ""
    }

    function build(primary) {
        const [h, l, s] = toHls(Qt.color(primary))
        const grey = s < 0.12
        const sBg = grey ? 0 : Math.min(0.55, s * 0.6)
        const p = grey ? hls(h, Math.max(l, 0.8), 0) : hls(h, Math.max(l, 0.55), s)
        const sec = hls(h + 0.045, 0.62, Math.min(1, s * 0.95))
        const ter = grey ? "#ff1f2e" : hls(h + 0.5, 0.65, 0.85)
        const onDark = hls(h, 0.05, sBg)
        const dark = {
            primary: p, on_primary: onDark, secondary: sec, on_secondary: onDark, tertiary: ter, on_tertiary: onDark,
            error: "#ffcc00", on_error: "#1a1000",
            surface: hls(h, 0.035, sBg), on_surface: hls(h, 0.93, grey ? 0 : 0.35),
            on_surface_variant: hls(h, 0.76, grey ? 0 : 0.6), surface_container: hls(h, 0.075, sBg),
            outline_variant: hls(h, 0.24, sBg * 0.9), shadow: "#000000", hover: hls(h, 0.14, sBg), on_hover: "#ffffff"
        }
        dark.terminal = {
            background: dark.surface, foreground: hls(h, 0.9, grey ? 0 : 0.3), cursor: p, cursor_text: dark.surface,
            selection_bg: p, selection_fg: dark.surface,
            normal: { black: dark.surface_container, red: "#ff3b4e", green: "#7dff6b", yellow: "#ffcc00",
                      blue: grey ? "#5c9dff" : hls(h, 0.6, 0.9), magenta: sec, cyan: hls(h + 0.08, 0.7, 0.8), white: hls(h, 0.88, 0.2) },
            bright: { black: dark.outline_variant, red: "#ff6b7a", green: "#a8ff99", yellow: "#ffe066",
                      blue: grey ? "#8ab8ff" : hls(h, 0.72, 0.9), magenta: hls(h + 0.045, 0.75, 0.9), cyan: hls(h + 0.08, 0.82, 0.8), white: "#ffffff" }
        }
        const pl = grey ? "#303038" : hls(h, Math.min(l, 0.42), s)
        const light = {
            primary: pl, on_primary: "#ffffff", secondary: hls(h + 0.045, 0.42, s * 0.9), on_secondary: "#ffffff",
            tertiary: hls(h + 0.5, 0.38, 0.7), on_tertiary: "#ffffff", error: "#a37a00", on_error: "#ffffff",
            surface: hls(h, 0.97, sBg), on_surface: hls(h, 0.1, sBg), on_surface_variant: hls(h, 0.3, 0.5),
            surface_container: hls(h, 0.92, sBg), outline_variant: hls(h, 0.75, sBg), shadow: "#000000",
            hover: hls(h, 0.88, sBg), on_hover: hls(h, 0.1, sBg)
        }
        light.terminal = {
            background: light.surface, foreground: light.on_surface, cursor: pl, cursor_text: "#ffffff", selection_bg: pl, selection_fg: "#ffffff",
            normal: { black: light.on_surface, red: "#c4001a", green: "#3d7a00", yellow: "#a37a00", blue: hls(h, 0.4, 0.8),
                      magenta: light.secondary, cyan: hls(h + 0.08, 0.35, 0.7), white: light.surface_container },
            bright: { black: light.on_surface_variant, red: "#e0283a", green: "#5c9e00", yellow: "#c99600", blue: hls(h, 0.5, 0.8),
                      magenta: hls(h + 0.045, 0.5, 0.9), cyan: hls(h + 0.08, 0.45, 0.7), white: "#ffffff" }
        }
        return { version: 2, base: "Custom", dark: dark, light: light }
    }

    // writes [theme] source / custom_palette into Noctalia's config.toml (kept over restarts) and applies it live
    function setTheme(source, palette, title, body) {
        applier.environment = { SRC: source, PAL: palette, TITLE: title, BODY: body }
        applier.running = false
        applier.running = true
    }
    Process {
        id: applier
        command: ["sh", "-c", `
            T="\${XDG_CONFIG_HOME:-$HOME/.config}/noctalia/config.toml"
            if [ -f "$T" ]; then
                grep -q '^\\[theme\\]' "$T" || printf '\\n[theme]\\n' >> "$T"
                awk -v src="$SRC" -v pal="$PAL" '
                    /^\\[/ { inth = ($0 ~ /^\\[theme\\][ \\t]*$/); print; if (inth) { printf "source            = \\"%s\\"\\n", src; if (pal != "") printf "custom_palette    = \\"%s\\"\\n", pal }; next }
                    inth && /^(source|custom_palette)[ \\t]*=/ { next }
                    { print }' "$T" > "$T.tmp" && mv "$T.tmp" "$T"
            fi
            if pgrep -x noctalia >/dev/null; then
                noctalia msg color-scheme-set "$SRC" "\${PAL:-vibrant}"; sleep 1; noctalia msg templates-apply
            fi
            [ -n "$TITLE" ] && notify-send -a "Furry Rice" -i "$HOME/.local/share/icons/hicolor/256x256/apps/furry-rice.png" "$TITLE" "$BODY"
            true`]
    }
    FileView { id: paletteOut; path: root.cfg + "/noctalia/palettes/Custom.json"; printErrors: false }

    function saveStyle(v) { style = v; Quickshell.execDetached(["sh", "-c", `mkdir -p "$(dirname "$0")"; printf '%s\\n' "$1" > "$0"`, styleFile, v]) }

    function applyColor(c, quiet) {
        c = parse(c)
        if (!c) return
        Quickshell.execDetached(["mkdir", "-p", cfg + "/noctalia/palettes"])
        paletteOut.setText(JSON.stringify(build(c), null, 2))
        saveStyle("custom " + c)
        setTheme("custom", "Custom", quiet ? "" : "Цвет системы: " + c, "Панель, окна, Alt+Tab и терминал перекрашены")
    }
    function wallpaperMode(quiet) {
        saveStyle("wallpaper")
        setTheme("wallpaper", "", quiet ? "" : "Цвета снова из обоев", "")
    }

    // 💧 the eyedropper: a colour from the wallpaper or anywhere on screen
    function pick() { Ui.close(); picker.running = true }
    Process {
        id: picker
        command: ["sh", "-c", "sleep 0.25; hyprpicker -f hex"]
        stdout: StdioCollector { onStreamFinished: { const c = root.parse(text); if (c) root.applyColor(c, false) } }
    }

    // Noctalia's wallpaper_changed hook: the style follows the new wallpaper, a chosen colour stays
    function follow(wall) {
        if (!wall) return
        Live.follow(wall)
        follower.environment = { WALL: wall }
        follower.running = true
    }
    Process {
        id: follower
        command: ["sh", "-c", `S="\${XDG_CONFIG_HOME:-$HOME/.config}/furry-rice"
            [ "$(cat "$S/last-wallpaper" 2>/dev/null)" = "$WALL" ] && exit 0     # Noctalia start / reload: same wallpaper
            mkdir -p "$S"; printf '%s\\n' "$WALL" > "$S/last-wallpaper"
            echo CHANGED`]
        stdout: StdioCollector {
            onStreamFinished: if (text.includes("CHANGED") && !root.custom && root.style !== "wallpaper") root.wallpaperMode(true)
        }
    }

    // one entry for the IPC and the wrapper: "#rrggbb" | pick | wallpaper | apply | follow <path>
    function command(a) {
        if (a === "pick") pick()
        else if (a === "wallpaper" || a === "auto") wallpaperMode(false)
        else if (a === "apply") { if (custom) applyColor(custom, true); else if (style === "wallpaper" || style === "nuclear") wallpaperMode(true) }
        else if (a.startsWith("follow ")) follow(a.slice(7))
        else if (a === "menu" || a === "") Ui.show("color")
        else applyColor(a, false)
    }
}
