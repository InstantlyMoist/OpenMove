import QtQuick
import "LightsOut.js" as G
Item {
    id: lo
    property int level: 1
    property int reached: 1
    property var b: []
    property var start: []
    property int par: 3
    property int moves: 0
    readonly property bool solved: b.length === 25 && G.solved(b)
    function save() { sys.writeData("lightsout", JSON.stringify({ level: level, reached: reached })) }
    function newPuzzle() { var p = G.generate(level); b = p.b; start = p.b; par = p.par; moves = 0 }
    function restart() { b = start; moves = 0 }
    function setLevel(l) { level = l; save(); newPuzzle() }
    function tap(i) {
        if (solved) return
        b = G.press(b, i); moves++
        if (solved && level >= reached) { reached = level + 1; save() }
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("lightsout") || "{}"); level = o.level || 1; reached = Math.max(o.reached || 1, level) } catch (e) {}
        newPuzzle()
    }
    AppHeader { id: hd; title: "Lights Out"; note: "LEVEL " + lo.level + " · " + lo.moves + " MOVES · PAR " + lo.par }
    Rectangle {
        id: box; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; height: 858; radius: 20; color: "black"
        Repeater { model: lo.b
            Rectangle {
                readonly property real sz: (858 - 12 - 4 * 10) / 5
                x: 6 + (index % 5) * (sz + 10); y: 6 + Math.floor(index / 5) * (sz + 10); width: sz; height: sz; radius: 16
                color: modelData ? (lo.solved ? "#ffffff" : "#f2c230") : (lo.solved ? "#d6eedc" : "#e4e4e4")
                border.color: modelData ? "black" : "#888"; border.width: modelData ? 5 : 2
                MouseArea { anchors.fill: parent; onClicked: lo.tap(index) } } }
    }
    Serif { id: msg; anchors.top: box.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 50; font.weight: Font.DemiBold
            color: lo.solved ? root.green : "black"
            text: lo.solved ? "Level cleared in " + lo.moves + (lo.moves <= lo.par ? " (par!)" : "") : "Turn every light off" }
    Row { anchors.top: msg.bottom; anchors.topMargin: 36; spacing: 18
        Btn { width: 200; label: "‹ Level"; dim: lo.level <= 1; onClicked: if (lo.level > 1) lo.setLevel(lo.level - 1) }
        Btn { width: 200; label: "Restart"; onClicked: lo.restart() }
        Btn { width: 200; label: "New"; onClicked: lo.newPuzzle() }
        Btn { width: 200; label: "Level ›"; filled: lo.solved; dim: lo.level >= lo.reached; onClicked: if (lo.level < lo.reached) lo.setLevel(lo.level + 1) } }
}
