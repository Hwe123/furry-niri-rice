pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// ⚔ Terraria v4.0 Boss Guardian & Boss Health Bar state.
// Shared between the floating desktop Boss widget, the bottom Boss Health Bar,
// the Lock Screen guardian, and the Hub.
Singleton {
    id: root

    readonly property string statePath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/furry-rice/terraria-boss"

    readonly property var bosses: [
        {
            id: "eoc", name: "Глаз Ктулху", subtitle: "Eye of Cthulhu",
            quote: "Вы чувствуете, что за вами наблюдает зловещее присутствие...",
            accent: "#ef5350", hpMax: 2800, s1: "boss_eoc_1", s2: "boss_eoc_2", head: "head_eoc"
        },
        {
            id: "slime", name: "Король Слизней", subtitle: "King Slime",
            quote: "Слизни падают с неба!",
            accent: "#29b6f6", hpMax: 2000, s1: "boss_slime_1", s2: "boss_slime_2", head: "head_slime"
        },
        {
            id: "skeletron", name: "Скелетрон", subtitle: "Skeletron",
            quote: "Проклятие Данжа пробудилось в ночи...",
            accent: "#ece5d8", hpMax: 4400, s1: "boss_skeletron_1", s2: "boss_skeletron_2", head: "head_skeletron"
        },
        {
            id: "moonlord", name: "Лунный Лорд", subtitle: "Moon Lord",
            quote: "Неминуемая гибель приближается...",
            accent: "#00e5ff", hpMax: 145000, s1: "boss_moonlord_1", s2: "boss_moonlord_2", head: "head_moonlord"
        },
        {
            id: "queenbee", name: "Королева Пчёл", subtitle: "Queen Bee",
            quote: "Улей в ярости — пчёлы вылетают!",
            accent: "#ffca28", hpMax: 3400, s1: "boss_queenbee_1", s2: "boss_queenbee_2", head: "head_queenbee"
        },
        {
            id: "empress", name: "Императрица Света", subtitle: "Empress of Light",
            quote: "Призматическое сияние ослепляет небо!",
            accent: "#ea80fc", hpMax: 70000, s1: "boss_empress_1", s2: "boss_empress_2", head: "head_empress"
        },
        {
            id: "wof", name: "Стена Плоти", subtitle: "Wall of Flesh",
            quote: "Древние духи света и тьмы освобождены!",
            accent: "#e53935", hpMax: 8000, s1: "boss_wof_1", s2: "boss_wof_2", head: "head_wof"
        }
    ]

    property int bossIndex: 0
    readonly property var boss: bosses[bossIndex] || bosses[0]

    // Interactive click-to-attack state (deals Terraria crit damage to the Boss HP Bar!)
    property real bonusDamage: 0        // 0..0.65 temporary damage from clicking the boss
    property bool hitFlash: false
    property int lastHitDmg: 0
    property int hitSeq: 0

    // High CPU or GPU load wakes Phase 2 enraged sprite automatically!
    readonly property real sysLoad: Math.min(1, ((Sysmon.now.cpu_usage || 0) * 0.65 + (Sysmon.now.gpu_usage || 0) * 0.35) / 100)
    readonly property bool enraged: hitFlash || (Sysmon.now.cpu_usage || 0) >= 62 || (Sysmon.now.gpu_usage || 0) >= 75

    // Boss HP shown on the Terraria Boss Bar: reacts to system load + click attacks
    readonly property real hpRatio: Math.max(0.05, Math.min(1.0, 1.0 - sysLoad * 0.55 - bonusDamage))
    readonly property int hpCurrent: Math.round(boss.hpMax * hpRatio)

    function setBoss(idOrIdx) {
        let idx = -1
        if (typeof idOrIdx === "number") idx = ((idOrIdx % bosses.length) + bosses.length) % bosses.length
        else idx = bosses.findIndex(b => b.id === String(idOrIdx).toLowerCase())
        if (idx < 0) return
        bossIndex = idx
        bonusDamage = 0
        saveFile.setText(bosses[idx].id + "\n")
    }
    function nextBoss() { setBoss(bossIndex + 1) }
    function prevBoss() { setBoss(bossIndex - 1) }

    function hitBoss() {
        const crit = Math.random() < 0.35
        const base = Math.max(42, Math.round(boss.hpMax * (crit ? 0.08 : 0.045)))
        lastHitDmg = base + Math.floor(Math.random() * Math.max(12, Math.round(base * 0.25)))
        bonusDamage = bonusDamage >= 0.58 ? 0 : Math.min(0.62, bonusDamage + 0.09)
        hitFlash = true
        hitSeq++
        flashTimer.restart()
        regenTimer.restart()
    }

    Timer { id: flashTimer; interval: 420; onTriggered: root.hitFlash = false }
    Timer {
        id: regenTimer
        interval: 2600
        repeat: true
        onTriggered: {
            root.bonusDamage = Math.max(0, root.bonusDamage - 0.06)
            if (root.bonusDamage <= 0) stop()
        }
    }

    FileView {
        id: saveFile
        path: root.statePath
        printErrors: false
        onLoaded: {
            const id = text().trim()
            const idx = root.bosses.findIndex(b => b.id === id)
            if (idx >= 0) root.bossIndex = idx
        }
    }
}
