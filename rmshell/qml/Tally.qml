import QtQuick
Item {
    id: tl
    // t: "Counter"  // t: "Coffee"  // t: "Water"  // t: "Push-ups"  // t: "Pages"  // t: "Laps"  // t: "Score"  // t: "People"
    readonly property var names: ["Counter", "Coffee", "Water", "Push-ups", "Pages", "Laps", "Score", "People"]
    ListModel { id: counters; ListElement { nm: 0; cnt: 0 } ListElement { nm: 1; cnt: 0 } ListElement { nm: 2; cnt: 0 } }
    function save() {
        var a = []
        for (var i = 0; i < 3; i++) a.push({ name: counters.get(i).nm, n: counters.get(i).cnt })
        sys.writeData("tally", JSON.stringify(a))
    }
    function setName(i, v) { counters.setProperty(i, "nm", v); save() }
    function setCount(i, v) { counters.setProperty(i, "cnt", v); save() }
    Component.onCompleted: { try { var c = JSON.parse(sys.readData("tally") || "null")
        if (c && c.length === 3) for (var i = 0; i < 3; i++) { counters.setProperty(i, "nm", c[i].name); counters.setProperty(i, "cnt", c[i].n) } } catch (e) {} }
    AppHeader { id: hd; title: root.t("Tally") }
    Column {
        anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 20
        Repeater {
            model: counters
            Rectangle {
                width: 858; height: 470; radius: 20; border.width: 4
                Caps { x: 28; y: 24; text: root.t(tl.names[nm]).toUpperCase() + "  ›"; font.pixelSize: root.fs(22)
                       MouseArea { anchors.fill: parent; anchors.margins: -16; onClicked: tl.setName(index, (nm + 1) % tl.names.length) } }
                Caps { anchors.right: parent.right; anchors.rightMargin: 28; y: 24; text: root.t("HOLD TO RESET"); color: "#555"; font.pixelSize: root.fs(22)
                       MouseArea { anchors.fill: parent; anchors.margins: -16; pressAndHoldInterval: 700; onPressAndHold: tl.setCount(index, 0) } }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -20; text: cnt
                       font.family: root.serif; font.pixelSize: root.fs(230); font.weight: Font.DemiBold }
                Row {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 20
                    Btn { width: 250; label: "−1"; size: 40; onClicked: tl.setCount(index, Math.max(0, cnt - 1)) }
                    Btn { width: 520; label: "+1"; size: 40; filled: true; color: root.green; border.color: root.green; onClicked: tl.setCount(index, cnt + 1) }
                }
            }
        }
    }
}
