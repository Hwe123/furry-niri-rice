pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 weather from Open-Meteo (no key). The city comes from ~/.config/noctalia/config.toml [location] address,
// chosen in the "weather" popup (WeatherPanel); °C / °F from [weather] unit. Refreshes every 20 minutes while the widget is on.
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

    // ── changing the city / units: edits [location] / [weather] of config.toml (Noctalia reads it too) ──
    readonly property string recentFile: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/furry-rice/cities"
    property var recent: []
    FileView {
        id: recentView
        path: root.recentFile
        printErrors: false
        onLoaded: root.recent = text().split("\n").map(s => s.trim()).filter(s => s)
    }

    function setKeys(section, values) {
        // Strip any duplicate occurrences of [section] first so Noctalia TOML never fails with duplicate table errors
        const rawLines = conf.text().split("\n")
        const lines = []
        let seenSection = false, skippingDup = false
        for (let i = 0; i < rawLines.length; i++) {
            const h = rawLines[i].match(/^\s*\[([^\]]+)\]/)
            if (h && !rawLines[i].trim().startsWith("[[")) {
                if (h[1].trim() === section) {
                    if (seenSection) { skippingDup = true; continue }
                    seenSection = true; skippingDup = false
                } else {
                    skippingDup = false
                }
            }
            if (!skippingDup) lines.push(rawLines[i])
        }
        let start = -1, end = lines.length
        for (let i = 0; i < lines.length; i++) {
            const h = lines[i].match(/^\s*\[([^\]]+)\]/)
            if (!h) continue
            if (start >= 0) { end = i; break }
            if (h[1].trim() === section) start = i
        }
        if (start < 0) {
            while (lines.length && lines[lines.length - 1].trim() === "") lines.pop()
            lines.push("", "[" + section + "]")
            start = lines.length - 1; end = lines.length
        }
        for (const k in values) {
            const v = values[k], line = k + " = " + (typeof v === "string" ? JSON.stringify(v) : String(v))
            let done = false
            for (let i = start + 1; i < end; i++) {
                if (new RegExp("^\\s*" + k + "\\s*=").test(lines[i])) { lines[i] = line; done = true; break }
            }
            if (!done) { lines.splice(start + 1, 0, line); end++ }
        }
        conf.setText(lines.join("\n") + (lines[lines.length - 1] === "" ? "" : "\n"))
        Quickshell.execDetached(["sh", "-c", "\"$HOME/.local/bin/furry-rice-rs\" toml-fix >/dev/null 2>&1; pgrep -x noctalia >/dev/null && noctalia msg config-reload"])
    }
    // the exact place picked from the suggestions: "name<TAB>lat<TAB>lon", so a same-named town elsewhere never wins
    property string placeText: ""
    readonly property string coords: {   // "lat,lon" for `city`, or "" (look the name up)
        const f = placeText.trim().split("\t")
        return f.length === 3 && f[0] === city ? f[1] + "," + f[2] : ""
    }
    FileView {
        id: placeView
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/furry-rice/weather-place"
        printErrors: false
        blockLoading: true
        onLoaded: root.placeText = text()
    }
    function setCity(name, lat, lon) {
        name = name.trim()
        if (!name) return
        const exact = lat !== undefined && lon !== undefined && lat !== null && lon !== null
        placeText = exact ? name + "\t" + lat + "\t" + lon : ""
        placeView.setText(placeText + "\n")
        setKeys("location", { address: name, auto_locate: false })
        recent = [name].concat(recent.filter(c => c.toLowerCase() !== name.toLowerCase())).slice(0, 8)
        recentView.setText(recent.join("\n") + "\n")
        city = name; autoLocate = false; ok = false; place = name; error = ""
        refresh()
    }
    function setAuto() {
        setKeys("location", { address: "", auto_locate: true })
        placeText = ""
        city = ""; autoLocate = true; ok = false
        refresh()
    }
    function setImperial(on) {
        setKeys("weather", { unit: on ? "imperial" : "metric" })
        imperial = on
        refresh()
    }

    // city suggestions while typing (Open-Meteo geocoding, Russian names)
    property var found: []
    property bool searching: false
    function search(q) {
        q = q.trim()
        if (q.length < 2) { found = []; return }
        searchProc.query = q
        searchDelay.restart()
    }
    Timer { id: searchDelay; interval: 350; onTriggered: { root.searching = true; searchProc.running = false; searchProc.running = true } }
    Process {
        id: searchProc
        property string query: ""
        environment: ({ Q: query })
        command: ["sh", "-c", "curl -fsS -m 10 \"https://geocoding-api.open-meteo.com/v1/search?count=6&language=ru&name=$(printf %s \"$Q\" | jq -sRr @uri)\" | jq -c '[.results[]? | {name, country: (.country // \"\"), admin: (.admin1 // \"\"), lat: .latitude, lon: .longitude}]'"]
        stdout: SplitParser { onRead: l => { try { root.found = JSON.parse(l) } catch (e) { root.found = [] } } }
        onExited: root.searching = false
    }

    property bool again: false
    function refresh() {
        if (!(Desk.wantWeather || Ui.open === "weather") || !hasPlace) return
        busy = true
        if (fetch.running) { again = true; return }      // a new city while the old one still loads: load again right after
        fetch.running = true
    }

    Timer { interval: 20 * 60 * 1000; repeat: true; running: Desk.wantWeather; onTriggered: root.refresh() }
    Connections { target: Desk; function onWantWeatherChanged() { if (Desk.wantWeather && !root.ok) root.refresh() } }

    // geocode the city (or ask ipapi for it), then the forecast; prints PLACE=… and the forecast JSON
    Process {
        id: fetch
        environment: ({ CITY: root.city, COORDS: root.coords, AUTO: root.autoLocate ? "1" : "", UNIT: root.imperial ? "fahrenheit" : "celsius" })
        command: ["sh", "-c", `
            enc() { printf %s "$1" | jq -sRr @uri; }
            if [ -n "$COORDS" ]; then
                lat=\${COORDS%,*}; lon=\${COORDS#*,}; name=$CITY
            elif [ -n "$CITY" ]; then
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
            if (root.again) { root.again = false; fetch.running = true; return }
            root.busy = false
            if (code === 3) root.error = "Город не найден"
            else if (code !== 0) root.error = "Нет связи с сервером погоды"
        }
    }

    // WMO weather codes -> Nerd Font icon and Russian text
    function icon(c, isDay) {
        if (c === 0) return isDay ? "sun" : "moon"
        if (c <= 2) return isDay ? "partly_cloudy" : "partly_night"
        if (c === 3) return "cloud"
        if (c <= 48) return "fog"
        if (c <= 57) return "rain"
        if (c <= 67 || (c >= 80 && c <= 82)) return "pour"
        if (c <= 77 || c === 85 || c === 86) return "snow"
        return "storm"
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
