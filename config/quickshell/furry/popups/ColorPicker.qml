import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui

// 🐾 🎨 the system colour: presets, any colour (hue / saturation / lightness or #hex), the eyedropper,
// or back to colours from the wallpaper. Open: Mod+Ctrl+P, 🐾 Hub → Цвет системы.
Popup {
    id: cp
    name: "color"
    cardWidth: 640
    cardHeight: 520
    focusItem: hexInput

    property real hue: 0.95
    property real sat: 0.85
    property real lig: 0.5
    readonly property string chosen: Colors.hls(hue, lig, sat)

    function load(c) {
        const v = Colors.toHls(Qt.color(c))
        hue = v[0]; lig = v[1]; sat = v[2]
    }
    onOpened: { load(Colors.custom || Theme.primary); hexInput.text = chosen }

    component Swatch: Rectangle {
        id: sw
        property string c: "#000"
        property string tip: ""
        property bool sel: false
        signal picked(string c)
        width: 50; height: 50; radius: 25
        color: c
        border.width: sel ? 3 : 1
        border.color: sel ? Theme.text : Theme.alpha("#ffffff", 0.25)
        scale: ma.containsMouse ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sw.picked(sw.c) }
    }

    component Track: Item {
        id: tr
        property real value: 0
        property color knob: "white"
        property alias stops: grad.stops
        signal moved(real v)
        Layout.fillWidth: true
        implicitHeight: 26
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            border.width: 1; border.color: Theme.alpha("#ffffff", 0.2)
            gradient: Gradient { id: grad; orientation: Gradient.Horizontal }
        }
        Rectangle {
            x: tr.value * (tr.width - width); y: -3
            width: 32; height: 32; radius: 16
            color: tr.knob
            border.width: 3; border.color: "white"
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function set(mx) { tr.moved(Math.max(0, Math.min(1, mx / width))) }
            onPressed: m => set(m.x)
            onPositionChanged: m => set(m.x)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            IconText { icon: "palette"; text: "Цвет системы"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.px(22); weight: Font.Bold } }
            Item { Layout.fillWidth: true }
            Text {
                text: Colors.custom ? "сейчас: " + Colors.custom : "сейчас: из обоев"
                color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(12) }
            }
        }

        // presets
        Flow {
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: Colors.presets
                Swatch {
                    required property var modelData
                    c: modelData[2]; tip: modelData[1]
                    sel: cp.chosen === Colors.parse(modelData[2])
                    onPicked: c => { cp.load(c); hexInput.text = cp.chosen }
                }
            }
        }
        IconText {
            Layout.fillWidth: true
            readonly property var preset: Colors.presets.find(x => x[2] === cp.chosen) || null
            icon: preset ? preset[0] : "palette"
            text: preset ? preset[1] : "свой цвет"
            color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.px(12) }
        }

        // any colour
        Track {
            knob: cp.chosen
            value: cp.hue
            onMoved: v => { cp.hue = v; hexInput.text = cp.chosen }
            stops: [
                GradientStop { position: 0.0; color: "#ff0000" }, GradientStop { position: 0.17; color: "#ffff00" },
                GradientStop { position: 0.33; color: "#00ff00" }, GradientStop { position: 0.5; color: "#00ffff" },
                GradientStop { position: 0.67; color: "#0000ff" }, GradientStop { position: 0.83; color: "#ff00ff" },
                GradientStop { position: 1.0; color: "#ff0000" }
            ]
        }
        Track {
            knob: cp.chosen
            value: cp.sat
            onMoved: v => { cp.sat = v; hexInput.text = cp.chosen }
            stops: [GradientStop { position: 0; color: Colors.hls(cp.hue, cp.lig, 0) }, GradientStop { position: 1; color: Colors.hls(cp.hue, cp.lig, 1) }]
        }
        Track {
            knob: cp.chosen
            value: cp.lig
            onMoved: v => { cp.lig = v; hexInput.text = cp.chosen }
            stops: [GradientStop { position: 0; color: "#000000" }, GradientStop { position: 0.5; color: Colors.hls(cp.hue, 0.5, cp.sat) }, GradientStop { position: 1; color: "#ffffff" }]
        }

        // preview + #hex
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Rectangle {
                Layout.preferredWidth: 150; Layout.preferredHeight: 64
                radius: 18
                color: Colors.build(cp.chosen).dark.surface
                border.width: 2; border.color: Colors.build(cp.chosen).dark.primary
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Repeater {
                        model: { const d = Colors.build(cp.chosen).dark; return [d.primary, d.secondary, d.tertiary, d.on_surface] }
                        Rectangle { required property string modelData; width: 24; height: 24; radius: 12; color: modelData }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 48
                radius: 24
                color: Theme.alpha(Theme.surfaceHigh, 0.85)
                border.width: 1; border.color: hexInput.activeFocus ? Theme.primary : Theme.outline
                TextInput {
                    id: hexInput
                    anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text; selectionColor: Theme.primary; selectedTextColor: Theme.textOnPrimary
                    font { family: Theme.font; pixelSize: Theme.px(16); weight: Font.Bold }
                    maximumLength: 7
                    onTextEdited: { const c = Colors.parse(text); if (c) cp.load(c) }
                    Keys.onReturnPressed: { Colors.applyColor(cp.chosen, false); Ui.close() }
                    Keys.onEscapePressed: Ui.close()
                }
            }
        }

        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Pill { icon: "eyedropper"; text: "Пипетка"; onClicked: Colors.pick() }
            Pill { icon: "picture"; text: "Из обоев"; onClicked: { Colors.wallpaperMode(false); Ui.close() } }
            Item { Layout.fillWidth: true }
            Pill { text: "Применить " + cp.chosen; accent: true; onClicked: { Colors.applyColor(cp.chosen, false); Ui.close() } }
        }
    }
}
