import QtQuick
Item {
    id: tl
    readonly property var names: ["Counter", "Coffee", "Water", "Push-ups", "Pages", "Laps", "Score", "People"]
    property var counters: [{ name: 0, n: 0 }, { name: 1, n: 0 }, { name: 2, n: 0 }]
    function save() { sys.writeData("tally", JSON.stringify(counters)) }
    function change(i, f) { var c = JSON.parse(JSON.stringify(counters)); f(c[i]); counters = c; save() }
    Component.onCompleted: { try { var c = JSON.parse(sys.readData("tally") || "null"); if (c && c.length === 3) counters = c } catch (e) {} }
    AppHeader { id: hd; title: "Tally" }
    Column {
        anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 20
        Repeater {
            model: tl.counters
            Rectangle {
                width: 858; height: 470; radius: 20; border.width: 4
                Caps { x: 28; y: 24; text: tl.names[modelData.name].toUpperCase() + "  ›"; font.pixelSize: 22
                       MouseArea { anchors.fill: parent; anchors.margins: -16; onClicked: tl.change(index, function(c) { c.name = (c.name + 1) % tl.names.length }) } }
                Caps { anchors.right: parent.right; anchors.rightMargin: 28; y: 24; text: "RESET"; color: "#999"; font.pixelSize: 18
                       MouseArea { anchors.fill: parent; anchors.margins: -16; onClicked: tl.change(index, function(c) { c.n = 0 }) } }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -20; text: modelData.n
                       font.family: "EB Garamond"; font.pixelSize: 230; font.weight: Font.DemiBold }
                Row {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 20
                    Btn { width: 250; label: "−1"; size: 40; onClicked: tl.change(index, function(c) { c.n = Math.max(0, c.n - 1) }) }
                    Btn { width: 520; label: "+1"; size: 40; filled: true; color: root.green; border.color: root.green; onClicked: tl.change(index, function(c) { c.n++ }) }
                }
            }
        }
    }
}
