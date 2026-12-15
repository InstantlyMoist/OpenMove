import QtQuick
import "Regions.js" as L
import "GameSave.js" as GS
// Regions: fill every cell with a number; each connected group of equal numbers has exactly that many cells.
Item {
    id: rg
    property int n: 6
    property string level: "easy"
    property var clues: []            // the given numbers (0 = none)
    property var sol: []              // the solution (for mistakes and hints)
    property var vals: []             // the grid as played (0 = empty)
    property var hist: []             // earlier grids as strings, for Undo
    property int sel: -1              // the selected cell
    property bool solved: false
    property bool busy: false         // a puzzle is being made
    property var gen: null
    property string genLevel: "easy"
    property int hints: 0
    property real startT: 0
    property real pausedAt: 0         // when the options opened (their time is not played time)
    property real now: 0              // ticks once a second while playing
    property int doneSecs: 0
    property var rec: ({ best: {}, solved: 0 })
    readonly property int cs: Math.floor(810 / n)
    readonly property int bx: Math.floor((858 - cs * n) / 2)
    readonly property int by: 250
    readonly property var grp: L.groups(n, vals)
    readonly property string recKey: n + level

    // options (size and level count from the next game)
    readonly property bool autoOn: root.setting("games.regions.autoFill", true) !== false
    readonly property bool showSizes: root.setting("games.regions.sizes", true) !== false
    readonly property bool showErr: root.setting("games.regions.mistakes", false) === true
    readonly property bool warnBig: root.setting("games.regions.warnBig", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false

    readonly property string levelName: level === "easy" ? root.t("Easy") : level === "medium" ? root.t("Medium") : root.t("Hard")
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    readonly property int secs: solved ? doneSecs : GS.elapsedSec(Math.max(now, startT), startT)
    // the group a cell is in has all its cells
    function isDone(i) { var g = grp.id[i]; return g >= 0 && grp.cells[g].length === vals[i] }
    function isBig(i) { var g = grp.id[i]; return g >= 0 && grp.cells[g].length > vals[i] }
    // thickness of the line between two neighbouring cells (a finished group gets a heavier outline)
    function edgeW(a, b) { return !vals[a] || !vals[b] || vals[a] === vals[b] ? 0 : isDone(a) || isDone(b) ? 9 : 5 }

    // ── hint ──
    property var hintCells: []
    property var hintFrom: []
    property bool hintBad: false
    property string hintText: ""
    function clearHint() { hintCells = []; hintFrom = []; hintBad = false; hintText = ""; hintTimer.stop() }
    onValsChanged: clearHint()
    function showHint() {
        if (busy || solved) return
        var h = L.hint(n, clues, vals, sol), had = hintText !== ""
        hintCells = h.cells; hintFrom = h.from; hintBad = h.kind === "wrong"
        if (h.kind === "wrong") hintText = root.t("This number can't be right. Clear it")
        else if (h.kind === "forced") hintText = h.why === "one" ? root.t("This group is too small and has only one place to grow: here")
                                                 : root.t("The empty cells beside this group are just enough to finish it: fill them")
        else if (h.kind === "reveal") hintText = root.t("Reveal: this cell holds a %1", h.value)
        else hintText = root.t("No hint: every cell is filled")
        if (!had && h.kind !== "done") { hints++; saveGame() }
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: rg.clearHint() }

    // ── saving ──
    function saveRec() { sys.writeData("regions", JSON.stringify(rec)) }
    // the game in progress, saved after every move (written empty once it is solved)
    function saveGame() {
        sys.writeData("regions_game", solved || busy || !clues.length ? "" : JSON.stringify({ n: n, level: level, clues: clues, sol: sol, vals: L.encode(vals), hist: hist, hints: hints, el: GS.elapsedSec(Date.now(), startT) }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("regions_game"), function (o) { return L.valid(o) && GS.isInt(o.hints, 0, 1e6) && GS.isInt(o.el, 0, 1e7) })
        if (!o) return false
        n = o.n; level = o.level; clues = o.clues; sol = o.sol; vals = L.decode(o.vals); hist = o.hist || []; hints = o.hints
        solved = false; busy = false; sel = -1; startT = GS.startFor(Date.now(), o.el); now = Date.now()
        return true
    }
    function loadRec() {
        var o = GS.parse(sys.readData("regions"), function (o) { return o.best && typeof o.best === "object" && GS.isInt(o.solved, 0, 1e9) })
        if (o) rec = o
    }

    // ── playing ──
    function newGame() {
        var size = root.setting("games.regions.size", 6)
        n = L.SIZES.indexOf(size) >= 0 ? size : 6
        var lv = root.setting("games.regions.level", "easy")
        genLevel = L.LEVELS.indexOf(lv) >= 0 ? lv : "easy"
        gen = L.generator(n, genLevel)
        busy = true; solved = false; sel = -1; hist = []; vals = []; clearHint(); sys.writeData("regions_game", "")
    }
    // the puzzle is made in slices so the screen stays alive (it waits while the options are open)
    Timer { interval: 20; repeat: true; running: rg.busy && !opts.shown
            onTriggered: if (rg.gen.step(40)) rg.begin(rg.gen.puzzle) }
    function begin(p) {
        level = genLevel; clues = p.clues; sol = p.sol; hints = 0; hist = []; solved = false
        startT = Date.now(); now = startT
        vals = autoOn ? L.autoFill(n, clues) : clues.slice()
        busy = false
        finishIfSolved()
        saveGame()
    }
    function finishIfSolved() {
        if (solved || busy || !L.isSolved(n, vals)) return
        solved = true; sel = -1
        doneSecs = Math.max(1, GS.elapsedSec(Date.now(), startT))
        var best = {}
        for (var k in rec.best) best[k] = rec.best[k]
        if (!best[recKey] || doneSecs < best[recKey]) best[recKey] = doneSecs
        rec = { best: best, solved: rec.solved + 1 }
        saveRec()
    }
    // puts number v (0 clears) in the selected cell; every change goes through here, so Undo and saving see it
    function enter(v) {
        if (solved || busy || opts.shown || sel < 0 || clues[sel] || vals[sel] === v) return
        var h = hist.slice(-99); h.push(L.encode(vals)); hist = h
        var a = vals.slice()
        a[sel] = v
        vals = autoOn ? L.autoFill(n, a) : a
        finishIfSolved()
        saveGame()
    }
    // the options were closed: forced cells may now be filled
    function resume() {
        if (pausedAt) { startT += Date.now() - pausedAt; pausedAt = 0; now = Date.now() }
        if (solved || busy || !autoOn) return
        var a = L.autoFill(n, vals)
        if (L.encode(a) === L.encode(vals)) return
        vals = a
        finishIfSolved()
        saveGame()
    }
    function undo() {
        if (solved || busy || !hist.length) return
        vals = L.decode(hist[hist.length - 1])
        hist = hist.slice(0, -1)
        saveGame()
    }
    Timer { interval: 1000; repeat: true; running: !rg.solved && !rg.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; onTriggered: rg.now = Date.now() }
    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame() }
    Component.onDestruction: saveGame()

    AppHeader {
        id: hd; title: root.t("Regions")
        note: (rg.solved && rg.hints ? (rg.hints > 1 ? root.t("%1 HINTS", rg.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", rg.rec.best[rg.recKey] ? rg.secText(rg.rec.best[rg.recKey]) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: rg.solved ? root.green : "black"
        text: rg.busy ? root.t("Making a puzzle…") : rg.solved ? root.t("Solved in %1!", rg.secText(rg.secs)) : root.t("%1 × %2 · %3 · %4", rg.n, rg.n, rg.levelName, rg.secText(rg.secs))
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Each group of equal numbers has as many cells as its number.")
    }

    Item {
        id: board
        x: rg.bx; y: rg.by; width: rg.cs * rg.n; height: rg.cs * rg.n
        visible: !rg.busy; clip: true
        Repeater {
            model: rg.busy ? 0 : rg.n * rg.n
            Rectangle {
                readonly property int v: rg.vals[index] || 0
                readonly property bool given: rg.clues[index] > 0
                readonly property bool bad: rg.showErr && v > 0 && !given && v !== rg.sol[index]
                x: (index % rg.n) * rg.cs; y: Math.floor(index / rg.n) * rg.cs; width: rg.cs; height: rg.cs
                color: rg.warnBig && rg.isBig(index) ? "#f7d0d2" : rg.hintFrom.indexOf(index) >= 0 ? "#cfe0f7" : rg.isDone(index) ? "#d6eedc" : index === rg.sel ? "#d9e6f7" : "white"
                border.width: 1; border.color: "#aaa"
                // the group count sits top-left: then the number moves down and shrinks a little to keep clear of it
                Text {
                    anchors.fill: parent; anchors.topMargin: Math.floor(rg.cs * (cnt.visible ? 0.26 : 0))
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    font.family: root.sans; font.pixelSize: root.fs(Math.floor(rg.cs * (cnt.visible ? 0.42 : 0.5))); font.weight: parent.given ? Font.Bold : Font.Normal
                    color: parent.bad ? root.accent : parent.given ? "black" : root.blue
                    text: parent.v ? parent.v : ""
                }
                // how many cells the group has, out of how many it needs
                Text {
                    id: cnt
                    readonly property int g: rg.grp.id[index]
                    visible: rg.showSizes && g >= 0 && rg.grp.cells[g][0] === index && !rg.isDone(index)
                    x: 4; y: 2
                    font.family: root.sans; font.pixelSize: root.fs(Math.max(22, Math.floor(rg.cs * 0.2)))
                    color: rg.isBig(index) ? root.accent : "#444"
                    text: g >= 0 ? rg.grp.cells[g].length + "/" + parent.v : ""
                }
                MouseArea { anchors.fill: parent; enabled: !rg.busy && !rg.solved && !opts.shown; onClicked: rg.sel = index }
            }
        }
        // lines between different numbers
        Repeater {
            model: rg.busy ? 0 : rg.n * rg.n
            Item {
                readonly property int w1: index % rg.n < rg.n - 1 ? rg.edgeW(index, index + 1) : 0
                readonly property int w2: index < rg.n * (rg.n - 1) ? rg.edgeW(index, index + rg.n) : 0
                x: (index % rg.n) * rg.cs; y: Math.floor(index / rg.n) * rg.cs; width: rg.cs; height: rg.cs
                Rectangle { visible: parent.w1 > 0; x: rg.cs - parent.w1 / 2; y: -parent.w1 / 2; width: parent.w1; height: rg.cs + parent.w1; color: "black" }
                Rectangle { visible: parent.w2 > 0; x: -parent.w2 / 2; y: rg.cs - parent.w2 / 2; width: rg.cs + parent.w2; height: parent.w2; color: "black" }
            }
        }
        Rectangle { anchors.fill: parent; color: "transparent"; border.width: 4; border.color: "black" }
        // the selected cell and the hinted cells
        Rectangle {
            visible: rg.sel >= 0
            x: (rg.sel % rg.n) * rg.cs; y: Math.floor(rg.sel / rg.n) * rg.cs; width: rg.cs; height: rg.cs
            color: "transparent"; border.width: 6; border.color: root.blue
        }
        Repeater {
            model: rg.hintCells
            Rectangle {
                x: (modelData % rg.n) * rg.cs; y: Math.floor(modelData / rg.n) * rg.cs; width: rg.cs; height: rg.cs
                color: "transparent"; border.width: 10; border.color: rg.hintBad ? root.accent : root.blue
            }
        }
        PenCells {
            mode: "digit"; cellsX: rg.n; cellsY: rg.n; cellW: rg.cs; cellH: rg.cs; active: !rg.busy && !rg.solved && !opts.shown
            testPick: function () { for (var i = 0; i < rg.n * rg.n; i++) if (!rg.clues[i]) return [i]; return [0] }
            onTapped: (c) => rg.sel = c
            onWritten: (c, v) => { rg.sel = c; rg.enter(v) }
            onCleared: (c) => { rg.sel = c; rg.enter(0) }
        }
    }

    // number keys
    Grid {
        anchors.horizontalCenter: parent.horizontalCenter; y: rg.by + rg.cs * rg.n + 28; columns: 5; spacing: 12
        Repeater {
            model: 10
            Btn {
                width: 160; label: index < 9 ? index + 1 : root.t("Clear"); size: index < 9 ? 40 : 28
                dim: rg.solved || rg.busy || rg.sel < 0 || rg.clues[rg.sel] > 0
                filled: index < 9 && rg.sel >= 0 && rg.vals[rg.sel] === index + 1
                onClicked: rg.enter(index < 9 ? index + 1 : 0)
            }
        }
    }
    Serif {
        anchors.bottom: bar.top; anchors.bottomMargin: 24; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(30); color: rg.hintBad ? root.accent : rg.hintText ? "black" : "#777"
        text: rg.hintText ? rg.hintText : rg.sel < 0 && !rg.solved && !rg.busy ? root.t("Tap a cell, then a number. Or write the number in the cell with the pen.") : ""
    }
    Row {
        id: bar
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        readonly property int w: rg.hintOn ? 207 : 276
        Btn { width: bar.w; label: root.t("Undo"); size: 24; dim: rg.solved || rg.busy || !rg.hist.length; onClicked: rg.undo() }
        Btn { width: bar.w; label: root.t("Hint"); size: 24; visible: rg.hintOn; dim: rg.solved || rg.busy; onClicked: rg.showHint() }
        NewBtn { width: bar.w; size: 24; busy: !rg.solved && rg.hist.length > 0; filledWhen: rg.solved; onConfirmed: rg.newGame() }
        Btn { width: bar.w; label: root.t("Options"); size: 24; onClicked: opts.show() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: rg.resume()
        onShownChanged: if (shown && !rg.solved && !rg.busy) rg.pausedAt = Date.now()
        SetChoice { label: root.t("SIZE"); path: "games.regions.size"; dflt: 6; note: root.t("From the next game.")
                    options: [[6, "6 × 6"], [8, "8 × 8"], [10, "10 × 10"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.regions.level"; dflt: "easy"; note: root.t("From the next game. Easy has small groups and many numbers; Hard has groups of up to 9.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("AUTO-FILL FORCED CELLS"); path: "games.regions.autoFill"; dflt: true
                    note: root.t("When a group that is too small has only one place to grow, or only just enough room, those cells are filled for you.") }
        SetToggle { label: root.t("SHOW GROUP SIZES"); path: "games.regions.sizes"; dflt: true
                    note: root.t("A small count in the corner of each unfinished group: cells so far out of the cells it needs.") }
        SetToggle { label: root.t("HIGHLIGHT TOO-BIG GROUPS"); path: "games.regions.warnBig"; dflt: true
                    note: root.t("A group with more cells than its number turns pink.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.regions.mistakes"; dflt: false
                    note: root.t("Numbers that differ from the solution turn red.") }
    }
}
