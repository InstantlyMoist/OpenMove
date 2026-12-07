import QtQuick
import "Merge2048.js" as G
Item {
    id: g
    property var b: []
    property int score: 0
    property int best: 0
    property bool won: false
    property bool keepGoing: false
    readonly property bool over: b.length === 16 && !G.canMove(b)
    function save() { sys.writeData("merge2048", JSON.stringify({ b: b, score: score, best: best, won: won, kg: keepGoing })) }
    function fresh() { b = G.fresh(); score = 0; won = false; keepGoing = false; save() }
    function mv(d) {
        if (over || (won && !keepGoing)) return
        var r = G.move(b, d)
        if (!r.moved) return
        b = G.addTile(r.b); score += r.score
        if (score > best) best = score
        if (!won && r.b.indexOf(2048) >= 0) won = true
        save()
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("merge2048") || "{}")
            if (o.b && o.b.length === 16) { b = o.b; score = o.score || 0; won = !!o.won; keepGoing = !!o.kg }
            best = o.best || 0 } catch (e) {}
        if (b.length !== 16) fresh()
    }
    function tileColor(v) { return v === 0 ? "#e4e4e4" : v === 2 ? "#ffffff" : v === 4 ? "#eeeeee" : v === 8 ? "#fbe8bf" : v === 16 ? "#f6d58a"
        : v === 32 ? "#f7d0d2" : v === 64 ? "#ee9a9e" : v === 128 ? "#cfe0f7" : v === 256 ? "#9fc2ee" : v === 512 ? "#d6eedc" : v === 1024 ? "#9fd8ae" : "#f2c230" }
    AppHeader { id: hd; title: "Merge 2048"; note: g.over ? "NO MOVES LEFT · " + g.score : "SCORE " + g.score + " · BEST " + g.best }
    Rectangle {
        id: box; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 858; radius: 20; color: "black"
        Repeater { model: g.b
            Rectangle {
                readonly property real sz: (858 - 12 - 3 * 10) / 4
                x: 6 + (index % 4) * (sz + 10); y: 6 + Math.floor(index / 4) * (sz + 10); width: sz; height: sz; radius: 14
                color: g.tileColor(modelData)
                Text { anchors.centerIn: parent; visible: modelData > 0; text: modelData; font.family: "EB Garamond"; font.weight: Font.DemiBold
                       font.pixelSize: modelData < 100 ? 120 : modelData < 1000 ? 96 : modelData < 10000 ? 76 : 60; color: modelData >= 64 && modelData < 128 ? "#7a0d12" : "black" }
            } }
        MouseArea {
            anchors.fill: parent; property real px: 0; property real py: 0
            onPressed: function(m) { px = m.x; py = m.y }
            onReleased: function(m) {
                var dx = m.x - px, dy = m.y - py
                if (Math.max(Math.abs(dx), Math.abs(dy)) < 40) return
                if (Math.abs(dx) > Math.abs(dy)) g.mv(dx < 0 ? 0 : 2); else g.mv(dy < 0 ? 1 : 3)
            }
        }
        Rectangle { anchors.fill: parent; radius: 20; color: "#ccffffff"; visible: g.over || (g.won && !g.keepGoing)
            Column { anchors.centerIn: parent; spacing: 24
                Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 80; font.weight: Font.DemiBold
                        color: g.over ? root.accent : root.green; text: g.over ? "No moves left" : "You made 2048!" }
                Btn { anchors.horizontalCenter: parent.horizontalCenter; width: 340; filled: true; label: g.over ? "New game" : "Keep going"
                      onClicked: { if (g.over) g.fresh(); else { g.keepGoing = true; g.save() } } } } }
    }
    // arrow pad
    Item { id: pad; anchors.top: box.bottom; anchors.topMargin: 24; width: 858; height: 300
        Btn { x: 289; y: 0; width: 280; height: 96; label: "↑"; size: 52; onClicked: g.mv(1) }
        Btn { x: 0; y: 102; width: 280; height: 96; label: "←"; size: 52; onClicked: g.mv(0) }
        Btn { x: 578; y: 102; width: 280; height: 96; label: "→"; size: 52; onClicked: g.mv(2) }
        Btn { x: 289; y: 204; width: 280; height: 96; label: "↓"; size: 52; onClicked: g.mv(3) }
        Btn { x: 289; y: 102; width: 280; height: 96; label: "New"; size: 32; filled: g.over; onClicked: g.fresh() }
    }
}
