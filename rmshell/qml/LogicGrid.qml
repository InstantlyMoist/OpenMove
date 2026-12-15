import QtQuick
import "LogicGrid.js" as L
import "GameSave.js" as GS
// Logic Grid: work out who owns what from the clues. The grid has a block for every pair of categories;
// tap a cell to cross it out, tick it (the two items go together) or clear it.
Item {
    id: lg
    property var p: null              // the puzzle (see LogicGrid.js generator)
    property var st: []               // per cell: 0 empty, 1 tick, 2 cross
    property var done: []             // per clue: struck out
    property var hist: []             // earlier states of st, as strings
    property bool solved: false
    property bool busy: false         // a puzzle is being made
    property var gen: null
    property string view: "grid"      // "grid" or "clues"
    property int gpage: 0
    property int cpage: 0
    property real startT: 0
    property real pausedAt: 0
    property int tick: 0
    property int hints: 0
    property int solvedSecs: 0
    property var rec: ({ best: {}, solved: 0 })

    readonly property int nc: p ? p.K : 3
    readonly property int ni: p ? p.N : 4

    // settings (the level and theme count from the next game)
    readonly property string optLevel: L.LEVELS[root.setting("games.logicgrid.level", "easy")] ? root.setting("games.logicgrid.level", "easy") : "easy"
    readonly property string optTheme: L.themeByKey(root.setting("games.logicgrid.theme", "random")) ? root.setting("games.logicgrid.theme", "random") : "random"
    readonly property bool autoCross: root.setting("games.logicgrid.autoCross", true) !== false
    readonly property bool autoTick: root.setting("games.logicgrid.autoTick", false) === true
    readonly property bool showErr: root.setting("games.logicgrid.mistakes", false) === true
    readonly property bool hintOn: root.setting("games.hints", true) !== false

    // layout: the grid shows the blocks of some columns (categories c0..c1) and all the rows above them
    readonly property int leftW: 112
    readonly property int topH: 104
    readonly property int gridY: 400
    readonly property int bottomY: 1480
    // cells are at least 80 px; what doesn't fit goes on more pages (columns first, then rows)
    readonly property var lay: L.pageLayout(nc, ni, 858 - leftW, bottomY - gridY, 80, 96)
    readonly property int pages: lay.list.length
    readonly property var pg: lay.list[Math.min(gpage, pages - 1)]
    readonly property int c0: pg.c0
    readonly property int c1: pg.c1
    readonly property int r0: pg.r0
    readonly property int r1: pg.r1
    readonly property int rowsShown: r1 - r0 + 1
    readonly property int cs: lay.cs
    readonly property var pageCells: pageList(c0, c1, r0, r1, ni, cs)
    readonly property int clueRowH: 92
    readonly property int clueY: 300 + nc * 36 + 16
    readonly property int cluesPerPage: Math.floor((bottomY - clueY) / clueRowH)
    readonly property int cluePages: p ? Math.max(1, Math.ceil(p.clues.length / cluesPerPage)) : 1
    readonly property int clueRows: p ? Math.max(0, Math.min(cluesPerPage, p.clues.length - cpage * cluesPerPage)) : 0

    function pageList(a, b, ra, rb, n, size) {
        var out = []
        for (var c = a; c <= b; c++) for (var r = ra; r <= Math.min(rb, c - 1); r++) for (var i = 0; i < n; i++) for (var j = 0; j < n; j++)
            out.push({ idx: L.cellIndex(nc, n, r, i, c, j), x: (c - a) * n * size + j * size, y: (r - ra) * n * size + i * size })
        return out
    }
    function pageOfCell(idx) {
        var o = L.cellOf(nc, ni, idx)
        for (var k = 0; k < lay.list.length; k++) {
            var q = lay.list[k]
            if (o.c >= q.c0 && o.c <= q.c1 && o.r >= q.r0 && o.r <= q.r1) return k
        }
        return 0
    }
    function diffName(d) { return d === "easy" ? root.t("Easy") : d === "hard" ? root.t("Hard") : root.t("Medium") }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function tickText() { var t = tick; return secText(solved ? solvedSecs : GS.elapsedSec(Date.now(), startT)) }
    function esc(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }

    // ── names and clue sentences ──
    function orderLabel(th, i) {
        if (th.order === "house") return root.t("House %1", i + 1)
        if (th.order === "table") return root.t("Table %1", i + 1)
        if (th.order === "stall") return root.t("Stall %1", i + 1)
        if (th.order === "seat") return root.t("Seat %1", i + 1)
        return String(p.base + i)
    }
    function itemName(id) {
        var c = Math.floor(id / ni), i = id % ni, th = L.themeByKey(p.theme)
        return c === 0 ? orderLabel(th, i) : root.t(th.cats[p.cats[c - 1]].items[p.items[c - 1][i]])
    }
    function catTitle(c) { var th = L.themeByKey(p.theme); return c === 0 ? root.t(th.orderName) : root.t(th.cats[p.cats[c - 1]].name) }
    function catNames(c) {
        var out = []
        for (var i = 0; i < ni; i++) out.push(itemName(c * ni + i))
        return out.join(", ")
    }
    function clueHtml(cl) {
        var v = cl.v.map(function (id) { return "<b>" + esc(itemName(id)) + "</b>" })
        var time = L.themeByKey(p.theme).time, r = cl.d === 1
        switch (cl.k) {
        case L.SAME: return root.t("%1 and %2 go together.", v[0], v[1])
        case L.DIFF: return root.t("%1 and %2 do not go together.", v[0], v[1])
        case L.EITHER: return root.t("%1 goes with either %2 or %3.", v[0], v[1], v[2])
        case L.SPLIT: return root.t("Of %1 and %2, one goes with %3 and the other with %4.", v[0], v[1], v[2], v[3])
        case L.NEITHER: return root.t("Neither %1 nor %2 goes with %3.", v[0], v[1], v[2])
        case L.LEFT:
            if (time) return r ? root.t("The trip with %1 comes right after the trip with %2.", v[1], v[0]) : root.t("The trip with %1 comes right before the trip with %2.", v[0], v[1])
            return r ? root.t("%1 is directly right of %2.", v[1], v[0]) : root.t("%1 is directly left of %2.", v[0], v[1])
        case L.BEFORE:
            if (time) return r ? root.t("The trip with %1 comes later than the trip with %2.", v[1], v[0]) : root.t("The trip with %1 comes earlier than the trip with %2.", v[0], v[1])
            return r ? root.t("%1 is somewhere right of %2.", v[1], v[0]) : root.t("%1 is somewhere left of %2.", v[0], v[1])
        }
        return time ? root.t("The trips with %1 and %2 are one year apart.", v[0], v[1]) : root.t("%1 is next to %2.", v[0], v[1])
    }

    // ── hint ──
    property int hintCell: -1
    property int hintClue: -1
    property string hintText: ""
    function clearHint() { hintCell = -1; hintClue = -1; hintText = ""; hintTimer.stop() }
    function hintMessage(h) {
        if (h.kind === "done") return root.t("No hint: nothing is left to find.")
        var it = L.cellItems(nc, ni, h.cell), a = itemName(it[0]), b = itemName(it[1]), same = h.val === 1
        if (h.kind === "wrong") return root.t("This mark can't be right. Clear it.")
        if (h.kind === "marks") return same ? root.t("Your marks leave only this answer: %1 and %2 go together.", a, b)
                                            : root.t("Your marks rule this out: %1 and %2 do not go together.", a, b)
        if (h.kind === "clue") return same ? root.t("Clue %1 settles it: %2 and %3 go together.", h.clue + 1, a, b)
                                           : root.t("Clue %1 settles it: %2 and %3 do not go together.", h.clue + 1, a, b)
        if (h.kind === "combo") return same ? root.t("Clue %1 helps decide this: %2 and %3 go together.", h.clue + 1, a, b)
                                            : root.t("Clue %1 helps decide this: %2 and %3 do not go together.", h.clue + 1, a, b)
        return root.t("Reveal: %1 and %2 go together.", a, b)
    }
    function showHint() {
        if (solved || busy) return
        var h = L.hint(p, st), had = hintText !== ""
        hintCell = h.cell !== undefined ? h.cell : -1
        hintClue = h.clue !== undefined ? h.clue : -1
        hintText = hintMessage(h)
        if (hintCell >= 0) gpage = pageOfCell(hintCell)
        if (h.kind === "wrong" || h.kind === "marks" || h.kind === "reveal") view = "grid"
        if (hintClue >= 0) cpage = Math.floor(hintClue / cluesPerPage)
        if (!had && h.kind !== "done") { hints++; saveGame() }
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: lg.clearHint() }
    onStChanged: clearHint()

    // ── saving ──
    function saveRec() { sys.writeData("logicgrid", JSON.stringify(rec)) }
    // the game in progress, saved after every move; "" once it is won
    function saveGame() {
        sys.writeData("logicgrid_game", solved || busy || !p ? "" : JSON.stringify({
            level: p.level, K: p.K, N: p.N, theme: p.theme, cats: p.cats, items: p.items, base: p.base, sol: p.sol, clues: p.clues,
            done: done, st: L.encode(st), hist: hist, hints: hints, el: GS.elapsedSec(opts.shown && pausedAt ? pausedAt : Date.now(), startT) }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("logicgrid_game"), L.validGame)
        if (!o) return false
        p = { level: o.level, K: o.K, N: o.N, theme: o.theme, cats: o.cats, items: o.items, base: o.base, sol: o.sol, clues: o.clues }
        st = L.decode(o.st); done = o.done.map(function (d) { return d === true }); hist = o.hist; hints = GS.isInt(o.hints, 0, 1e6) ? o.hints : 0
        solved = false; startT = GS.startFor(Date.now(), o.el); gpage = 0; cpage = 0; clearHint()
        return true
    }
    function loadRec() {
        var o = GS.parse(sys.readData("logicgrid"), function (o) { return o.best && typeof o.best === "object" && GS.isInt(o.solved, 0, 1e9) })
        if (o) rec = o
    }

    // ── playing ──
    function newGame() {
        gen = L.generator(optLevel, optTheme)
        busy = true; clearHint(); sys.writeData("logicgrid_game", "")
    }
    // the puzzle is made in slices so the screen stays alive
    Timer { interval: 40; repeat: true; running: lg.busy && !opts.shown
            onTriggered: if (lg.gen.step(40)) lg.begin(lg.gen.puzzle) }
    function begin(pz) {
        p = pz
        var z = []
        for (var i = 0; i < L.cellCount(pz.K, pz.N); i++) z.push(0)
        st = z; done = pz.clues.map(function () { return false }); hist = []; hints = 0; solved = false; busy = false
        view = "grid"; gpage = 0; cpage = 0; startT = Date.now()
        saveGame()
    }
    // sets the new marks (touched: the cells the player just changed) and adds the automatic ones
    function commit(ns, touched) {
        if (solved || busy) return
        var out = L.autoFix(ns, nc, ni, touched, { cross: autoCross, tick: autoTick }), before = L.encode(st)
        if (L.encode(out) === before) return
        hist = hist.concat([before]).slice(-60)
        st = out
        if (L.isSolved(st, p.sol, nc, ni)) finish()
        saveGame()
    }
    function tapCell(idx) {
        var ns = st.slice()
        ns[idx] = ns[idx] === 0 ? 2 : ns[idx] === 2 ? 1 : 0
        commit(ns, [idx])
    }
    // the pen: a cross is a cross, a dot or a scribble is a tick; the same mark again clears
    function penMark(idx, kind) {
        var want = kind === "cross" ? 2 : 1, ns = st.slice()
        ns[idx] = ns[idx] === want ? 0 : want
        commit(ns, [idx])
    }
    function undo() {
        if (solved || busy || !hist.length) return
        st = L.decode(hist[hist.length - 1]); hist = hist.slice(0, -1); saveGame()
    }
    function toggleClue(i) {
        var d = done.slice()
        d[i] = !d[i]
        done = d; saveGame()
    }
    function finish() {
        solved = true
        var secs = Math.max(1, GS.elapsedSec(Date.now(), startT)), best = {}
        solvedSecs = secs
        for (var k in rec.best) best[k] = rec.best[k]
        if (!best[p.level] || secs < best[p.level]) best[p.level] = secs
        rec = { best: best, solved: rec.solved + 1 }
        saveRec(); saveGame()
    }
    // the clock stands still while the options are open
    function openOptions() { pausedAt = Date.now(); opts.show() }
    function resume() {
        startT += Date.now() - pausedAt
        if (autoTick && !solved && !busy) commit(st.slice(), [])    // the option may now allow a step
    }
    Timer { interval: 1000; running: !lg.solved && !lg.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; repeat: true; onTriggered: lg.tick++ }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame() }
    Component.onDestruction: saveGame()

    AppHeader {
        id: hd; title: root.t("Logic Grid")
        note: (lg.solved && lg.hints ? (lg.hints > 1 ? root.t("%1 HINTS", lg.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", lg.p && lg.rec.best[lg.p.level] ? lg.secText(lg.rec.best[lg.p.level]) : "–")
    }
    Row {
        id: info; y: 126; height: 76; spacing: 24
        Serif { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(30); color: "#555"
                text: lg.p ? root.t("%1 · %2 × %3", lg.diffName(lg.p.level), lg.nc, lg.ni) : "" }
        Serif { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(30); color: lg.solved ? root.green : "#555"
                text: lg.busy ? "" : lg.tickText() }
    }
    Btn {
        anchors.right: parent.right; y: 126; width: 240; height: 76; size: 24
        visible: !lg.busy && (lg.view === "grid" ? lg.pages : lg.cluePages) > 1
        label: root.t("Page %1/%2 ›", (lg.view === "grid" ? lg.gpage : lg.cpage) + 1, lg.view === "grid" ? lg.pages : lg.cluePages)
        onClicked: if (lg.view === "grid") lg.gpage = (lg.gpage + 1) % lg.pages; else lg.cpage = (lg.cpage + 1) % lg.cluePages
    }
    Serif {
        y: 208; width: 858; height: 84; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 20
        font.pixelSize: root.fs(30); font.weight: lg.solved ? Font.DemiBold : Font.Normal
        color: lg.solved ? root.green : lg.hintText ? "black" : "#777"
        text: lg.busy ? root.t("Making a puzzle…") : lg.solved ? root.t("Solved in %1!", lg.tickText())
              : lg.hintText ? lg.hintText : root.t("Tap a cell: cross, tick, empty. Strike out the clues you have used.")
    }

    // ── the grid ──
    Item {
        id: board
        x: lg.leftW; y: lg.gridY; width: lg.cs * lg.ni * (lg.c1 - lg.c0 + 1); height: lg.cs * lg.ni * lg.rowsShown
        visible: lg.view === "grid" && !lg.busy && lg.p !== null
        Repeater {
            model: lg.view === "grid" && lg.p ? lg.pageCells : []
            Rectangle {
                readonly property int v: lg.st[modelData.idx] || 0
                readonly property bool wrong: lg.showErr && v !== 0 && (v === 1) !== L.truth(lg.p.sol, lg.nc, lg.ni, modelData.idx)
                x: modelData.x; y: modelData.y; width: lg.cs; height: lg.cs
                color: modelData.idx === lg.hintCell ? "#cfe0f7" : wrong ? "#f7d0d2" : "white"
                border.width: 1; border.color: "#aaa"
                Text {
                    anchors.centerIn: parent; visible: parent.v !== 0
                    font.family: "DejaVu Sans"; font.pixelSize: Math.round(lg.cs * (parent.v === 1 ? 0.62 : 0.5)); font.weight: parent.v === 1 ? Font.Bold : Font.Normal
                    color: parent.wrong ? root.accent : parent.v === 1 ? root.green : "#777"
                    text: parent.v === 1 ? "✓" : "✕"
                }
                MouseArea { anchors.fill: parent; onClicked: lg.tapCell(modelData.idx) }
            }
        }
        // heavy lines around each block
        Repeater {
            model: lg.view === "grid" && lg.p ? lg.c1 * (lg.c1 + 1) / 2 : 0
            Rectangle {
                readonly property int c: Math.floor((Math.sqrt(8 * index + 1) - 1) / 2) + 1     // blocks (r, c) of every c, in order
                readonly property int r: index - c * (c - 1) / 2
                visible: c >= lg.c0 && c <= lg.c1 && r >= lg.r0 && r <= lg.r1
                x: (c - lg.c0) * lg.ni * lg.cs; y: (r - lg.r0) * lg.ni * lg.cs; width: lg.ni * lg.cs; height: lg.ni * lg.cs
                color: "transparent"; border.width: 3; border.color: "black"
            }
        }
        // column names (written upwards) and row names
        Repeater {
            model: lg.view === "grid" && lg.p ? (lg.c1 - lg.c0 + 1) * lg.ni : 0
            Text {
                x: index * lg.cs; y: -4; width: lg.topH - 8; height: lg.cs; rotation: -90; transformOrigin: Item.TopLeft
                verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14
                font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.DemiBold
                text: lg.itemName((lg.c0 + Math.floor(index / lg.ni)) * lg.ni + index % lg.ni)
            }
        }
        Repeater {
            model: lg.view === "grid" && lg.p ? lg.rowsShown * lg.ni : 0
            Text {
                x: -lg.leftW; y: index * lg.cs; width: lg.leftW - 8; height: lg.cs; horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14
                font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.DemiBold
                text: lg.itemName(lg.r0 * lg.ni + index)
            }
        }
        PenCells {
            mode: "mark"; cellsX: (lg.c1 - lg.c0 + 1) * lg.ni; cellsY: lg.rowsShown * lg.ni; cellW: lg.cs; cellH: lg.cs
            active: lg.view === "grid" && !lg.solved && !opts.shown
            function cellAt(c) {                     // the grid cell under pen cell c, or -1 in the empty corner
                var col = c % cellsX, row = Math.floor(c / cellsX), cc = lg.c0 + Math.floor(col / lg.ni), r = lg.r0 + Math.floor(row / lg.ni)
                return r < cc ? L.cellIndex(lg.nc, lg.ni, r, row % lg.ni, cc, col % lg.ni) : -1
            }
            testPick: function () { var o = []; for (var c = 0; c < cellsX * cellsY && o.length < 3; c++) if (cellAt(c) >= 0) o.push(c); return o }
            onMarked: (c, kind) => { var idx = cellAt(c); if (idx >= 0) lg.penMark(idx, kind) }
        }
    }

    // ── the clues ──
    Item {
        id: cluePane
        y: 300; width: 858; height: lg.bottomY - 300
        visible: lg.view === "clues" && !lg.busy && lg.p !== null
        Column {
            Repeater {
                model: cluePane.visible ? lg.nc : 0
                Serif { width: 858; height: 36; elide: Text.ElideRight; font.pixelSize: root.fs(26); color: "#555"
                        text: root.t("%1: %2", lg.catTitle(index), lg.catNames(index)) }
            }
        }
        Item {
            y: lg.clueY - 300; width: 858; height: lg.clueRowH * lg.cluesPerPage
            Repeater {
                model: cluePane.visible ? lg.clueRows : 0
                Rectangle {
                    readonly property int ci: lg.cpage * lg.cluesPerPage + index
                    readonly property bool struck: lg.done[ci] === true
                    y: index * lg.clueRowH; width: 858; height: lg.clueRowH
                    color: ci === lg.hintClue ? "#cfe0f7" : "white"
                    Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: "#ccc" }
                    Text { x: 0; width: 56; height: parent.height; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                           font.family: root.sans; font.pixelSize: root.fs(24); color: "#777"; text: parent.ci + 1 }
                    Rectangle {
                        x: 74; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52; radius: 8; color: "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; visible: parent.parent.struck; font.family: "DejaVu Sans"; font.pixelSize: 40; color: root.green; text: "✓" }
                    }
                    Text {
                        x: 144; width: 858 - 144; height: parent.height - 8; anchors.verticalCenter: parent.verticalCenter
                        verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; textFormat: Text.StyledText
                        fontSizeMode: Text.Fit; minimumPixelSize: 18
                        font.family: root.serif; font.pixelSize: root.fs(30); font.strikeout: parent.struck
                        color: parent.struck ? "#999" : "black"
                        text: lg.p ? lg.clueHtml(lg.p.clues[parent.ci]) : ""
                    }
                    MouseArea { anchors.fill: parent; onClicked: lg.toggleClue(parent.ci) }
                }
            }
            PenCells {
                mode: "mark"; cellsX: 1; cellsY: Math.max(1, lg.clueRows); cellW: 858; cellH: lg.clueRowH; classSize: 60
                active: lg.view === "clues" && !opts.shown
                testPick: function () { var o = []; for (var c = 0; c < lg.clueRows && o.length < 3; c++) o.push(c); return o }
                onMarked: (c, kind) => lg.toggleClue(lg.cpage * lg.cluesPerPage + c)
            }
        }
    }

    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        readonly property int w: Math.floor((858 - 10 * (lg.hintOn ? 4 : 3)) / (lg.hintOn ? 5 : 4))
        Btn { width: parent.w; label: root.t("Undo"); size: 22; dim: lg.solved || lg.busy || !lg.hist.length; onClicked: lg.undo() }
        Btn { width: parent.w; label: root.t("Hint"); size: 22; visible: lg.hintOn; dim: lg.solved || lg.busy; onClicked: lg.showHint() }
        Btn { width: parent.w; label: lg.view === "grid" ? root.t("Clues") : root.t("Grid"); size: 22; filled: lg.view === "clues"; dim: lg.busy
              onClicked: lg.view = lg.view === "grid" ? "clues" : "grid" }
        NewBtn { width: parent.w; size: 22; busy: !lg.solved && lg.hist.length > 0; filledWhen: lg.solved; onConfirmed: lg.newGame() }
        Btn { width: parent.w; label: root.t("Options"); size: 22; onClicked: lg.openOptions() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: lg.resume()
        SetChoice { label: root.t("LEVEL"); path: "games.logicgrid.level"; dflt: "easy"; note: root.t("From the next game.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("THEME"); path: "games.logicgrid.theme"; dflt: "random"; note: root.t("From the next game.")
                    options: [["random", root.t("Random")], ["neighbours", root.t("Neighbours")], ["holiday", root.t("Holiday")], ["cafe", root.t("Café")], ["fair", root.t("Fair##market")], ["club", root.t("Club")]] }
        SetToggle { label: root.t("AUTO-CROSS ROW AND COLUMN"); path: "games.logicgrid.autoCross"; dflt: true; note: root.t("A tick crosses out the rest of its row and column in that block.") }
        SetToggle { label: root.t("AUTO-TICK THE LAST CELL"); path: "games.logicgrid.autoTick"; dflt: false; note: root.t("When a row or column has one open cell left, it is ticked for you.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.logicgrid.mistakes"; dflt: false; note: root.t("Marks that disagree with the solution turn red.") }
    }
}
