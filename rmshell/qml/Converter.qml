import QtQuick
Item {
    id: cv
    property int cat: 0
    property int from: root.imperial ? 5 : 0
    readonly property var cats: [
        ["Length", [["mm", 0.001], ["cm", 0.01], ["m", 1], ["km", 1000], ["in", 0.0254], ["ft", 0.3048], ["yd", 0.9144], ["mi", 1609.344]]],
        ["Weight", [["g", 1], ["kg", 1000], ["t", 1e6], ["oz", 28.349523125], ["lb", 453.59237], ["st", 6350.29318]]],
        ["Temp", [["°C", 0], ["°F", 0], ["K", 0]]],
        ["Volume", [["ml", 0.001], ["l", 1], ["cup", 0.2365882365], ["fl oz", 0.0295735296], ["pint", 0.473176473], ["gal", 3.785411784]]],
        ["Speed", [["km/h", 1 / 3.6], ["m/s", 1], ["mph", 0.44704], ["knot", 0.514444]]]]
    // t: "Length"  // t: "Weight"  // t: "Temp"  // t: "Volume"  // t: "Speed"  // t: "cup"  // t: "fl oz"  // t: "pint"  // t: "gal"  // t: "knot"
    readonly property var units: cats[cat][1]
    readonly property real input: pad.value === "" || pad.value === "." ? 0 : parseFloat(pad.value)
    function convert(v, a, b) {
        if (cats[cat][0] === "Temp") {
            var c = a === 0 ? v : a === 1 ? (v - 32) * 5 / 9 : v - 273.15
            return b === 0 ? c : b === 1 ? c * 9 / 5 + 32 : c + 273.15
        }
        if (!units[a] || !units[b]) return NaN          // the category just changed: the unit indexes catch up next
        return v * units[a][1] / units[b][1]
    }
    function nice(x) { if (!isFinite(x)) return "–"; var a = Math.abs(x); return a !== 0 && (a < 0.001 || a >= 1e9) ? x.toExponential(3) : String(parseFloat(x.toPrecision(7))) }
    AppHeader { id: hd; title: root.t("Converter") }
    Row {
        id: catRow; anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 10
        Repeater { model: cv.cats
            Btn { width: (858 - 40) / 5; height: 80; size: 24; label: root.t(modelData[0]); filled: cv.cat === index
                  onClicked: { cv.cat = index; cv.from = root.imperial ? [5, 4, 1, 5, 2][index] : 0 } } }
    }
    Flow {
        id: unitRow; anchors.top: catRow.bottom; anchors.topMargin: 14; width: 858; spacing: 10
        Repeater { model: cv.units
            Btn { width: 98; height: 70; size: 22; label: root.t(modelData[0]); filled: cv.from === index; onClicked: cv.from = index } }
    }
    Rectangle {
        id: display; anchors.top: unitRow.bottom; anchors.topMargin: 18; width: 858; height: 130; radius: 14; border.width: 3
        Serif { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 24
                text: (pad.value || "0") + " " + root.t((cv.units[cv.from] || [""])[0]); font.pixelSize: root.fs(80); font.weight: Font.DemiBold }
    }
    Column {
        id: results; anchors.top: display.bottom; anchors.topMargin: 14
        Repeater { model: cv.units
            Item { width: 858; height: 56; visible: index !== cv.from
                   Rectangle { width: parent.width; height: 1; color: "#ddd" }
                   Serif { anchors.verticalCenter: parent.verticalCenter; text: cv.nice(cv.convert(cv.input, cv.from, index)); font.pixelSize: root.fs(38) }
                   Caps { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.t(modelData[0]).toUpperCase(); color: "#777" } } }
    }
    NumPad { id: pad; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; keyW: 270; keyH: 84 }
}
