import QtQuick
import "Calcudoku.js" as C
import "HintsGrid.js" as HG
Item {
    id: cd
    property int n: 5
    property var puz: null
    property var vals: []
    property var notes: []
    property int sel: -1
    property bool noteMode: false
    property bool solved: false
    property int hints: 0
    property var bad: []
    property var stats: ({})
    readonly property real cell: 858 / n
    property var cageOf: []
    function sym(op) { return op === 'x' ? "×" : op === '/' ? "÷" : op === '-' ? "-" : op === '+' ? "+" : "" }
    function mk(size) {
        n = size
        puz = C.generate(size)
        var z = [], zz = []
        for (var i = 0; i < size * size; i++) { z.push(0); zz.push(0) }
        vals = z; notes = zz; sel = -1; solved = false; hints = 0; bad = []; clearHint()
        indexCages(); save()
    }
    function indexCages() {
        var co = []
        puz.cages.forEach(function(cg, k) { cg.cells.forEach(function(c) { co[c] = k }) })
        cageOf = co
    }
    function save() { sys.writeData("calcudoku", JSON.stringify({ n: n, puz: puz, vals: vals, notes: notes, hints: hints, solved: solved, stats: stats })) }
    function load() {
        try {
            var o = JSON.parse(sys.readData("calcudoku") || "null")
            stats = (o && o.stats) || {}
            if (o && o.puz && o.puz.n === o.n && o.vals.length === o.n * o.n) {
                n = o.n; puz = o.puz; vals = o.vals; notes = o.notes; hints = o.hints || 0; solved = !!o.solved
                indexCages(); check(); return
            }
        } catch (e) {}
        mk(5)
    }
    function check() {
        var b = [], full = true, i, j
        for (i = 0; i < n * n; i++) if (!vals[i]) full = false
        for (i = 0; i < n * n; i++) {
            if (!vals[i]) continue
            var r = Math.floor(i / n), c = i % n
            for (j = 0; j < n; j++) {
                if (j !== c && vals[r * n + j] === vals[i]) { b.push(i); break }
                if (j !== r && vals[j * n + c] === vals[i]) { b.push(i); break }
            }
        }
        puz.cages.forEach(function(cg) {
            if (!C.cageOk(cg, vals)) cg.cells.forEach(function(ci) { if (b.indexOf(ci) < 0) b.push(ci) })
        })
        bad = b
        var was = solved
        solved = full && b.length === 0
        if (solved && !was) { var s = JSON.parse(JSON.stringify(stats)); s[n] = (s[n] || 0) + 1; stats = s }
    }
    function put(d) {
        if (sel < 0 || solved) return
        var v = vals.slice(), nt = notes.slice()
        if (d === 0) { v[sel] = 0; nt[sel] = 0 }
        else if (noteMode) { if (v[sel]) return; nt[sel] = nt[sel] ^ (1 << d) }
        else { v[sel] = (v[sel] === d ? 0 : d); nt[sel] = 0
            // clear this digit from notes in the same row and column
            var r = Math.floor(sel / n), c = sel % n
            for (var k = 0; k < n; k++) { nt[r * n + k] &= ~(1 << d); nt[k * n + c] &= ~(1 << d) } }
        vals = v; notes = nt; check(); save()
    }
    property var hintCells: []
    property string hintText: ""
    function clearHint() { hintCells = []; hintText = ""; hintTimer.stop() }
    function hint() {                  // marks one cell and says why; the player fills it in
        if (solved) return
        var h = HG.calcudoku(n, puz.cages, cageOf, vals, puz.unique === false ? null : puz.sol, sel)
        if (!hintText && h.kind !== "none") { hints++; save() }
        hintCells = h.cells; hintText = root.t(h.text)
        // hint texts from HintsGrid.js (calcudoku), shown through root.t:
        // t: "Only %1 fits here: its row, column and cage rule out the rest"
        // t: "This %1 is wrong. Only %2 fits here: its row, column and cage rule out the rest"
        // t: "Only this square in its row can be %1: the others are blocked"
        // t: "Only this square in its column can be %1: the others are blocked"
        // t: "This %1 is wrong. Only this square in its row can be %2: the others are blocked"
        // t: "This %1 is wrong. Only this square in its column can be %2: the others are blocked"
        // t: "This %1 is wrong. Clear it and try again"
        // t: "Reveal: this square is %1"
        // t: "No hint: nothing is left to fill"
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: cd.clearHint() }
    onValsChanged: clearHint()
    onSelChanged: clearHint()
    Component.onCompleted: { load(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }

    AppHeader { id: hd; title: root.t("Calcudoku"); note: cd.n + "×" + cd.n + " · " + root.t("SOLVED %1", cd.stats[cd.n] || 0) }
    Row { id: sizes; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 12; anchors.horizontalCenter: parent.horizontalCenter
        Repeater { model: [4, 5, 6]
            Btn { width: 150; height: 80; size: 30; label: modelData + "×" + modelData; filled: cd.n === modelData
                  onClicked: if (cd.n !== modelData || cd.solved) cd.mk(modelData) } }
        Btn { width: 220; height: 80; size: 30; label: root.t("New puzzle"); onClicked: cd.mk(cd.n) } }
    Rectangle {
        id: board; anchors.top: sizes.bottom; anchors.topMargin: 14; width: 858; height: 858; color: "white"
        Repeater { model: cd.n * cd.n
            Item {
                id: ce
                readonly property int idx: index
                readonly property int r: Math.floor(index / cd.n)
                readonly property int c: index % cd.n
                readonly property int k: cd.cageOf[index] === undefined ? -1 : cd.cageOf[index]
                readonly property var cg: cd.puz && k >= 0 ? cd.puz.cages[k] : null
                readonly property bool isBad: cd.bad.indexOf(index) >= 0
                function diff(dr, dc) { var rr = r + dr, cc = c + dc
                    return rr < 0 || rr >= cd.n || cc < 0 || cc >= cd.n || cd.cageOf[rr * cd.n + cc] !== k }
                x: c * cd.cell; y: r * cd.cell; width: cd.cell; height: cd.cell
                Rectangle { anchors.fill: parent; color: cd.solved ? "#d6eedc" : cd.sel === ce.idx ? "#cfe0f7" : ce.isBad ? "#f7d0d2" : "white"
                            border.width: 1; border.color: "#aaa" }
                Rectangle { visible: ce.diff(-1, 0); x: 0; y: 0; width: parent.width; height: 6; color: "black" }
                Rectangle { visible: ce.diff(1, 0); x: 0; y: parent.height - 6; width: parent.width; height: 6; color: "black" }
                Rectangle { visible: ce.diff(0, -1); x: 0; y: 0; width: 6; height: parent.height; color: "black" }
                Rectangle { visible: ce.diff(0, 1); x: parent.width - 6; y: 0; width: 6; height: parent.height; color: "black" }
                Text { visible: !!ce.cg && Math.min.apply(null, ce.cg.cells) === ce.idx
                       x: 10; y: 8; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; color: root.blue
                       text: ce.cg ? ce.cg.t + cd.sym(ce.cg.op) : "" }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 12; visible: cd.vals[ce.idx] > 0
                       text: cd.vals[ce.idx] || ""; font.family: root.serif; font.pixelSize: root.fs(cd.cell * 0.55); font.weight: Font.DemiBold
                       color: ce.isBad ? root.accent : "black" }
                Grid { visible: !cd.vals[ce.idx]; columns: 3; anchors.right: parent.right; anchors.rightMargin: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                       width: parent.width * 0.62; height: parent.height * 0.5
                    Repeater { model: 9
                        Item { width: parent.width / 3; height: parent.height / 3
                            Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
                                   text: (cd.notes[ce.idx] & (1 << (index + 1))) ? (index + 1) : "" } } } }
                MouseArea { anchors.fill: parent; onClicked: cd.sel = cd.sel === ce.idx ? -1 : ce.idx }
                    Rectangle { visible: cd.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.accent }
            }
        }
        PenCells { cellsX: cd.n; cellsY: cd.n; cellW: cd.cell; cellH: cd.cell; testChar: "4"
                   testPick: function () { for (var i = 0; i < cd.n * cd.n; i++) if (!cd.vals[i]) return [i]; return [] }
                   onTapped: (c) => cd.sel = c
                   onWritten: (c, v) => { if (v <= cd.n) { cd.sel = c; cd.put(v) } }
                   onCleared: (c) => { cd.sel = c; cd.put(0) } }
    }
    Serif { id: msg; anchors.top: board.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(cd.hintText ? 30 : 36)
            color: cd.solved ? root.green : cd.hintText ? "black" : cd.bad.length ? root.accent : "#777"; font.weight: cd.solved ? Font.DemiBold : Font.Normal
            text: cd.solved ? root.t("Solved!") + (cd.hints ? "  " + (cd.hints > 1 ? root.t("(%1 hints)", cd.hints) : root.t("(1 hint)")) : "") :
                  cd.hintText ? cd.hintText : cd.bad.length ? root.t("Red cells break a rule") : root.t("Tap a cell, then a digit") }
    Row { id: pad; anchors.top: msg.bottom; anchors.topMargin: 6; spacing: 8; anchors.horizontalCenter: parent.horizontalCenter
        Repeater { model: cd.n
            Btn { width: (858 - 8 * (cd.n - 1)) / cd.n; height: 88; size: 40; label: index + 1; onClicked: cd.put(index + 1) } } }
    Row { anchors.top: pad.bottom; anchors.topMargin: 8; spacing: 8; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: 276; height: 88; size: 30; label: cd.noteMode ? root.t("Notes: ON") : root.t("Notes: off"); filled: cd.noteMode; onClicked: cd.noteMode = !cd.noteMode }
        Btn { width: 276; height: 88; size: 30; label: root.t("Erase"); onClicked: cd.put(0) }
        Btn { width: 282; height: 88; size: 30; label: root.t("Hint"); visible: root.setting("games.hints", true) !== false && !cd.solved; onClicked: cd.hint() } }
}
