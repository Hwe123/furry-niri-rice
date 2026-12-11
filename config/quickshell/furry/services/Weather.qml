pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 weather from Open-Meteo (no key). The city comes from ~/.config/noctalia/config.toml [location] address,
// set with furry-niri-weather; °C / °F from [weather] unit. Refreshes every 20 minutes while the widget is on.
Singleton {
    id: root

    readonly property string cfg: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/noctalia/config.toml"
    property string city: ""
    property bool autoLocate: false
    property bool imperial: false
    property string place: ""
    property bool ok: false
    property bool busy: false
    property string error: ""
    property real temp: 0
    property real feels: 0
    property int code: 0
    property bool day: true
    property real wind: 0
    property int humidity: 0
    property var days: []      // [{ date, code, max, min }]
    readonly property bool hasPlace: city !== "" || autoLocate

    FileView {
        id: conf
        path: root.cfg
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
        onLoaded: {
            const t = text()
            const sect = n => {
                let on = false, out = ""
                for (const l of t.split("\n")) {
                    const h = l.match(/^\s*\[([^\]]+)\]/)
                    if (h) { on = h[1].trim() === n; continue }
                    if (on) out += l.trim() + "\n"
                }
                return out
            }
            const loc = sect("location"), w = sect("weather")
            const c = (loc.match(/^address\s*=\s*"([^"]*)"/m) || [0, ""])[1]
            const a = /^auto_locate\s*=\s*true/m.test(loc)
            const im = /^unit\s*=\s*"imperial"/m.test(w)
            const changed = c !== root.city || a !== root.autoLocate || im !== root.imperial
            root.city = c; root.autoLocate = a; root.imperial = im
            if (changed) root.refresh()
        }
    }

    function refresh() {
        if (!Desk.wantWeather || !hasPlace || fetch.running) return
        busy = true
        fetch.running = true
    }

    Timer { interval: 20 * 60 * 1000; repeat: true; running: Desk.wantWeather; onTriggered: root.refresh() }
    Connections { target: Desk; function onWantWeatherChanged() { if (Desk.wantWeather && !root.ok) root.refresh() } }

    // geocode the city (or ask ipapi for it), then the forecast; prints PLACE=… and the forecast JSON
    Process {
        id: fetch
        environment: ({ CITY: root.city, AUTO: root.autoLocate ? "1" : "", UNIT: root.imperial ? "fahrenheit" : "celsius" })
        command: ["sh", "-c", `
            enc() { printf %s "$1" | jq -sRr @uri; }
            if [ -n "$CITY" ]; then
                g=$(curl -fsS -m 15 "https://geocoding-api.open-meteo.com/v1/search?count=1&language=ru&name=$(enc "$CITY")") || exit 2
                lat=$(printf %s "$g" | jq -r '.results[0].latitude // empty'); lon=$(printf %s "$g" | jq -r '.results[0].longitude // empty')
                name=$(printf %s "$g" | jq -r '.results[0].name // empty')
            else
                g=$(curl -fsS -m 15 "https://ipapi.co/json/") || exit 2
                lat=$(printf %s "$g" | jq -r '.latitude // empty'); lon=$(printf %s "$g" | jq -r '.longitude // empty'); name=$(printf %s "$g" | jq -r '.city // empty')
            fi
            [ -n "$lat" ] || exit 3
            echo "PLACE=$name"
            curl -fsS -m 15 "https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=6&temperature_unit=$UNIT" | tr -d '\\n' || exit 2
            echo
        `]
        stdout: SplitParser {
            onRead: l => {
                if (l.startsWith("PLACE=")) { root.place = l.slice(6); return }
                try {
                    const j = JSON.parse(l), c = j.current, d = j.daily
                    root.temp = c.temperature_2m; root.feels = c.apparent_temperature
                    root.code = c.weather_code; root.day = c.is_day === 1
                    root.wind = c.wind_speed_10m; root.humidity = c.relative_humidity_2m
                    root.days = d.time.map((t, i) => ({ date: t, code: d.weather_code[i], max: d.temperature_2m_max[i], min: d.temperature_2m_min[i] }))
                    root.ok = true; root.error = ""
                } catch (e) {}
            }
        }
        onExited: code => {
            root.busy = false
            if (code === 3) root.error = "Город не найден"
            else if (code !== 0) root.error = "Нет связи с сервером погоды"
        }
    }

    // WMO weather codes -> Nerd Font icon and Russian text
    function icon(c, isDay) {
        if (c === 0) return isDay ? "󰖙" : "󰖔"
        if (c <= 2) return isDay ? "󰖕" : "󰼱"
        if (c === 3) return "󰖐"
        if (c <= 48) return "󰖑"
        if (c <= 57) return "󰖗"
        if (c <= 67 || (c >= 80 && c <= 82)) return "󰖖"
        if (c <= 77 || c === 85 || c === 86) return "󰖘"
        return "󰖓"
    }
    function describe(c) {
        if (c === 0) return "Ясно"
        if (c <= 2) return "Малооблачно"
        if (c === 3) return "Пасмурно"
        if (c <= 48) return "Туман"
        if (c <= 57) return "Морось"
        if (c <= 67) return "Дождь"
        if (c <= 77) return "Снег"
        if (c <= 82) return "Ливень"
        if (c <= 86) return "Снегопад"
        return "Гроза"
    }
}
