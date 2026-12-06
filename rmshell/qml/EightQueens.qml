import QtQuick
import "EightQueens.js" as Q
Item {
    id: eq
    property int n: 8
    property var qs: []                  // placed queens (cell indices)
    property int hintCell: -1
    property var found: ({})             // n -> list of solution signatures already found
    property string msg: "Place " + n + " queens so none can attack another"
    readonly property real cs: 858 / n
    readonly property var bad: Q.badCells(n, qs)
    readonly property bool solved: qs.length === n && bad.length === 0
    readonly property int foundCount: found[n] ? found[n].length : 0

    function save() { sys.writeData("eightqueens", JSON.stringify({ n: n, found: found })) }
    function setSize(v) { n = v; qs = []; hintCell = -1; msg = "Place " + v + " queens so none can attack another" }
    function clearAll() { qs = []; hintCell = -1; msg = "Board cleared" }
    function undo() { if (qs.length) { qs = qs.slice(0, qs.length - 1); hintCell = -1 } }
    function check() {
        if (!solved) return
        var sig = Q.signature(n, qs)
        var list = found[n] ? found[n].slice() : []
        if (list.indexOf(sig) >= 0) {
            msg = "Solved again. Solutions found: " + list.length + " of " + Q.TOTAL[n]
            return
        }
        list.push(sig)
        var f = {}
        for (var k in found) f[k] = found[k]
        f[n] = list
        found = f
        save()
        msg = "Solved! New solution " + list.length + " of " + Q.TOTAL[n]
    }
    function tap(i) {
        var at = qs.indexOf(i)
        hintCell = -1
        if (at >= 0) {
            qs = qs.filter(function (q) { return q !== i })
            msg = "Queen removed"
            return
        }
        if (qs.length >= n) { msg = "All " + n + " queens are placed. Remove one to move it"; return }
        qs = qs.concat([i])
        if (solved) check()
        else if (bad.length > 0) msg = "Red queens attack each other"
        else msg = (n - qs.length) + " more to place"
    }
    function giveHint() {
        if (bad.length > 0) { msg = "Remove the red queens first"; return }
        var sol = Q.solveWith(n, qs)
        if (!sol) { msg = "These queens cannot be completed. Undo one"; return }
        var rowsUsed = {}
        for (var k = 0; k < qs.length; k++) rowsUsed[Math.floor(qs[k] / n)] = true
        for (var r = 0; r < n; r++) {
            if (!rowsUsed[r]) {
                hintCell = r * n + sol[r]
                msg = "Hint: the green square is a safe spot in row " + (r + 1)
                return
            }
        }
    }

    Component.onCompleted: {
        try {
            var d = JSON.parse(sys.readData("eightqueens") || "{}")
            if (d.found) found = d.found
            if (d.n >= 4 && d.n <= 10) n = d.n
        } catch (e) {}
    }

    AppHeader { id: hd; title: "Eight Queens"; note: n + "×" + n + " · " + eq.foundCount + " OF " + Q.TOTAL[n] }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: 34; font.weight: Font.DemiBold
            color: eq.solved ? root.green : eq.bad.length > 0 ? root.accent : "black"
            text: eq.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 28; color: "#444"
            text: "Queens " + eq.qs.length + " of " + eq.n + "   ·   Attacks " + eq.bad.length }

    Item {
        id: board
        anchors.top: info.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 858
        Repeater {
            model: eq.n * eq.n
            Rectangle {
                id: sq
                readonly property bool queen: eq.qs.indexOf(index) >= 0
                readonly property bool attacked: eq.bad.indexOf(index) >= 0
                x: (index % eq.n) * eq.cs; y: Math.floor(index / eq.n) * eq.cs; width: eq.cs; height: eq.cs
                color: attacked ? "#f7d0d2" : ((index % eq.n + Math.floor(index / eq.n)) % 2 === 0 ? "white" : "#e2e2e2")
                border.width: eq.hintCell === index ? 8 : 1
                border.color: eq.hintCell === index ? root.green : "#888"
                Text { anchors.centerIn: parent; visible: sq.queen
                       text: "♛"; font.family: "DejaVu Sans"; font.pixelSize: eq.cs * 0.74
                       color: sq.attacked ? root.accent : "black" }
                MouseArea { anchors.fill: parent; onClicked: eq.tap(index) }
            }
        }
    }
    Row { id: r1; anchors.top: board.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: 274; label: "Hint"; dim: eq.solved; onClicked: eq.giveHint() }
        Btn { width: 274; label: "‹ Undo"; dim: eq.qs.length === 0; onClicked: eq.undo() }
        Btn { width: 274; label: "Clear"; dim: eq.qs.length === 0; onClicked: eq.clearAll() } }
    Btn { anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; width: 858
          label: "Board " + eq.n + "×" + eq.n + "  (tap to change size)"; onClicked: eq.setSize(eq.n >= 10 ? 4 : eq.n + 1) }
}
