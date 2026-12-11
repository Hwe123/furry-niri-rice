pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// 🐾 ⌨ live Niri keybinds parser (reads cfg/keybinds.kdl + cfg/user.kdl natively in QML).
// Merges user overrides, translates built-in Niri actions to Russian, and groups into categories.
Singleton {
    id: root

    readonly property string niriCfg: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri/cfg"
    property var items: []          // [{ key, keys: [...], title, action, cat, catLabel, custom }]
    readonly property int count: items.length

    readonly property var categories: [
        { id: "all",        icon: "keyboard", label: "Все" },
        { id: "rice",       icon: "paw", label: "Райс" },
        { id: "apps",       icon: "grid", label: "Приложения" },
        { id: "shots",      icon: "camera", label: "Скриншоты" },
        { id: "windows",    icon: "window", label: "Окна" },
        { id: "workspaces", icon: "monitor", label: "Столы" },
        { id: "media",      icon: "harp", label: "Медиа" },
        { id: "custom",     icon: "fallen_star", label: "Мои" }
    ]

    readonly property var catLabels: ({
        rice: "Райс", apps: "Приложения", shots: "Скриншоты",
        windows: "Окна", workspaces: "Столы", media: "Медиа", custom: "Мои"
    })

    FileView {
        id: baseFile
        path: root.niriCfg + "/keybinds.kdl"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.rebuild()
    }

    FileView {
        id: userFile
        path: root.niriCfg + "/user.kdl"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.rebuild()
    }

    function refresh() {
        baseFile.reload()
        userFile.reload()
        rebuild()
    }

    function describeAction(act) {
        const a = act.trim().replace(/;$/, "").trim()
        const exact = {
            "show-hotkey-overlay": "Шпаргалка горячих клавиш Niri",
            "close-window": "Закрыть активное окно",
            "focus-column-left": "Фокус на колонку влево",
            "focus-column-right": "Фокус на колонку вправо",
            "focus-window-up": "Фокус на окно вверх",
            "focus-window-down": "Фокус на окно вниз",
            "focus-window-or-workspace-up": "Фокус вверх (окно / стол)",
            "focus-window-or-workspace-down": "Фокус вниз (окно / стол)",
            "move-column-left": "Передвинуть колонку влево",
            "move-column-right": "Передвинуть колонку вправо",
            "move-window-up": "Передвинуть окно вверх",
            "move-window-down": "Передвинуть окно вниз",
            "focus-column-first": "К первой колонке",
            "focus-column-last": "К последней колонке",
            "move-column-to-first": "Колонку в самое начало",
            "move-column-to-last": "Колонку в самый конец",
            "focus-monitor-left": "Фокус на левый монитор",
            "focus-monitor-right": "Фокус на правый монитор",
            "focus-monitor-up": "Фокус на верхний монитор",
            "focus-monitor-down": "Фокус на нижний монитор",
            "move-column-to-monitor-left": "Перенести колонку на левый монитор",
            "move-column-to-monitor-right": "Перенести колонку на правый монитор",
            "move-column-to-monitor-up": "Перенести колонку на верхний монитор",
            "move-column-to-monitor-down": "Перенести колонку на нижний монитор",
            "consume-or-expel-window-left": "Объединить / вынести окно влево",
            "consume-or-expel-window-right": "Объединить / вынести окно вправо",
            "consume-window-into-column": "Поместить окно в колонку",
            "expel-window-from-column": "Вынести окно из колонки",
            "switch-preset-column-width": "Переключить ширину колонки",
            "switch-preset-column-width-back": "Предыдущая ширина колонки",
            "switch-preset-window-height": "Переключить высоту окна",
            "reset-window-height": "Сбросить высоту окна",
            "expand-column-to-available-width": "Растянуть колонку на свободное место",
            "center-column": "Центрировать колонку",
            "center-visible-columns": "Центрировать видимые колонки",
            "maximize-column": "Развернуть колонку по ширине",
            "fullscreen-window": "Полноэкранный режим окна",
            "toggle-window-floating": "Плавающее окно вкл/выкл",
            "switch-focus-between-floating-and-tiling": "Переключить фокус: плавающие ↔ тайлинг",
            "toggle-column-tabbed-display": "Вкладки в колонке вкл/выкл",
            "toggle-overview": "Обзор всех окон и столов",
            "focus-workspace-down": "Следующий рабочий стол",
            "focus-workspace-up": "Предыдущий рабочий стол",
            "move-column-to-workspace-down": "Перенести колонку на стол ниже",
            "move-column-to-workspace-up": "Перенести колонку на стол выше",
            "move-workspace-down": "Сдвинуть рабочий стол вниз",
            "move-workspace-up": "Сдвинуть рабочий стол вверх",
            "screenshot": "Скриншот области (Niri)",
            "screenshot-screen": "Скриншот всего экрана",
            "screenshot-window": "Скриншот активного окна",
            "power-off-monitors": "Погасить мониторы",
            "quit": "Выйти из Niri"
        }
        if (exact[a]) return exact[a]
        if (a.startsWith("set-column-width")) return "Изменить ширину колонки (" + a.replace("set-column-width", "").replace(/"/g, "").trim() + ")"
        if (a.startsWith("set-window-height")) return "Изменить высоту окна (" + a.replace("set-window-height", "").replace(/"/g, "").trim() + ")"
        if (a.startsWith("focus-workspace ")) return "Перейти на рабочий стол " + a.split(/\s+/)[1]
        if (a.startsWith("move-column-to-workspace ")) return "Перенести колонку на стол " + a.split(/\s+/)[1]
        if (a.includes("volume up")) return "Увеличить громкость"
        if (a.includes("volume down")) return "Уменьшить громкость"
        if (a.includes("volume mute")) return "Выключить / включить звук"
        if (a.includes("volume mic")) return "Выключить / включить микрофон"
        if (a.includes("media next")) return "Следующий трек"
        if (a.includes("media previous")) return "Предыдущий трек"
        if (a.includes("media toggle")) return "Пауза / воспроизведение"
        if (a.includes("media pause")) return "Пауза медиа"
        if (a.includes("media stop")) return "Стоп медиа"
        if (a.includes("brightness up")) return "Увеличить яркость экрана"
        if (a.includes("brightness down")) return "Уменьшить яркость экрана"
        if (a.includes("kbd_backlight") && a.includes("+")) return "Яркость клавиатуры +"
        if (a.includes("kbd_backlight") && a.includes("-")) return "Яркость клавиатуры −"
        return a
    }

    function classify(section, key, title, action, isUser) {
        const hay = (section + " " + key + " " + title + " " + action).toLowerCase()
        if (hay.includes("screenshot") || hay.includes("скриншот") || hay.includes("record") || hay.includes("copy-image") || key.includes("Print")) return "shots"
        if (key.startsWith("XF86") || hay.includes("volume") || hay.includes("brightness") || hay.includes("media")) return "media"
        if (hay.includes("workspace") || hay.includes("monitor") || hay.includes("стол") || hay.includes("монитор")) return "workspaces"
        if (hay.includes("furry") || hay.includes("noctalia") || hay.includes("райс") || hay.includes("обои") || hay.includes("виджет")
            || hay.includes("центр управления") || hay.includes("лаунчер") || hay.includes("буфер") || hay.includes("голос")
            || hay.includes("погода") || hay.includes("wi-fi") || hay.includes("цвет") || hay.includes("язык")
            || hay.includes("игровой") || hay.includes("режим") || hay.includes("блокировк") || hay.includes("питани")) return "rice"
        if (hay.includes("spawn") || hay.includes("терминал") || hay.includes("браузер") || hay.includes("файл")
            || hay.includes("загрузчик") || hay.includes("btop") || hay.includes("sober") || hay.includes("roblox")
            || hay.includes("проверка")) return "apps"
        return isUser ? "custom" : "windows"
    }

    function parseKdl(txt, isUser) {
        const out = []
        if (!txt) return out
        let inBinds = false, depth = 0, section = ""
        for (const raw of txt.split("\n")) {
            const line = raw.trim()
            if (!line) continue
            if (line.startsWith("//")) {
                const sm = line.match(/───\s*(.+?)\s*───/)
                if (sm) section = sm[1]
                continue
            }
            if (!inBinds) {
                if (/^binds\s*\{/.test(line)) { inBinds = true; depth = 1 }
                continue
            }
            // track braces
            const opens = (line.match(/\{/g) || []).length
            const closes = (line.match(/\}/g) || []).length
            if (depth === 1 && line === "}") { inBinds = false; depth = 0; continue }
            if (depth === 1) {
                const bm = line.match(/^([A-Za-z0-9_+]+)\s+(.*?)\{\s*(.+?)\s*\}/)
                if (bm) {
                    const key = bm[1]
                    const attrs = bm[2]
                    const action = bm[3]
                    const tm = attrs.match(/hotkey-overlay-title="([^"]+)"/)
                    const rawTitle = tm ? tm[1] : describeAction(action)
                    const cleanTitle = Theme.paw(rawTitle)
                    const cat = classify(section, key, cleanTitle, action, isUser)
                    out.push({
                        key: key,
                        keys: key.split("+"),
                        title: cleanTitle,
                        action: action,
                        cat: cat,
                        catLabel: catLabels[cat] || "Окна",
                        custom: isUser
                    })
                }
            }
            depth += opens - closes
            if (depth <= 0) { inBinds = false; depth = 0 }
        }
        return out
    }

    function rebuild() {
        const base = parseKdl(baseFile.text(), false)
        const user = parseKdl(userFile.text(), true)

        // merge: user.kdl overrides same key from keybinds.kdl
        const byKey = {}
        const order = []
        for (const it of base) {
            if (!byKey[it.key]) order.push(it.key)
            byKey[it.key] = it
        }
        for (const it of user) {
            if (!byKey[it.key]) order.push(it.key)
            byKey[it.key] = it
        }

        // Collapse repetitive workspace digit binds (Mod+1..9, Mod+Shift+1..9, Mod+Ctrl+1..9) into clean range rows
        const grouped = []
        const collapsed = {}
        for (const k of order) {
            const it = byKey[k]
            const dm = k.match(/^(Mod|Mod\+Shift|Mod\+Ctrl)\+([1-9])$/)
            if (dm) {
                const pref = dm[1]
                if (collapsed[pref]) continue
                collapsed[pref] = true
                const rangeKey = pref + "+1..9"
                const title = pref === "Mod" ? "Перейти на рабочий стол 1–9"
                            : "Перенести окно / колонку на стол 1–9"
                grouped.push({
                    key: rangeKey,
                    keys: rangeKey.split("+"),
                    title: title,
                    action: it.action,
                    cat: "workspaces",
                    catLabel: "Столы",
                    custom: it.custom
                })
                continue
            }
            grouped.push(it)
        }
        root.items = grouped
    }
}
