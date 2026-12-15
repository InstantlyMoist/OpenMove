import QtQuick
import "Islands.js" as IS
import "GameSave.js" as GS
// Islands: every number is an island of that many squares; shade the rest as one sea with no 2 x 2 pool.
Item {
    id: il
    property int n: 7
    property string diff: "easy"
    property var clues: []
    property var sol: []
    property var pm: []               // the player's own marks per square (0 empty, 1 sea, 2 island dot, 3 cleared on purpose)
    property var st: []               // what the board shows: pm plus the automatic marks, worked out again from pm every time
    property var hist: []             // earlier pm, as strings (see IS.encode)
    property bool solved: false
    property bool busy: false         // a puzzle is being made
    property var gen: null
    property string genDiff: "easy"
    property real startT: 0
    property int tick: 0
    property int hints: 0
    property int solvedSecs: 0
    property var rec: ({ best: {}, solved: 0 })
    readonly property var sizes: [5, 7, 9]
    readonly property int cs: Math.floor(800 / n)
    readonly property int bx: Math.floor((858 - cs * n) / 2)
    readonly property int by: 230

    // settings (the size and difficulty count from the next game)
    readonly property int optSize: sizes.indexOf(root.setting("games.islands.size", 7)) >= 0 ? root.setting("games.islands.size", 7) : 7
    readonly property string optDiff: IS.LEVELS[root.setting("games.islands.level", "easy")] ? root.setting("games.islands.level", "easy") : "easy"
    readonly property bool autoDots: root.setting("games.islands.autoDot", true) !== false
    readonly property bool autoWalls: root.setting("games.islands.autoWall", true) !== false
    readonly property bool showErr: root.setting("games.islands.mistakes", false) === true
    readonly property bool showPools: root.setting("games.islands.pools", true) !== false
    readonly property bool showSizes: root.setting("games.islands.sizes", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false

    readonly property var poolCells: showPools ? IS.pools(n, st) : []
    readonly property var have: IS.islandSizes(n, clues, st)

    function diffName(d) { return d === "easy" ? root.t("Easy") : d === "hard" ? root.t("Hard") : root.t("Medium") }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function key() { return n + diff }

    // ── hint ──
    property int hintCell: -1
    property var hintRefs: []
    property bool hintBad: false
    property string hintText: ""
    function clearHint() { hintCell = -1; hintRefs = []; hintBad = false; hintText = ""; hintTimer.stop() }
    function hintReason(h) {
        if (h.kind === "wrong") return root.t("This mark can't be right. Clear it")
        if (h.kind === "reveal") return h.val === 1 ? root.t("Reveal: this square is sea") : root.t("Reveal: this square is island")
        if (h.kind === "done") return root.t("No hint: every square is marked")
        switch (h.why) {
        case "done": return root.t("This island has all its squares, so the squares around it are sea")
        case "between": return root.t("This square would join two islands or make one too big: it is sea")
        case "pool": return root.t("Sea here would close a 2 × 2 pool: this square is island")
        case "only": return root.t("This island can only grow this way: island")
        case "far": return root.t("No number is close enough to reach this square: sea")
        case "exit": return root.t("This sea needs a way to keep going: sea")
        case "full": return root.t("All the sea squares are placed: the rest is island")
        case "wall": return root.t("An island here would cut the sea in two: sea")
        }
        return h.val === 1 ? root.t("Island here would break the puzzle: this square is sea") : root.t("Sea here would break the puzzle: this square is island")
    }
    function showHint() {
        if (solved || busy) return
        var h = IS.hint(n, clues, sol, pm)                  // a wrong mark of the player's own first
        if (h.kind !== "wrong") h = IS.hint(n, clues, sol, st)
        var had = hintText !== ""
        hintCell = h.cell === undefined ? -1 : h.cell
        hintRefs = h.refs || []
        hintBad = h.kind === "wrong"
        hintText = hintReason(h)
        if (!had && h.kind !== "done") { hints++; saveGame() }
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: il.clearHint() }
    onStChanged: clearHint()

    // ── saving ──
    function saveRec() { sys.writeData("islands", JSON.stringify(rec)) }
    // the game in progress, saved after every move; "" once it is won
    function saveGame() {
        sys.writeData("islands_game", solved || busy || !clues.length ? "" : JSON.stringify({ n: n, diff: diff, clues: clues, sol: sol, st: IS.encode(pm), hist: hist, hints: hints, el: GS.elapsedSec(Date.now(), startT) }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("islands_game"), function (o) { return IS.validGame(o, sizes) && GS.isInt(o.hints, 0, 1e6) && GS.isInt(o.el, 0, 1e7) })
        if (!o) return false
        n = o.n; diff = o.diff; clues = o.clues; sol = o.sol; pm = IS.decode(o.st); show(); hist = o.hist; hints = o.hints
        solved = false; startT = GS.startFor(Date.now(), o.el); clearHint()
        return true
    }
    function loadRec() {
        var o = GS.parse(sys.readData("islands"), function (o) { return o.best && typeof o.best === "object" && GS.isInt(o.solved, 0, 1e9) })
        if (o) rec = o
    }

    // ── playing ──
    function newGame() {
        genDiff = optDiff
        gen = IS.generator(optSize, genDiff)
        busy = true; clearHint(); sys.writeData("islands_game", "")
    }
    // the puzzle is made in slices so the screen stays alive (and waits while Options is open)
    Timer { id: genTimer; interval: 40; repeat: true; running: il.busy && !opts.shown
            onTriggered: if (il.gen.step(30)) { stop(); il.begin(il.gen.puzzle) } }
    function begin(p) {
        n = p.n; diff = genDiff; clues = p.clues; sol = p.sol
        pm = IS.zeros(n); show()
        hist = []; hints = 0; solved = false; busy = false; startT = Date.now()
        if (IS.isSolved(n, clues, st)) finish()
        saveGame()
    }

    function show() { st = IS.display(n, clues, pm, autoDots, autoWalls) }
    // a stroke (finger drag or one pen mark) changes squares one by one; it ends as one undo step. Only the player's
    // marks are kept: the automatic ones are worked out again from them, so a square passed on the way through a tap
    // cycle (empty, sea, dot) leaves no automatic mark behind.
    property string before: ""
    function strokeStart() { before = IS.encode(pm) }
    function paint(c, val) {
        if (clues[c] > 0 || st[c] === val) return
        var np = pm.slice(), ne = st.slice()
        np[c] = val === 0 ? 3 : val; ne[c] = val
        pm = np; st = ne
    }
    function strokeEnd() {
        if (IS.encode(pm) === before) return
        show()
        hist = hist.concat([before]).slice(-80)
        if (IS.isSolved(n, clues, st)) finish()
        saveGame()
    }
    // after Options closes: fills in what a newly switched-on automatic option allows
    function resume() {
        if (solved || busy || !clues.length) return
        var old = IS.encode(st)
        show()
        if (IS.encode(st) === old) return
        if (IS.isSolved(n, clues, st)) finish()
        saveGame()
    }
    function undo() {
        if (solved || busy || !hist.length) return
        pm = IS.decode(hist[hist.length - 1]); hist = hist.slice(0, -1); show(); saveGame()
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
    function tickText() { var t = tick; return secText(solved ? solvedSecs : GS.elapsedSec(Date.now(), startT)) }
    Timer { interval: 1000; running: !il.solved && !il.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; repeat: true; onTriggered: il.tick++ }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame() }
    Component.onDestruction: saveGame()

    AppHeader {
        id: hd; title: root.t("Islands")
        note: (il.solved && il.hints ? (il.hints > 1 ? root.t("%1 HINTS", il.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", il.rec.best[il.key()] ? il.secText(il.rec.best[il.key()]) : "–")
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; x: 0; width: 600; font.pixelSize: root.fs(30); color: "#555"
        text: root.t("%1 × %2 · %3", il.n, il.n, il.diffName(il.diff))
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.right: parent.right; font.pixelSize: root.fs(30); color: il.solved ? root.green : "#555"
        text: il.busy ? "" : il.tickText()
    }

    Item {
        id: board
        x: il.bx; y: il.by; width: il.cs * il.n; height: il.cs * il.n
        visible: !il.busy
        Repeater {
            model: il.busy ? 0 : il.n * il.n
            Rectangle {
                readonly property int m: il.st[index] || 0
                readonly property int k: il.clues[index] || 0
                readonly property int got: il.have[index] || 0
                readonly property bool pool: il.poolCells.indexOf(index) >= 0
                readonly property bool wrong: il.showErr && ((m === 1 && il.sol[index] === 0) || (m === 2 && il.sol[index] === 1))
                x: (index % il.n) * il.cs; y: Math.floor(index / il.n) * il.cs; width: il.cs; height: il.cs
                color: index === il.hintCell ? (il.hintBad ? "#f7d0d2" : "#cfe0f7")
                       : m === 1 ? (pool ? "#f4c4c4" : il.solved ? "#cfe6d6" : "#bcd3ef")
                       : k > 0 && il.showSizes && got === k ? "#d6eedc" : "white"
                border.width: wrong ? 6 : 2; border.color: wrong ? root.accent : "#777"
                Rectangle {
                    visible: parent.m === 2
                    anchors.centerIn: parent; width: Math.round(il.cs * 0.24); height: width; radius: width / 2; color: "#222"
                }
                Text {
                    visible: parent.k > 0
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    font.family: root.serif; font.pixelSize: root.fs(Math.round(il.cs * 0.5)); font.weight: Font.DemiBold
                    color: "black"; text: parent.k
                }
                Text {
                    visible: parent.k > 0 && il.showSizes
                    anchors.right: parent.right; anchors.rightMargin: 5; anchors.top: parent.top; anchors.topMargin: 2
                    font.family: root.sans; font.pixelSize: root.fs(Math.max(22, Math.round(il.cs * 0.2)))
                    color: parent.got > parent.k ? root.accent : parent.got === parent.k ? root.green : "#555"
                    text: parent.got
                }
                // ring round the squares the hint talks about
                Rectangle { visible: il.hintRefs.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.blue }
            }
        }
    }

    // finger: tap cycles sea, dot, empty; drag paints the same state over the squares it crosses
    MouseArea {
        id: touch
        x: board.x; y: board.y; width: board.width; height: board.height
        enabled: !il.busy && !il.solved && !opts.shown
        preventStealing: true
        property int target: 0
        property bool on: false
        function cellAt(m) {
            var c = Math.floor(m.x / il.cs), r = Math.floor(m.y / il.cs)
            return c < 0 || r < 0 || c >= il.n || r >= il.n ? -1 : r * il.n + c
        }
        onPressed: (m) => {
            var c = cellAt(m)
            if (c < 0 || il.clues[c] > 0) { on = false; return }
            on = true; il.strokeStart()
            target = ((il.st[c] || 0) + 1) % 3
            il.paint(c, target)
        }
        onPositionChanged: (m) => { var c = cellAt(m); if (on && c >= 0) il.paint(c, target) }
        onReleased: { if (on) { root.touch(); il.strokeEnd() } on = false }
        onCanceled: { if (on) il.strokeEnd(); on = false }
    }
    // pen: a scribble shades sea, a dot marks island, a cross clears
    PenCells {
        mode: "mark"; cellsX: il.n; cellsY: il.n; cellW: il.cs; cellH: il.cs; originX: il.bx; originY: il.by
        active: !il.busy && !il.solved && !opts.shown
        testPick: function () { var o = []; for (var i = 0; i < il.n * il.n && o.length < 3; i++) if (!il.clues[i]) o.push(i); return o }
        onMarked: (c, kind) => { il.strokeStart(); il.paint(c, kind === "fill" ? 1 : kind === "dot" ? 2 : 0); il.strokeEnd() }
    }

    Serif {
        anchors.top: parent.top; anchors.topMargin: il.by + 800 + 60; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(32); font.weight: il.solved ? Font.DemiBold : Font.Normal
        color: il.solved ? root.green : il.hintText ? "black" : "#777"
        text: il.busy ? root.t("Making a puzzle…") : il.solved ? root.t("Solved in %1!", il.tickText())
              : il.hintText ? il.hintText : root.t("Tap a square: sea, island dot, empty. Drag to paint several.")
    }

    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        readonly property int w: il.hintOn ? 207 : 276
        Btn { width: parent.w; label: root.t("Undo"); size: 24; dim: il.solved || il.busy || !il.hist.length; onClicked: il.undo() }
        Btn { width: parent.w; label: root.t("Hint"); size: 24; visible: il.hintOn; dim: il.solved || il.busy; onClicked: il.showHint() }
        NewBtn { width: parent.w; size: 24; busy: !il.solved && il.hist.length > 0; filledWhen: il.solved; onConfirmed: il.newGame() }
        Btn { width: parent.w; label: root.t("Options"); size: 24; onClicked: opts.show() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height
        onClosed: il.resume()
        SetChoice { label: root.t("SIZE"); path: "games.islands.size"; dflt: 7; note: root.t("From the next game.")
                    options: [[5, "5 × 5"], [7, "7 × 7"], [9, "9 × 9"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.islands.level"; dflt: "easy"; note: root.t("From the next game. Easy needs only simple steps; Hard may need you to try a value and see it fail.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("AUTO-DOT SQUARES THAT MUST BE ISLAND"); path: "games.islands.autoDot"; dflt: true; note: root.t("Marks a dot where an island can only grow one way, where sea would close a pool, and on every square left once all the sea is placed.") }
        SetToggle { label: root.t("AUTO-WALL FINISHED ISLANDS"); path: "games.islands.autoWall"; dflt: true; note: root.t("Shades the squares around an island that has all its squares.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.islands.mistakes"; dflt: false; note: root.t("Marks that disagree with the solution get a red border.") }
        SetToggle { label: root.t("HIGHLIGHT 2 × 2 POOLS"); path: "games.islands.pools"; dflt: true; note: root.t("Sea squares that form a 2 × 2 block turn red.") }
        SetToggle { label: root.t("SHOW ISLAND SIZES"); path: "games.islands.sizes"; dflt: true; note: root.t("A small count on each number shows how many squares its island has so far. The square turns green when the island is the right size.") }
    }
}
