import QtQuick
import "SudokuVariants.js" as V
import "GameSave.js" as GS
// Sudoku variants: Jigsaw, Kropki, Arrow, Diagonal and Even-Odd. Same input as the Sudoku page: tap a square, then a number
// or the pen; pencil notes; the pen writes digits straight into the squares (PenCells).
Item {
    id: sv
    property var spec: null
    property var sol: []
    property var puz: []              // the given digits (0 = empty)
    property var val: []
    property var notes: []            // pencil marks: one bitmask per cell
    property var hist: []             // earlier { v, n } states for Undo
    property string level: "medium"
    property int sel: -1
    property bool notesOn: false
    property bool solved: false
    property bool busy: false         // a puzzle is being made
    property var gen: null
    property string genLevel: "medium"
    property int hints: 0
    property real startT: 0
    property real pausedAt: 0
    property int tick: 0
    property int solvedSecs: 0
    property var rec: ({ best: {}, solved: 0 })
    readonly property var cc: spec ? V.compile(spec) : null
    readonly property var bad: spec && cc ? V.broken(cc, val, puz) : []          // squares whose number breaks a rule you can see
    readonly property var arrowAt: { var o = {}; (spec ? spec.arrows : []).forEach(function (a) { a.p.forEach(function (i) { o[i] = 1 }) }); return o }
    readonly property var evenAt: { var o = {}; (spec ? spec.even : []).forEach(function (i) { o[i] = 1 }); return o }
    readonly property bool grey: !!spec && spec.variant === "evenodd"

    // settings (the variant, level and Kropki dots count from the next game)
    readonly property string optVariant: V.VARIANTS.indexOf(root.setting("games.sudokuvariants.variant", "jigsaw")) >= 0 ? root.setting("games.sudokuvariants.variant", "jigsaw") : "jigsaw"
    readonly property string optLevel: V.LEVELS.indexOf(root.setting("games.sudokuvariants.level", "medium")) >= 0 ? root.setting("games.sudokuvariants.level", "medium") : "medium"
    readonly property bool optAllDots: root.setting("games.sudokuvariants.allDots", true) !== false
    readonly property bool optAutoNotes: root.setting("games.sudokuvariants.autoNotes", false) === true
    readonly property bool autoClean: root.setting("games.sudokuvariants.autoClean", true) !== false
    readonly property bool hl: root.setting("games.sudokuvariants.highlight", true) !== false
    readonly property bool showErr: root.setting("games.sudokuvariants.mistakes", false) === true
    readonly property bool hintOn: root.setting("games.hints", true) !== false

    function onDiag(i) { return !!spec && spec.diag && (Math.floor(i / 9) === i % 9 || Math.floor(i / 9) + i % 9 === 8) }
    function shadeOf(i) { return evenAt[i] ? "#d2d2d2" : onDiag(i) ? "#fbe8bf" : "" }
    function cellColor(i) {
        var same = hl && sel >= 0 && sel !== i && (val[i] || 0) !== 0 && val[sel] === val[i]
        return sel === i ? "black" : same ? (grey ? "#cfe0f7" : "#ddd") : shadeOf(i) !== "" ? shadeOf(i) : "white"
    }
    function varName(v) { return v === "jigsaw" ? root.t("Jigsaw") : v === "kropki" ? root.t("Kropki") : v === "arrow" ? root.t("Arrow") : v === "diagonal" ? root.t("Diagonal") : root.t("Even-Odd") }
    function levelName(l) { return l === "easy" ? root.t("Easy") : l === "hard" ? root.t("Hard") : root.t("Medium") }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function key() { return spec.variant + "/" + level }
    function ruleText() {
        var v = spec ? spec.variant : optVariant
        return v === "jigsaw" ? root.t("Each outlined shape holds 1 to 9 once, like every row and column.")
             : v === "kropki" ? (spec && !spec.allDots ? root.t("White dot: neighbours differ by 1. Black dot: one is double the other. Some dots are left out.")
                                                        : root.t("White dot: neighbours differ by 1. Black dot: one is double the other. No dot: neither."))
             : v === "arrow" ? root.t("The number in a circle is the sum of the numbers along its arrow.")
             : v === "diagonal" ? root.t("Both long diagonals hold 1 to 9 once too.")
             : root.t("Grey squares hold even numbers.")
    }

    // ── hint ──
    property var hintCells: []
    property string hintText: ""
    function clearHint() { hintCells = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        if (busy || solved) return
        var h = V.hint(cc, val, sol, sel), had = hintText !== ""
        var args = [h.text].concat(h.args.map(function (a) { return typeof a === "string" ? root.t(a) : a }))
        hintCells = h.cells; hintText = root.t.apply(root, args)
        if (!had && h.kind !== "none") { hints++; saveGame() }
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: sv.clearHint() }
    onValChanged: clearHint()
    onSelChanged: clearHint()

    // ── saving ──
    function saveRec() { sys.writeData("sudokuvariants", JSON.stringify(rec)) }
    function loadRec() {
        var o = GS.parse(sys.readData("sudokuvariants"), function (o) { return o.best && typeof o.best === "object" && GS.isInt(o.solved, 0, 1e9) })
        if (o) rec = o
    }
    // the game in progress, saved after every move; "" once it is solved
    function saveGame() {
        sys.writeData("sudokuvariants_game", solved || busy || !spec ? "" : JSON.stringify({ spec: spec, sol: sol, puz: puz, val: val, notes: notes, hist: hist, hints: hints, el: GS.elapsedSec(pausedAt || Date.now(), startT), level: level }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("sudokuvariants_game"), V.validGame)
        if (!o) return false
        spec = o.spec; sol = o.sol; puz = o.puz; val = o.val; notes = o.notes; hist = o.hist; hints = o.hints; level = o.level
        solved = false; busy = false; sel = -1; startT = GS.startFor(Date.now(), o.el); clearHint()
        return true
    }

    // ── playing ──
    function newGame() {
        genLevel = optLevel
        gen = V.generator(optVariant, genLevel, { allDots: optAllDots })
        busy = true; clearHint(); sel = -1; sys.writeData("sudokuvariants_game", "")
    }
    // the puzzle is made in slices so the screen stays alive
    Timer { interval: 40; repeat: true; running: sv.busy && !opts.shown
            onTriggered: if (sv.gen.step(30)) sv.begin(sv.gen.puzzle) }
    function begin(p) {
        spec = p.spec; sol = p.sol; puz = p.puz; val = p.puz.slice(); level = genLevel
        notes = optAutoNotes ? V.candidates(cc, val) : new Array(81).fill(0)
        hist = []; hints = 0; solved = false; busy = false; notesOn = false; startT = Date.now()
        saveGame()
    }
    function resume() { if (busy) newGame() }                 // a puzzle that was being made is started again with the new options
    function setNote(i, m) { var a = notes.slice(); a[i] = m; notes = a }
    function pushHist() { hist = hist.concat([{ v: val, n: notes }]).slice(-30) }
    function put(i, d) {                                      // set cell i (0 clears it); given cells don't change
        if (busy || solved || opts.shown || i < 0 || i > 80 || puz[i]) return
        if (d === 0 && !val[i] && !notes[i]) return
        pushHist()
        if (d === 0 && !val[i]) { setNote(i, 0); saveGame(); return }   // Del on an empty cell clears its notes
        var a = val.slice(); a[i] = d; val = a
        if (d > 0) notes = autoClean ? V.dropNotes(cc, notes, i, d) : notes.map(function (m, j) { return j === i ? 0 : m })
        if (V.solved(val, sol)) finish()
        saveGame()
    }
    function note(i, d) {                                     // toggle candidate d in empty cell i
        if (busy || solved || opts.shown || i < 0 || i > 80 || puz[i] || val[i] || d < 1) return
        pushHist()
        setNote(i, notes[i] ^ (1 << d)); saveGame()
    }
    function press(d) { pen.observe(sel, d); if (notesOn && d > 0) note(sel, d); else put(sel, d) }
    function undo() {
        if (busy || solved || !hist.length) return
        var h = hist[hist.length - 1]
        val = h.v; notes = h.n; hist = hist.slice(0, -1); saveGame()
    }
    function finish() {
        solved = true
        var secs = Math.max(1, GS.elapsedSec(Date.now(), startT)), best = {}
        solvedSecs = secs
        for (var k in rec.best) best[k] = rec.best[k]
        if (!best[key()] || secs < best[key()]) best[key()] = secs
        rec = { best: best, solved: rec.solved + 1 }
        saveRec()
    }
    function tickText() { var t = tick; return secText(solved ? solvedSecs : GS.elapsedSec(pausedAt || Date.now(), startT)) }
    Timer { interval: 1000; running: !sv.solved && !sv.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; repeat: true; onTriggered: sv.tick++ }
    Connections {                                              // the clock stands still while the options are open
        target: opts
        function onShownChanged() {
            if (opts.shown) sv.pausedAt = Date.now()
            else if (sv.pausedAt) { sv.startT += Date.now() - sv.pausedAt; sv.pausedAt = 0; sv.tick++ }
        }
    }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame() }
    Component.onDestruction: saveGame()

    AppHeader {
        id: hd; title: root.t("Sudoku Variants")
        note: sv.solved ? (sv.hints > 1 ? root.t("SOLVED · %1 HINTS", sv.hints) : sv.hints === 1 ? root.t("SOLVED · 1 HINT") : root.t("SOLVED"))
                        : root.t("BEST %1", sv.spec && sv.rec.best[sv.key()] ? sv.secText(sv.rec.best[sv.key()]) : "–")
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; width: 600; font.pixelSize: root.fs(30); color: "#555"
        text: sv.spec && !sv.busy ? root.t("%1 · %2", sv.varName(sv.spec.variant), sv.levelName(sv.level)) : ""
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.right: parent.right; font.pixelSize: root.fs(30); color: sv.solved ? root.green : "#555"
        text: sv.busy || !sv.spec ? "" : sv.tickText()
    }

    Item {
        id: board
        anchors.top: hd.bottom; anchors.topMargin: 56; width: 858; height: 858
        visible: !sv.busy && !!sv.spec
        Repeater {                                              // square backgrounds
            model: 81
            Rectangle {
                x: 3 + (index % 9) * 94; y: 3 + Math.floor(index / 9) * 94; width: 94; height: 94
                color: sv.cellColor(index)
                border.color: "#bbb"; border.width: 1
            }
        }
        Repeater {                                              // arrows: a hollow circle and a thin light line behind the digits
            model: sv.spec ? sv.spec.arrows : []
            Item {
                readonly property var shape: V.arrowShape(modelData, 94, 3, 3, 40)
                Repeater {
                    model: parent.shape.segs
                    Rectangle { x: modelData.x; y: modelData.y - 1.5; width: modelData.len; height: 3; color: "#b4b4b4"; rotation: modelData.ang; transformOrigin: Item.Left }
                }
                Rectangle { x: parent.shape.bulb.x - 40; y: parent.shape.bulb.y - 40; width: 80; height: 80; radius: 40; color: sv.cellColor(modelData.b); border.color: "#999"; border.width: 3 }
            }
        }
        Repeater {                                              // digits, pencil notes, taps, hint frame
            model: 81
            Item {
                id: cell
                readonly property int v: sv.val[index] || 0
                readonly property bool given: (sv.puz[index] || 0) !== 0
                readonly property bool isSel: sv.sel === index
                readonly property int mask: sv.notes[index] || 0
                x: 3 + (index % 9) * 94; y: 3 + Math.floor(index / 9) * 94; width: 94; height: 94
                Rectangle {                                     // the selected square is black: keep its grey / diagonal shade as a frame
                    visible: cell.isSel && sv.shadeOf(index) !== ""; anchors.fill: parent; anchors.margins: 5
                    color: "transparent"; border.width: 4; border.color: sv.shadeOf(index) || "white"
                }
                Rectangle {                                     // a digit on an arrow breaks the line
                    visible: cell.v !== 0 && !!sv.arrowAt[index]; anchors.centerIn: parent; width: 44; height: 58; radius: 8; color: sv.cellColor(index)
                }
                Text {
                    anchors.centerIn: parent; visible: cell.v !== 0; text: cell.v
                    font.family: cell.given ? root.sans : root.serif; font.pixelSize: root.fs(cell.given ? 46 : 56)
                    font.weight: cell.given ? Font.Bold : Font.Normal
                    color: cell.isSel ? "white" : (!cell.given && cell.v !== 0 && (sv.bad[index] || (sv.showErr && cell.v !== sv.sol[index]))) ? root.accent : (cell.given ? "black" : root.blue)
                }
                Repeater {                                      // pencil marks: 3x3 mini grid
                    model: cell.v === 0 && cell.mask ? 9 : 0
                    Text {
                        x: 10 + (index % 3) * 25; y: 10 + Math.floor(index / 3) * 25; width: 25; height: 25
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        text: (cell.mask & (1 << (index + 1))) ? index + 1 : ""
                        font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.DemiBold; color: cell.isSel ? "white" : "#444"
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); sv.sel = index } }
                Rectangle { visible: sv.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.accent }
            }
        }
        Repeater {                                              // thick lines round the boxes / shapes
            model: sv.spec ? V.regionEdges(sv.spec.reg, 94, 3, 3, 6) : []
            Rectangle { x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h; color: "black" }
        }
        Repeater {                                              // Kropki dots between two squares
            model: sv.spec ? sv.spec.dots : []
            Rectangle {
                readonly property int ca: modelData[0]
                readonly property int cb: modelData[1]
                x: 3 + ((ca % 9) + (cb % 9)) * 47 + 47 - 11; y: 3 + (Math.floor(ca / 9) + Math.floor(cb / 9)) * 47 + 47 - 11
                width: 22; height: 22; radius: 11; color: modelData[2] === 2 ? "black" : "white"; border.color: "black"; border.width: 3
            }
        }
        PenCells {
            id: pen
            cellsX: 9; cellsY: 9; cellW: 94; cellH: 94; originX: 3; originY: 3
            active: !sv.busy && !sv.solved && !opts.shown
            adaptive: true; learn: !sv.notesOn
            allowedAt: function (c) { var v = sv.val.slice(); v[c] = 0; var m = V.candidates(sv.cc, v)[c], o = ""; for (var d = 1; d <= 9; d++) if (m & (1 << d)) o += d; return o }
            testPick: function () { var c = 0; while (c < 80 && sv.puz[c]) c++; return [c] }
            onTapped: (c) => sv.sel = c
            onWritten: (c, v) => { sv.sel = c; sv.press(v) }
            onCleared: (c) => { sv.sel = c; sv.put(c, 0) }
        }
    }

    Row {
        id: pad
        anchors.top: board.bottom; anchors.topMargin: 26; spacing: 8
        Repeater {
            model: 9
            Button { width: (858 - 8 * 9) / 10; height: 100; size: 44; label: index + 1; onClicked: sv.press(index + 1) }
        }
        Button { width: (858 - 8 * 9) / 10; height: 100; size: 30; label: root.t("Del"); onClicked: sv.press(0) }
    }
    Row {
        id: btnRow
        anchors.top: pad.bottom; anchors.topMargin: 18; spacing: 10
        readonly property int w: sv.hintOn ? 163 : 204
        Btn { width: parent.w; label: root.t("Undo"); size: 24; dim: sv.solved || sv.busy || !sv.hist.length; onClicked: { root.touch(); sv.undo() } }
        Btn { width: parent.w; label: root.t("Notes"); size: 24; filled: sv.notesOn; onClicked: { root.touch(); sv.notesOn = !sv.notesOn } }
        Btn { width: parent.w; label: root.t("Hint"); size: 24; visible: sv.hintOn; dim: sv.solved || sv.busy; onClicked: { root.touch(); sv.showHint() } }
        NewBtn { width: parent.w; size: 24; busy: !sv.solved && !sv.busy && sv.hist.length > 0; filledWhen: sv.solved; onConfirmed: sv.newGame() }
        Btn { width: parent.w; label: root.t("Options"); size: 24; onClicked: opts.show() }
    }
    Serif {
        anchors.top: btnRow.bottom; anchors.topMargin: 24; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(32); font.weight: sv.solved ? Font.DemiBold : Font.Normal
        color: sv.solved ? root.green : sv.hintText ? "black" : "#777"
        text: sv.busy ? root.t("Making a puzzle…") : sv.solved ? root.t("Solved in %1!", sv.tickText()) : sv.hintText ? sv.hintText : sv.ruleText()
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: sv.resume()
        SetChoice { label: root.t("VARIANT"); path: "games.sudokuvariants.variant"; dflt: "jigsaw"; note: root.t("From the next game.")
                    options: [["jigsaw", root.t("Jigsaw")], ["kropki", root.t("Kropki")], ["arrow", root.t("Arrow")], ["diagonal", root.t("Diagonal")], ["evenodd", root.t("Even-Odd")]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.sudokuvariants.level"; dflt: "medium"; note: root.t("From the next game. Easy keeps the most digits and needs only simple steps; Hard keeps the fewest.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("KROPKI: ALL DOTS"); path: "games.sudokuvariants.allDots"; dflt: true; note: root.t("From the next game. On: every pair of neighbours without a dot is neither consecutive nor double. Off: some dots are left out.") }
        SetToggle { label: root.t("AUTO-CLEAN NOTES"); path: "games.sudokuvariants.autoClean"; dflt: true; note: root.t("Placing a number removes it from the notes of every square that sees it.") }
        SetToggle { label: root.t("HIGHLIGHT SAME NUMBERS"); path: "games.sudokuvariants.highlight"; dflt: true; note: root.t("Squares holding the selected square's number are shaded.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.sudokuvariants.mistakes"; dflt: false; note: root.t("Numbers you wrote that disagree with the solution turn red.") }
        SetToggle { label: root.t("AUTO-FILL NOTES"); path: "games.sudokuvariants.autoNotes"; dflt: false; note: root.t("From the next game. Every empty square starts with all the numbers that could still fit.") }
    }
}
