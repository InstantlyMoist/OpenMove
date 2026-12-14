import QtQuick
import "Slant.js" as L
import "GameSave.js" as GS
Item {
    id: sl
    property int n: 8
    property string diff: "easy"
    property var clues: []           // per grid point: 0-4, or -1 for none
    property var sol: []             // the one solution (1 = "\", 2 = "/")
    property var cells: []           // per cell: 0 empty, 1 "\", 2 "/"
    property var an: ({})
    property var undoStack: []
    property bool solved: false
    property bool busy: false        // a puzzle is being made
    property var gen: null
    property real startT: 0
    property int secs: 0
    property var rec: ({})
    property int hints: 0
    property var lastStrokes: []     // pen strokes of the cell being written (PenCells hands over only the kind)

    property var hintCells: []
    property int hintPoint: -1
    property string hintText: ""
    function clearHint() { hintCells = []; hintPoint = -1; hintText = ""; hintTimer.stop() }
    Timer { id: hintTimer; interval: 8000; onTriggered: sl.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool showLoops: root.setting("games.slant.loops", true) !== false
    readonly property bool dimDone: root.setting("games.slant.dim", true) !== false
    readonly property bool autoOn: root.setting("games.slant.auto", false) === true
    readonly property bool showErr: root.setting("games.slant.mistakes", false) === true

    readonly property int cs: Math.floor(800 / n)
    readonly property int bx: Math.floor((858 - cs * n) / 2)
    readonly property int by: 350
    readonly property var diffNames: ({ easy: "Easy", medium: "Medium", hard: "Hard" })

    function showHint() {
        var h = L.hint(n, clues, sol, cells)
        if (h.kind === "none") return
        // t: "This diagonal can't be right. Clear it"  // t: "This clue is met: the open cells beside it point away from it"
        // t: "This clue needs every open cell beside it to touch it"  // t: "The other diagonal here would close a loop"
        // t: "Nothing is forced yet. Reveal: this cell is %1"
        var txt = { wrong: "This diagonal can't be right. Clear it", met: "This clue is met: the open cells beside it point away from it",
                    needs: "This clue needs every open cell beside it to touch it", loop: "The other diagonal here would close a loop" }[h.kind]
        var had = hintText !== ""
        hintText = txt ? root.t(txt) : root.t("Nothing is forced yet. Reveal: this cell is %1", h.v === 1 ? "\\" : "/")
        hintCells = h.cells; hintPoint = h.point
        if (!had) { hints++; saveGame() }
        hintTimer.restart()
    }

    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function recKey() { return n + "_" + diff }
    function saveRec() { sys.writeData("slant", JSON.stringify(rec)) }
    // the game in progress, saved after every move; "" once it is solved
    function saveGame() {
        sys.writeData("slant_game", solved || busy ? "" : JSON.stringify({ n: n, diff: diff, clues: clues, sol: sol, cells: cells, hist: undoStack.slice(-60).map(function (c) { return c.join("") }), hints: hints, el: GS.elapsedSec(Date.now(), startT) }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("slant_game"), function(o) { return L.SIZES.indexOf(o.n) >= 0 && L.LEVELS.indexOf(o.diff) >= 0
            && L.validSolution(o.n, o.clues, o.sol) && GS.isArr(o.cells, o.n * o.n) && o.cells.every(function (v) { return v === 0 || v === 1 || v === 2 })
            && (o.hist === undefined || (Array.isArray(o.hist) && o.hist.every(function (h) { return typeof h === "string" && h.length === o.n * o.n && !/[^012]/.test(h) }))) })
        if (!o) return false
        n = o.n; diff = o.diff; clues = o.clues; sol = o.sol; cells = o.cells; hints = o.hints > 0 ? Math.floor(o.hints) : 0
        undoStack = (o.hist || []).map(function (h) { return h.split("").map(Number) }); solved = false; busy = false; startT = GS.startFor(Date.now(), o.el); secs = GS.elapsedSec(Date.now(), startT)
        clearHint(); refresh()
        return !solved
    }

    function refresh() {
        an = L.analyze(n, clues, cells)
        if (an.solved && !solved) finish()
        saveGame()
    }
    function finish() {
        solved = true
        secs = Math.max(1, GS.elapsedSec(Date.now(), startT))
        var k = recKey(), r = rec[k] || { solved: 0, best: 0 }, z = {}
        for (var j in rec) z[j] = rec[j]
        z[k] = { solved: r.solved + 1, best: (!r.best || secs < r.best) ? secs : r.best }
        rec = z
        saveRec()
    }

    // a new puzzle is made in short steps on a timer so the screen never freezes
    function newPuzzle() {
        var size = root.setting("games.slant.size", 8), lv = root.setting("games.slant.level", "easy")
        n = L.SIZES.indexOf(size) >= 0 ? size : 8
        diff = L.LEVELS.indexOf(lv) >= 0 ? lv : "easy"
        gen = L.start(n, diff)
        clues = []; sol = []; cells = []; an = {}; undoStack = []; hints = 0; solved = false; busy = true; clearHint()
        genTimer.start()
    }
    Timer {
        id: genTimer; interval: 20; repeat: true
        onTriggered: {
            if (!L.step(sl.gen, 40)) return
            stop()
            sl.clues = sl.gen.clues; sl.sol = sl.gen.sol; sl.gen = null
            sl.cells = sl.autoOn ? L.autoFill(sl.n, sl.clues, L.zeros(sl.n * sl.n), -1) : L.zeros(sl.n * sl.n)
            sl.busy = false; sl.startT = Date.now(); sl.secs = 0
            sl.refresh()
        }
    }
    Timer { interval: 1000; repeat: true; running: !sl.solved && !sl.busy && !opts.shown && root.setting("games.liveTimer", true) !== false
            onTriggered: sl.secs = GS.elapsedSec(Date.now(), sl.startT) }

    // every change of the board goes through here (taps, pen strokes, undo excluded)
    function place(i, v) {
        if (solved || busy || cells[i] === v) return
        var a = cells.slice()
        undoStack = undoStack.concat([cells]).slice(-60)
        a[i] = v
        cells = autoOn ? L.autoFill(n, clues, a, i) : a
        clearHint()
        refresh()
    }
    function tap(i) { place(i, (cells[i] + 1) % 3) }
    function undo() {
        if (!undoStack.length || solved) return
        cells = undoStack[undoStack.length - 1]
        undoStack = undoStack.slice(0, undoStack.length - 1)
        clearHint(); refresh()
    }

    Component.onCompleted: {
        var r = GS.parse(sys.readData("slant"), function (o) { return typeof o === "object" && !Array.isArray(o) })
        rec = r || {}
        if (!restoreGame()) newPuzzle()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: root.t("Slant")
        note: (sl.solved && sl.hints ? (sl.hints > 1 ? root.t("%1 HINTS", sl.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", rec[sl.recKey()] ? sl.secText(rec[sl.recKey()].best) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: sl.solved ? root.green : "black"
        text: sl.busy ? root.t("Making a puzzle…") : sl.hintText ? sl.hintText : sl.solved ? root.t("Solved in %1!", sl.secText(sl.secs)) : root.t("Keep going")
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Tap: \\ → / → empty.  A number counts the diagonals touching it. No loops.")
    }
    Serif {
        y: 250; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(30); color: "#555"
        text: root.t("%1 × %2 · %3 · %4", sl.n, sl.n, root.t(sl.diffNames[sl.diff] || "Easy"), sl.secText(sl.secs))
    }

    Item {
        id: board
        x: sl.bx; y: sl.by; width: sl.cs * sl.n; height: sl.cs * sl.n
        visible: !sl.busy
        Repeater {
            model: sl.busy ? 0 : sl.n * sl.n
            Rectangle {
                readonly property int v: sl.cells[index] || 0
                readonly property bool inLoop: sl.showLoops && !!(sl.an.loop && sl.an.loop[index])
                readonly property bool wrong: sl.showErr && v !== 0 && v !== sl.sol[index]
                x: (index % sl.n) * sl.cs; y: Math.floor(index / sl.n) * sl.cs
                width: sl.cs; height: sl.cs
                color: wrong ? "#f6d5d5" : "white"
                border.width: 1; border.color: "#bbb"
                Rectangle {                                   // the diagonal
                    visible: parent.v !== 0
                    width: sl.cs * 1.3; height: 10; radius: 5
                    x: (parent.width - width) / 2; y: (parent.height - height) / 2
                    rotation: parent.v === 1 ? 45 : -45
                    color: parent.inLoop || parent.wrong ? root.accent : "black"
                }
                MouseArea { anchors.fill: parent; onClicked: sl.tap(index) }
                Rectangle { visible: sl.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
            }
        }
        Loader {                                              // made once the puzzle exists (the pen test hook runs when it appears)
            active: !sl.busy
            sourceComponent: PenCells {
                mode: "mark"; cellsX: sl.n; cellsY: sl.n; cellW: sl.cs; cellH: sl.cs; active: !opts.shown
                testPick: function () { return [0, 1, 2] }
                onPenStrokesChanged: if (penStrokes.length) sl.lastStrokes = penStrokes
                onMarked: (c, kind) => {                      // dot = tap, scribble clears, a stroke draws its own diagonal
                    if (kind === "dot") sl.tap(c)
                    else if (kind === "fill") sl.place(c, 0)
                    else { var d = L.strokeDir(sl.lastStrokes, sl.cs); if (d) sl.place(c, d) } }
            }
        }
        Repeater {                                            // the numbers, on the grid points
            model: sl.busy ? 0 : (sl.n + 1) * (sl.n + 1)
            Rectangle {
                readonly property int cl: sl.clues[index] === undefined ? -1 : sl.clues[index]
                readonly property bool done: sl.dimDone && !!(sl.an.sat && sl.an.sat[index])
                readonly property bool bad: sl.showErr && !!(sl.an.bad && sl.an.bad[index])
                visible: cl >= 0
                x: (index % (sl.n + 1)) * sl.cs - 21; y: Math.floor(index / (sl.n + 1)) * sl.cs - 21
                width: 42; height: 42; radius: 21
                color: "white"; border.width: sl.hintPoint === index ? 6 : 2
                border.color: sl.hintPoint === index ? root.blue : bad ? root.accent : done ? "#ccc" : "#555"
                Text {
                    anchors.centerIn: parent; text: parent.cl
                    font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                    color: parent.bad ? root.accent : parent.done ? "#bbb" : "black"
                }
            }
        }
    }

    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        NewBtn { width: 207; size: 24; caption: root.t("New game"); busy: sl.undoStack.length > 0 && !sl.solved; filledWhen: sl.solved; onConfirmed: sl.newPuzzle() }
        Btn { width: 207; label: root.t("Undo"); size: 24; dim: !sl.undoStack.length || sl.solved; onClicked: sl.undo() }
        Btn { width: 207; label: root.t("Hint"); size: 24; visible: sl.hintOn && !sl.solved && !sl.busy; onClicked: sl.showHint() }
        Btn { width: 207; label: root.t("Options"); size: 24; onClicked: opts.show() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height
        SetChoice { label: root.t("SIZE"); path: "games.slant.size"; dflt: 8; note: root.t("From the next game."); options: [[5, "5 × 5"], [8, "8 × 8"], [10, "10 × 10"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.slant.level"; dflt: "easy"; note: root.t("From the next game.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("SHOW LOOPS"); path: "games.slant.loops"; dflt: true; note: root.t("Diagonals that close a loop turn red as you draw them.") }
        SetToggle { label: root.t("DIM MET NUMBERS"); path: "games.slant.dim"; dflt: true; note: root.t("A number turns grey when its square corner has all its diagonals.") }
        SetToggle { label: root.t("AUTO-FILL FORCED CELLS"); path: "games.slant.auto"; dflt: false
                    note: root.t("Fills what a single number forces: 0s, 4s, edge and corner numbers, and numbers your marks have met.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.slant.mistakes"; dflt: false; note: root.t("Marks diagonals that differ from the solution, and numbers that can no longer be met.") }
    }
}
