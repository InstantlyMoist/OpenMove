import QtQuick
import "Loop.js" as L
import "GameSave.js" as GS
// Loop: draw one closed loop along the grid lines; each number says how many of its cell's sides the loop uses.
Item {
    id: lp
    property int n: 7
    property string diff: "medium"
    property var clues: []
    property var sol: []
    property var e: []                // per edge: 0 empty, 1 line, 2 cross
    property var cnt: []              // lines around each cell
    property var hist: []             // earlier states, as strings (see L.encode)
    property bool solved: false
    property bool busy: false         // a puzzle is being made
    property var gen: null
    property string genDiff: "medium"
    property real startT: 0
    property int tick: 0
    property int hints: 0
    property var rec: ({ best: {}, solved: 0 })
    readonly property var sizes: [5, 7, 10]
    readonly property int cs: Math.floor(800 / n)
    readonly property int bx: Math.floor((858 - cs * n) / 2)
    readonly property int by: 230
    readonly property int lw: n > 7 ? 8 : 10
    readonly property int hEdges: (n + 1) * n

    // settings (the size and difficulty count from the next game)
    readonly property int optSize: sizes.indexOf(root.setting("games.loop.size", 7)) >= 0 ? root.setting("games.loop.size", 7) : 7
    readonly property string optDiff: L.LEVELS[root.setting("games.loop.level", "easy")] ? root.setting("games.loop.level", "easy") : "easy"
    readonly property bool autoCells: root.setting("games.loop.autoCross", true) !== false
    readonly property bool autoDots: root.setting("games.loop.autoDead", true) !== false
    readonly property bool showErr: root.setting("games.loop.mistakes", false) === true
    readonly property bool dimDone: root.setting("games.loop.dim", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool penOn: root.setting("games.pen", true) !== false

    function diffName(d) { return d === "easy" ? root.t("Easy") : d === "hard" ? root.t("Hard") : root.t("Medium") }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function key() { return n + diff }

    // ── hint ──
    property var hintEdges: []
    property int hintCell: -1
    property int hintDot: -1
    property bool hintBad: false
    property string hintText: ""
    function clearHint() { hintEdges = []; hintCell = -1; hintDot = -1; hintBad = false; hintText = ""; hintTimer.stop() }
    function showHint() {
        if (solved || busy) return
        var h = L.hint(n, clues, sol, e), had = hintText !== ""
        hintEdges = h.edges; hintBad = h.kind === "wrong"
        hintCell = h.kind === "cell" ? h.ref : -1
        hintDot = h.kind === "dot" ? h.ref : -1
        if (h.kind === "wrong") hintText = root.t("This mark can't be right. Clear it")
        else if (h.kind === "cell") hintText = h.why === "full" ? root.t("The %1 here already has all its lines: cross the other sides", clues[h.ref])
                                                                 : root.t("The %1 here needs every free side: draw them", clues[h.ref])
        else if (h.kind === "dot") hintText = h.why === "two" ? root.t("This dot already has two lines: cross the others")
                                            : h.why === "end" ? root.t("A line ends at this dot and can only go one way: draw it")
                                            : root.t("A line from this dot would be a dead end: cross it")
        else if (h.kind === "reveal") hintText = h.value === 1 ? root.t("Reveal: this edge is part of the loop") : root.t("Reveal: this edge is not part of the loop")
        else hintText = root.t("No hint: every edge is marked")
        if (!had && h.kind !== "done") { hints++; saveGame() }
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: lp.clearHint() }
    onEChanged: clearHint()

    // ── saving ──
    function saveRec() { sys.writeData("loop", JSON.stringify(rec)) }
    // the game in progress, saved after every move; "" once it is won
    function saveGame() {
        sys.writeData("loop_game", solved || busy || !clues.length ? "" : JSON.stringify({ n: n, diff: diff, clues: clues, sol: sol, e: L.encode(e), hist: hist, hints: hints, el: GS.elapsedSec(Date.now(), startT) }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("loop_game"), function (o) { return L.validGame(o, sizes) })
        if (!o) return false
        n = o.n; diff = o.diff; clues = o.clues; sol = o.sol; e = L.decode(o.e, L.topo(n).E); hist = o.hist; hints = o.hints || 0
        solved = false; startT = GS.startFor(Date.now(), o.el); cnt = L.counts(n, e); clearHint()
        return true
    }
    function loadRec() {
        var o = GS.parse(sys.readData("loop"), function (o) { return o.best && typeof o.best === "object" && GS.isInt(o.solved, 0, 1e9) })
        if (o) rec = o
    }

    // ── playing ──
    function newGame() {
        genDiff = optDiff
        gen = L.generator(optSize, genDiff)
        busy = true; clearHint(); sys.writeData("loop_game", "")
        genTimer.restart()
    }
    // the puzzle is made in slices so the screen stays alive
    Timer { id: genTimer; interval: 40; repeat: true
            onTriggered: if (lp.gen.step(80)) { stop(); lp.begin(lp.gen.puzzle) } }
    function begin(p) {
        n = p.n; diff = genDiff; clues = p.clues; sol = p.sol
        var z = []
        for (var i = 0; i < L.topo(n).E; i++) z.push(0)
        e = L.autoMark(n, clues, z, autoCells, false)
        cnt = L.counts(n, e); hist = []; hints = 0; solved = false; busy = false; startT = Date.now()
        saveGame()
    }
    // sets the new marks (touched: the edges the player just changed, which the auto-marking leaves alone)
    function commit(ne, touched) {
        if (solved || busy) return
        var before = L.encode(e)
        var out = L.autoMark(n, clues, ne, autoCells, autoDots)
        touched.forEach(function (i) { out[i] = ne[i] })
        if (L.encode(out) === before) return
        hist = hist.concat([before]).slice(-60)
        e = out; cnt = L.counts(n, e)
        if (L.isSolved(n, clues, e)) finish()
        saveGame()
    }
    function undo() {
        if (solved || busy || !hist.length) return
        e = L.decode(hist[hist.length - 1], L.topo(n).E); hist = hist.slice(0, -1); cnt = L.counts(n, e); saveGame()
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
    function applyStroke(r) {
        var ne = e.slice(), touched = []
        if (r.kind === "tap") { ne[r.edge] = (ne[r.edge] + 1) % 3; touched = [r.edge] }
        else if (r.kind === "run") {
            var erase = e[r.edges[0]] === 1             // a run that starts on a line rubs lines out
            r.edges.forEach(function (i) { if (!erase) ne[i] = 1; else if (ne[i] === 1) ne[i] = 0 })
            touched = r.edges
        } else if (r.kind === "clear") { ne[r.edge] = 0; touched = [r.edge] }
        else if (r.kind === "strike") { ne[r.edge] = e[r.edge] === 2 ? 0 : 2; touched = [r.edge] }
        else return
        commit(ne, touched)
    }
    property int solvedSecs: 0
    function tickText() { var t = tick; return secText(solved ? solvedSecs : GS.elapsedSec(Date.now(), startT)) }
    Timer { interval: 1000; running: !lp.solved && !lp.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; repeat: true; onTriggered: lp.tick++ }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame() }
    Component.onDestruction: saveGame()

    AppHeader {
        id: hd; title: root.t("Loop")
        note: (lp.solved && lp.hints ? (lp.hints > 1 ? root.t("%1 HINTS", lp.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", lp.rec.best[lp.key()] ? lp.secText(lp.rec.best[lp.key()]) : "–")
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; x: 0; width: 600; font.pixelSize: root.fs(30); color: "#555"
        text: root.t("%1 × %2 · %3", lp.n, lp.n, lp.diffName(lp.diff))
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.right: parent.right; font.pixelSize: root.fs(30); color: lp.solved ? root.green : "#555"
        text: lp.busy ? "" : lp.tickText()
    }

    Item {
        id: board
        x: lp.bx; y: lp.by; width: lp.cs * lp.n; height: lp.cs * lp.n
        visible: !lp.busy
        // halo behind the hinted edges
        Repeater {
            model: lp.hintEdges
            Rectangle {
                readonly property bool hz: modelData < lp.hEdges
                readonly property int hr: hz ? Math.floor(modelData / lp.n) : Math.floor((modelData - lp.hEdges) / (lp.n + 1))
                readonly property int hc: hz ? modelData % lp.n : (modelData - lp.hEdges) % (lp.n + 1)
                x: hc * lp.cs - 14; y: hr * lp.cs - 14
                width: hz ? lp.cs + 28 : 28; height: hz ? 28 : lp.cs + 28
                color: lp.hintBad ? "#f7d0d2" : "#cfe0f7"
            }
        }
        Rectangle { visible: lp.hintCell >= 0; x: (lp.hintCell % lp.n) * lp.cs; y: Math.floor(lp.hintCell / lp.n) * lp.cs; width: lp.cs; height: lp.cs; color: "#cfe0f7" }
        // clue numbers
        Repeater {
            model: lp.clues.length
            Text {
                readonly property int k: lp.clues[index]
                readonly property int have: lp.cnt[index] || 0
                x: (index % lp.n) * lp.cs; y: Math.floor(index / lp.n) * lp.cs; width: lp.cs; height: lp.cs
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                font.family: root.serif; font.pixelSize: root.fs(Math.round(lp.cs * 0.46)); font.weight: Font.DemiBold
                color: lp.showErr && have > k ? root.accent : lp.dimDone && have === k ? "#aaa" : "black"
                text: k >= 0 ? k : ""
            }
        }
        // dots
        Repeater {
            model: (lp.n + 1) * (lp.n + 1)
            Rectangle {
                x: (index % (lp.n + 1)) * lp.cs - width / 2; y: Math.floor(index / (lp.n + 1)) * lp.cs - width / 2
                width: index === lp.hintDot ? 26 : 10; height: width; radius: width / 2
                color: index === lp.hintDot ? root.blue : "#444"
            }
        }
        // edges
        Repeater {
            model: lp.e.length
            Item {
                readonly property int v: lp.e[index]
                readonly property bool hz: index < lp.hEdges
                readonly property int er: hz ? Math.floor(index / lp.n) : Math.floor((index - lp.hEdges) / (lp.n + 1))
                readonly property int ec: hz ? index % lp.n : (index - lp.hEdges) % (lp.n + 1)
                readonly property bool wrong: lp.showErr && ((v === 1 && !lp.sol[index]) || (v === 2 && lp.sol[index] === 1))
                x: ec * lp.cs; y: er * lp.cs; width: hz ? lp.cs : 0; height: hz ? 0 : lp.cs
                Rectangle {
                    visible: parent.v === 1
                    x: -lp.lw / 2; y: -lp.lw / 2
                    width: parent.hz ? lp.cs + lp.lw : lp.lw; height: parent.hz ? lp.lw : lp.cs + lp.lw
                    color: parent.wrong ? root.accent : lp.solved ? root.green : "black"
                }
                Text {
                    visible: parent.v === 2
                    x: parent.hz ? lp.cs / 2 - width / 2 : -width / 2; y: parent.hz ? -height / 2 : lp.cs / 2 - height / 2
                    font.family: "DejaVu Sans"; font.pixelSize: Math.round(lp.cs * 0.36)
                    color: parent.wrong ? root.accent : "#777"; text: "✕"
                }
            }
        }
        InkWipe { id: wipe }
    }

    // finger and pen strokes over the board
    MouseArea {
        id: strokes
        x: board.x - 24; y: board.y - 24; width: board.width + 48; height: board.height + 48
        enabled: !lp.busy && !lp.solved && !opts.shown
        preventStealing: true
        property var pts: []
        property bool pen: false
        property var echoRect: null
        function releaseEcho() { if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null }
        // while the pen is down the panel shows its ink at once (sys.setPenEcho)
        function updateEcho() {
            releaseEcho()
            if (!lp.penOn || width <= 0) return
            var p = mapToItem(null, 0, 0)
            echoRect = [p.x, p.y, width, height]
            sys.setPenEcho(p.x, p.y, width, height)
        }
        onXChanged: Qt.callLater(updateEcho)
        onYChanged: Qt.callLater(updateEcho)
        onWidthChanged: Qt.callLater(updateEcho)
        Connections { target: lp; function onPenOnChanged() { Qt.callLater(strokes.updateEcho) } }
        Component.onCompleted: Qt.callLater(updateEcho)
        Component.onDestruction: releaseEcho()
        onPressed: (m) => { pen = lp.penOn && m.source === Qt.MouseEventNotSynthesized; pts = [{ x: m.x - 24, y: m.y - 24 }] }
        onPositionChanged: (m) => { pts.push({ x: m.x - 24, y: m.y - 24 }) }
        onReleased: {
            var p = pts, wasPen = pen
            pts = []
            root.touch()
            if (wasPen) {
                var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
                p.forEach(function (q) { x0 = Math.min(x0, q.x); y0 = Math.min(y0, q.y); x1 = Math.max(x1, q.x); y1 = Math.max(y1, q.y) })
                wipe.clear(x0, y0, x1, y1)               // redraw there (wipes the pen ink)
            }
            lp.applyStroke(L.readStroke(lp.n, lp.cs, p, wasPen))
        }
        onCanceled: pts = []
    }

    Serif {
        id: msg
        anchors.top: parent.top; anchors.topMargin: lp.by + 800 + 60; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(32); font.weight: lp.solved ? Font.DemiBold : Font.Normal
        color: lp.solved ? root.green : lp.hintText ? "black" : "#777"
        text: lp.busy ? root.t("Making a puzzle…") : lp.solved ? root.t("Solved in %1!", lp.tickText())
              : lp.hintText ? lp.hintText : root.t("Tap an edge: line, cross, empty. Drag along the dots to draw a run.")
    }

    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        readonly property int w: lp.hintOn ? 207 : 276
        Btn { width: parent.w; label: root.t("Undo"); size: 24; dim: lp.solved || lp.busy || !lp.hist.length; onClicked: lp.undo() }
        Btn { width: parent.w; label: root.t("Hint"); size: 24; visible: lp.hintOn; dim: lp.solved || lp.busy; onClicked: lp.showHint() }
        NewBtn { width: parent.w; size: 24; busy: !lp.solved && lp.hist.length > 0; filledWhen: lp.solved; onConfirmed: lp.newGame() }
        Btn { width: parent.w; label: root.t("Options"); size: 24; onClicked: opts.show() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height
        SetChoice { label: root.t("SIZE"); path: "games.loop.size"; dflt: 7; note: root.t("From the next game.")
                    options: [[5, "5 × 5"], [7, "7 × 7"], [10, "10 × 10"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.loop.level"; dflt: "easy"; note: root.t("From the next game. Easy keeps most numbers; Hard may need some guessing.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("AUTO-CROSS FULL NUMBERS"); path: "games.loop.autoCross"; dflt: true; note: root.t("Cross the free sides of a number that has all its lines, and of every 0.") }
        SetToggle { label: root.t("AUTO-CROSS DEAD ENDS"); path: "games.loop.autoDead"; dflt: true; note: root.t("Cross edges that would make a branch or a dead end.") }
        SetToggle { label: root.t("DIM FINISHED NUMBERS"); path: "games.loop.dim"; dflt: true; note: root.t("Grey out a number once it has exactly its lines.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.loop.mistakes"; dflt: false; note: root.t("Marks that disagree with the solution turn red.") }
    }
}
