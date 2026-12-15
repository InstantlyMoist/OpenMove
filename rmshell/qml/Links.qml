import QtQuick
import "Links.js" as L
import "GameSave.js" as GS
// Links: join each pair of equal numbers with a path. Paths don't cross or branch, and (option) every square is used.
Item {
    id: lk
    property int n: 7
    property string diff: "easy"
    property var dots: []
    property var sol: []
    property var paths: []                 // per pair, the cells of its path (see Links.js)
    property var hist: []                  // earlier states, as strings (see L.encode)
    property bool solved: false
    property bool busy: false              // a puzzle is being made
    property var gen: null
    property string genDiff: "easy"
    property real startT: 0
    property int tick: 0
    property int hints: 0
    property int solvedSecs: 0
    property real pausedAt: 0
    property var rec: ({ best: {}, solved: 0 })
    readonly property int cs: Math.floor(800 / n)
    readonly property int bx: Math.floor((858 - cs * n) / 2)
    readonly property int by: 230
    readonly property int thick: Math.round(cs * 0.36)

    // settings (the size and level count from the next game, the others at once)
    readonly property int optSize: L.SIZES.indexOf(root.setting("games.links.size", 7)) >= 0 ? root.setting("games.links.size", 7) : 7
    readonly property string optDiff: L.LEVELS[root.setting("games.links.level", "easy")] ? root.setting("games.links.level", "easy") : "easy"
    readonly property bool fill: root.setting("games.links.fill", true) !== false
    readonly property bool showCount: root.setting("games.links.count", true) !== false
    readonly property bool showErr: root.setting("games.links.mistakes", false) === true
    readonly property bool autoRoute: root.setting("games.links.auto", false) === true
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool penOn: root.setting("games.pen", true) !== false

    readonly property int joined: L.doneCount(dots, paths)
    readonly property int covered: L.coveredCount(paths)
    readonly property var rects: L.pathRects(paths, n, cs, thick)
    readonly property var wrong: showErr && sol.length ? L.wrongCells(n, sol, paths) : []
    readonly property var owner: L.owners(n, paths)
    readonly property var dotList: {
        var o = []
        dots.forEach(function (d, c) { o.push({ cell: d[0], c: c }); o.push({ cell: d[1], c: c }) })
        return o
    }

    function diffName(d) { return d === "easy" ? root.t("Easy") : d === "hard" ? root.t("Hard") : root.t("Medium") }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function nowT() { return opts.shown && pausedAt ? pausedAt : Date.now() }
    function key() { return n + diff }

    // ── hint: one whole path of the solution ──
    property var hintCells: []
    property string hintText: ""
    function clearHint() { hintCells = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        if (solved || busy) return
        var h = L.hint(n, dots, sol, paths)
        if (!h) { hintCells = []; hintText = root.t("Every path is already right."); hintTimer.restart(); return }
        hints++
        commit(h.paths)
        hintCells = sol[h.c]
        hintText = root.t("Here is the path for the number %1.", h.c + 1)
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: lk.clearHint() }

    // ── saving ──
    function saveRec() { sys.writeData("links", JSON.stringify(rec)) }
    // the game in progress, saved after every move; "" once it is won
    function saveGame() {
        sys.writeData("links_game", solved || busy || !dots.length ? "" : JSON.stringify({ n: n, diff: diff, dots: dots, sol: sol, paths: paths, hist: hist, hints: hints, el: GS.elapsedSec(nowT(), startT) }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("links_game"), L.validGame)
        if (!o) return false
        n = o.n; diff = o.diff; dots = o.dots; sol = o.sol; paths = o.paths; hist = o.hist; hints = o.hints
        solved = false; startT = GS.startFor(Date.now(), o.el); clearHint()
        return true
    }
    function loadRec() {
        var o = GS.parse(sys.readData("links"), function (o) { return o.best && typeof o.best === "object" && GS.isInt(o.solved, 0, 1e9) })
        if (o) rec = o
    }

    // ── playing ──
    function newGame() {
        genDiff = optDiff
        gen = L.generator(optSize, genDiff)
        busy = true; clearHint(); sys.writeData("links_game", "")
    }
    // the puzzle is made in slices so the screen stays alive (and waits while the options are open)
    Timer { id: genTimer; interval: 40; repeat: true; running: lk.busy && !opts.shown
            onTriggered: if (lk.gen.step(20000)) lk.begin(lk.gen.puzzle) }
    function begin(p) {
        n = p.n; diff = genDiff; dots = p.dots; sol = p.sol
        paths = L.emptyPaths(p.dots.length)
        hist = []; hints = 0; solved = false; busy = false; startT = Date.now()
        saveGame()
    }
    // takes np as the new paths (after the automatic completing, if on) and keeps the old ones for Undo
    function commit(np, noAuto) {
        if (solved || busy) return
        if (autoRoute && !noAuto) np = L.autoComplete(n, dots, np)
        var before = L.encode(paths)
        if (L.encode(np) === before) return
        hist = hist.concat([before]).slice(-60)
        paths = np
        recheck()
        saveGame()
    }
    function recheck() {
        if (!solved && L.isSolved(n, dots, paths, fill)) finish()
    }
    // the options may now allow a step: complete lone routes, and notice a win that needed the squares filled
    function openOptions() { pausedAt = Date.now(); opts.show() }
    function resume() {
        if (pausedAt) { startT += Date.now() - pausedAt; pausedAt = 0 }
        if (solved || busy) return
        commit(paths)
        recheck()
        saveGame()
    }
    function undo() {
        if (solved || busy || !hist.length) return
        paths = L.decode(hist[hist.length - 1], dots.length); hist = hist.slice(0, -1); clearHint(); saveGame()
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
    function tickText() { var t = tick; return secText(solved ? solvedSecs : GS.elapsedSec(nowT(), startT)) }
    Timer { interval: 1000; running: !lk.solved && !lk.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; repeat: true; onTriggered: lk.tick++ }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame() }
    Component.onDestruction: saveGame()

    AppHeader {
        id: hd; title: root.t("Links")
        note: (lk.solved && lk.hints ? (lk.hints > 1 ? root.t("%1 HINTS", lk.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", lk.rec.best[lk.key()] ? lk.secText(lk.rec.best[lk.key()]) : "–")
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; x: 0; width: 600; font.pixelSize: root.fs(30); color: "#555"
        text: lk.busy ? "" : root.t("%1 × %2 · %3", lk.n, lk.n, lk.diffName(lk.diff))
    }
    Serif {
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.right: parent.right; font.pixelSize: root.fs(30); color: lk.solved ? root.green : "#555"
        text: lk.busy ? "" : lk.tickText()
    }

    Item {
        id: board
        x: lk.bx; y: lk.by; width: lk.cs * lk.n; height: lk.cs * lk.n
        visible: !lk.busy
        // squares: tinted by the path that covers them
        Repeater {
            model: lk.n * lk.n
            Rectangle {
                readonly property int who: lk.owner[index] === undefined ? -1 : lk.owner[index]
                x: (index % lk.n) * lk.cs; y: Math.floor(index / lk.n) * lk.cs; width: lk.cs; height: lk.cs
                color: who >= 0 ? L.TINTS[who] : "white"; border.color: "#bbb"; border.width: 1
            }
        }
        Repeater {
            model: lk.rects
            Rectangle { x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h; color: L.COLOURS[modelData.c] }
        }
        // the path a hint showed
        Repeater {
            model: lk.hintCells
            Rectangle { x: (modelData % lk.n) * lk.cs + 3; y: Math.floor(modelData / lk.n) * lk.cs + 3; width: lk.cs - 6; height: lk.cs - 6
                        color: "transparent"; border.color: root.blue; border.width: 4 }
        }
        // squares that differ from the solution
        Repeater {
            model: lk.wrong
            Rectangle { x: (modelData % lk.n) * lk.cs + 2; y: Math.floor(modelData / lk.n) * lk.cs + 2; width: lk.cs - 4; height: lk.cs - 4
                        color: "transparent"; border.color: root.accent; border.width: 4 }
        }
        Repeater {
            model: lk.dotList
            Rectangle {
                readonly property int dia: Math.round(lk.cs * 0.72)
                x: (modelData.cell % lk.n) * lk.cs + (lk.cs - dia) / 2; y: Math.floor(modelData.cell / lk.n) * lk.cs + (lk.cs - dia) / 2
                readonly property int pc: modelData && modelData.c >= 0 ? modelData.c : 0
                readonly property bool ring: pc >= 8
                width: dia; height: dia; radius: pc >= 16 ? Math.round(dia * 0.16) : dia / 2; color: ring ? "white" : L.COLOURS[pc]
                border.color: L.COLOURS[pc]; border.width: ring ? Math.max(4, Math.round(dia * 0.14)) : 0
                Text {
                    anchors.centerIn: parent; text: modelData.c + 1; color: parent.ring ? L.COLOURS[parent.pc] : "white"
                    font.family: root.serif; font.weight: Font.DemiBold; font.pixelSize: root.fs(Math.round(lk.cs * 0.4))
                }
            }
        }
        InkWipe { id: wipe }
    }

    // finger and pen strokes over the board
    MouseArea {
        id: strokes
        x: board.x; y: board.y; width: board.width; height: board.height
        enabled: !lk.busy && !lk.solved && !opts.shown
        preventStealing: true
        property bool pen: false
        property int pressCell: -1
        property int pathOf: -1                  // the pair being drawn, -1 until the pointer leaves the first square
        property var before: []
        property var base: []                    // the paths when the drag began (after the first path was cut back)
        property var drawn: []
        property var box: [0, 0, 0, 0]           // the area the pen touched, for wiping its ink
        property var echoRect: null
        function cellAt(m) {
            var c = Math.floor(m.x / lk.cs), r = Math.floor(m.y / lk.cs)
            return c < 0 || r < 0 || c >= lk.n || r >= lk.n ? -1 : r * lk.n + c
        }
        function releaseEcho() { if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null }
        // while the pen is down the panel shows its ink at once (sys.setPenEcho)
        function updateEcho() {
            releaseEcho()
            if (!lk.penOn || width <= 0) return
            var p = mapToItem(null, 0, 0)
            echoRect = [p.x, p.y, width, height]
            sys.setPenEcho(p.x, p.y, width, height)
        }
        onXChanged: Qt.callLater(updateEcho)
        onYChanged: Qt.callLater(updateEcho)
        onWidthChanged: Qt.callLater(updateEcho)
        Connections { target: lk; function onPenOnChanged() { Qt.callLater(strokes.updateEcho) } }
        Component.onCompleted: Qt.callLater(updateEcho)
        Component.onDestruction: releaseEcho()
        onPressed: (m) => {
            pen = lk.penOn && m.source === Qt.MouseEventNotSynthesized
            pressCell = cellAt(m); pathOf = -1; before = lk.paths; drawn = lk.paths
            box = [m.x, m.y, m.x, m.y]
            lk.clearHint()
        }
        onPositionChanged: (m) => {
            box = [Math.min(box[0], m.x), Math.min(box[1], m.y), Math.max(box[2], m.x), Math.max(box[3], m.y)]
            var cell = cellAt(m)
            if (pressCell < 0 || cell < 0) return
            if (pathOf < 0) {
                if (cell === pressCell) return
                var d = L.startDrag(lk.n, lk.dots, lk.paths, pressCell)
                if (!d) { pressCell = -1; return }
                pathOf = d.c; drawn = d.paths; base = d.paths
            }
            var p = drawn[pathOf], steps = L.route(lk.n, p[p.length - 1], cell)
            for (var i = 0; i < steps.length; i++) {
                var np = L.stepTo(lk.n, lk.dots, drawn, pathOf, steps[i])
                if (np === drawn) break
                drawn = np
            }
            drawn = L.restoreCuts(lk.n, base, drawn, pathOf)               // backing off gives back what was cut
            if (drawn !== lk.paths) lk.paths = drawn
        }
        onReleased: {
            root.touch()
            if (pen) wipe.clear(box[0], box[1], box[2], box[3])             // redraw there (wipes the pen ink)
            var start = before, tapped = pathOf < 0 && pressCell >= 0, made = drawn, c = pathOf, cell = pressCell
            pathOf = -1; pressCell = -1
            lk.paths = start
            if (c >= 0) lk.commit(L.tidy(made))
            else if (tapped && lk.owner[cell] >= 0) {                         // a tap on a path takes it away
                var np = L.copyPaths(start)
                np[lk.owner[cell]] = []
                lk.commit(np, true)                                       // no auto-complete: it would draw the path again
            }
        }
        onCanceled: { lk.paths = before; pathOf = -1; pressCell = -1 }
    }

    Serif {
        id: count
        visible: lk.showCount && !lk.busy
        anchors.top: parent.top; anchors.topMargin: lk.by + 800 + 14; width: 858; horizontalAlignment: Text.AlignHCenter
        font.pixelSize: root.fs(30); color: lk.joined === lk.dots.length ? root.green : "#555"
        text: root.t("%1 of %2 pairs joined", lk.joined, lk.dots.length)
    }
    Serif {
        id: msg
        anchors.top: parent.top; anchors.topMargin: lk.by + 800 + 64; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(32); font.weight: lk.solved ? Font.DemiBold : Font.Normal
        color: lk.solved ? root.green : lk.hintText ? "black" : "#777"
        text: lk.busy ? root.t("Making a puzzle…") : lk.solved ? root.t("Solved in %1!", lk.tickText())
              : lk.hintText ? lk.hintText
              : lk.fill && lk.joined === lk.dots.length ? root.t("Every pair is joined, but some squares are still empty.")
              : root.t("Drag from a number to its twin. Tap a path to remove it.")
    }

    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        readonly property int w: lk.hintOn ? 207 : 276
        Btn { width: parent.w; label: root.t("Undo"); size: 24; dim: lk.solved || lk.busy || !lk.hist.length; onClicked: lk.undo() }
        Btn { width: parent.w; label: root.t("Hint"); size: 24; visible: lk.hintOn; dim: lk.solved || lk.busy; onClicked: lk.showHint() }
        NewBtn { width: parent.w; size: 24; busy: !lk.solved && lk.hist.length > 0; filledWhen: lk.solved; onConfirmed: lk.newGame() }
        Btn { width: parent.w; label: root.t("Options"); size: 24; onClicked: lk.openOptions() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: lk.resume()
        SetChoice { label: root.t("SIZE"); path: "games.links.size"; dflt: 7; note: root.t("From the next game.")
                    options: [[5, "5 × 5"], [7, "7 × 7"], [9, "9 × 9"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.links.level"; dflt: "easy"; note: root.t("From the next game.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("FILL EVERY SQUARE"); path: "games.links.fill"; dflt: true; note: root.t("The puzzle is solved only when the paths cover the whole grid. Off: joining all the pairs is enough.") }
        SetToggle { label: root.t("SHOW PAIRS JOINED"); path: "games.links.count"; dflt: true; note: root.t("Counts the pairs that are joined under the grid.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.links.mistakes"; dflt: false; note: root.t("Squares where a path differs from the solution get a red frame.") }
        SetToggle { label: root.t("AUTO-COMPLETE LONE ROUTES"); path: "games.links.auto"; dflt: false; note: root.t("A pair with only one route left through empty squares is joined for you.") }
    }
}
