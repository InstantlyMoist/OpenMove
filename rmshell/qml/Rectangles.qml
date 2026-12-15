import QtQuick
import "Rectangles.js" as L
import "GameSave.js" as GS
// Rectangles: cut the grid into rectangles, each holding one number equal to its area.
Item {
    id: rw
    property int n: 6
    property string level: "easy"
    property var clues: []
    property var sol: []              // the solution's rectangles (for mistakes and hints)
    property var rects: []            // drawn rectangles [r0, c0, r1, c1]
    property var hist: []             // earlier states of rects, for Undo
    property bool solved: false
    property int hints: 0
    property real startT: 0
    property real now: 0              // ticks once a second while playing
    property int doneSecs: 0
    property var rec: ({})
    property var dragA: null          // cell where the drag began (row, col), or null
    property var dragB: null
    property var hintRect: null
    property string hintText: ""
    property bool busy: false         // a puzzle is being made
    property var gen: null
    property string genLevel: "easy"

    // options read when a game starts or a move is made (see the notes in the panel)
    readonly property bool showMistakes: root.setting("games.rectangles.showMistakes", false) === true
    readonly property bool colourDone: root.setting("games.rectangles.colour", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property int cs: Math.floor(810 / n)
    readonly property int bx: Math.floor((858 - cs * n) / 2)
    readonly property int by: 250
    readonly property var tints: ["#d6eedc", "#fbe8bf", "#d9e6f7", "#f5d9d9", "#e8dcf0", "#d8eeee"]
    readonly property var bad: showMistakes ? L.wrongOnes(rects, sol) : []
    readonly property string levelName: level === "easy" ? root.t("Easy") : level === "medium" ? root.t("Medium") : root.t("Hard")
    readonly property string recKey: n + "_" + level

    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    readonly property int secs: solved ? doneSecs : GS.elapsedSec(Math.max(now, startT), startT)
    function clearHint() { hintRect = null; hintText = "" }
    onRectsChanged: clearHint()

    function saveRec() { sys.writeData("rectangles", JSON.stringify(rec)) }
    // the game in progress, saved after every move (written empty once it is solved)
    function saveGame() {
        sys.writeData("rectangles_game", solved || busy || !clues.length ? "" : JSON.stringify({ n: n, level: level, clues: clues, sol: sol, rects: rects, hist: hist, hints: hints, el: secs }))
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("rectangles_game"), L.valid)
        if (!o) return false
        n = o.n; level = o.level; clues = o.clues; sol = o.sol; rects = o.rects; hints = o.hints || 0
        hist = o.hist || []; solved = false; busy = false; startT = GS.startFor(Date.now(), o.el); now = Date.now()
        return true
    }
    function auto(list) {
        return L.autoFill(n, clues, list, root.setting("games.rectangles.autoOnes", true) !== false, root.setting("games.rectangles.autoSingle", false) === true)
    }
    function newGame() {
        var size = root.setting("games.rectangles.size", 6)
        n = L.SIZES.indexOf(size) >= 0 ? size : 6
        var lv = root.setting("games.rectangles.level", "easy")
        genLevel = L.LEVELS.indexOf(lv) >= 0 ? lv : "easy"
        gen = L.generator(n, genLevel)
        busy = true; solved = false; hist = []; rects = []; clearHint(); sys.writeData("rectangles_game", "")
        genTimer.restart()
    }
    // the puzzle is made in slices so the screen stays alive
    Timer { id: genTimer; interval: 20; repeat: true
            onTriggered: if (rw.gen.step(40)) { stop(); rw.begin(rw.gen.puzzle) } }
    function begin(p) {
        level = genLevel; clues = p.clues; sol = p.sol; hints = 0; hist = []; solved = false
        startT = Date.now(); now = startT
        rects = auto([])
        busy = false
        finishIfSolved()
        saveGame()
    }
    function finishIfSolved() {
        if (solved || busy || !L.isSolved(n, clues, rects)) return
        solved = true
        doneSecs = Math.max(1, GS.elapsedSec(Date.now(), startT))
        var r = rec[recKey] || { solved: 0, best: 0 }
        var z = {}
        for (var k in rec) z[k] = rec[k]
        z[recKey] = { solved: r.solved + 1, best: (!r.best || doneSecs < r.best) ? doneSecs : r.best }
        rec = z
        saveRec()
    }
    // every change to the drawing goes through here, so Undo and saving see it
    function commit(list) {
        var h = hist.slice(-199); h.push(rects); hist = h
        rects = list
        finishIfSolved()
        saveGame()
    }
    function undo() {
        if (solved || busy || !hist.length) return
        rects = hist[hist.length - 1]
        hist = hist.slice(0, -1)
        saveGame()
    }
    function cellAt(x, y) {
        return { r: Math.max(0, Math.min(n - 1, Math.floor(y / cs))), c: Math.max(0, Math.min(n - 1, Math.floor(x / cs))) }
    }
    // a drag from one corner cell to the other: draws (replacing what it covers); a tap removes the rectangle under it, or draws a single cell
    function finishDrag() {
        var a = dragA, b = dragB
        dragA = null; dragB = null
        if (solved || !a || !b) return
        if (a.r === b.r && a.c === b.c) {
            var at = L.rectAt(rects, a.r, a.c)
            if (at >= 0) commit(rects.filter(function (r, i) { return i !== at }))
            else commit(auto(L.addRect(rects, [a.r, a.c, a.r, a.c])))
            return
        }
        commit(auto(L.addRect(rects, L.rect(a.r, a.c, b.r, b.c))))
    }
    function showHint() {
        if (busy || solved) return
        var h = L.hint(n, clues, rects, sol)
        if (h.kind === "none") return
        if (!hintText) { hints++; saveGame() }
        hintRect = h.rect
        // t: "This rectangle can't be right. Remove it"  // t: "Only one rectangle fits this number: draw it"  // t: "Reveal: this rectangle belongs here"
        hintText = root.t(h.kind === "wrong" ? "This rectangle can't be right. Remove it" : h.kind === "forced" ? "Only one rectangle fits this number: draw it" : "Reveal: this rectangle belongs here")
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: rw.clearHint() }
    Timer { interval: 1000; repeat: true; running: !rw.solved && !rw.busy && !opts.shown && root.setting("games.liveTimer", true) !== false; onTriggered: rw.now = Date.now() }
    Component.onCompleted: {
        rec = GS.parse(sys.readData("rectangles"), function (o) { return typeof o === "object" }) || {}
        if (!restoreGame()) newGame()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: root.t("Rectangles")
        note: (rw.solved && rw.hints ? (rw.hints > 1 ? root.t("%1 HINTS", rw.hints) : root.t("1 HINT")) + " · " : "") + root.t("BEST %1", rec[rw.recKey] ? rw.secText(rec[rw.recKey].best) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: rw.solved ? root.green : "black"
        text: rw.busy ? root.t("Making a puzzle…") : rw.solved ? root.t("Solved in %1!", rw.secText(rw.secs)) : rw.hintText ? rw.hintText : root.t("%1 × %2 · %3 · %4", rw.n, rw.n, rw.levelName, rw.secText(rw.secs))
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
        font.pixelSize: root.fs(26); color: "#777"
        text: root.t("Drag corner to corner. Each rectangle holds one number: its area. Tap one to remove it.")
    }

    Item {
        id: board
        x: rw.bx; y: rw.by; width: rw.cs * rw.n; height: rw.cs * rw.n
        visible: !rw.busy
        Repeater {
            model: rw.n * rw.n
            Rectangle {
                x: (index % rw.n) * rw.cs; y: Math.floor(index / rw.n) * rw.cs; width: rw.cs; height: rw.cs
                color: "white"; border.width: 1; border.color: "#aaa"
            }
        }
        Repeater {
            model: rw.rects
            Rectangle {
                readonly property var r: modelData
                readonly property bool done: L.isDone(rw.n, rw.clues, r)
                readonly property bool wrong: rw.bad[index] === true
                x: r[1] * rw.cs; y: r[0] * rw.cs; width: (r[3] - r[1] + 1) * rw.cs; height: (r[2] - r[0] + 1) * rw.cs
                color: done ? (rw.colourDone ? rw.tints[index % rw.tints.length] : "#f4f4f4") : "#e6e6e6"
                border.width: wrong ? 8 : 5; border.color: wrong ? root.accent : "black"
                Text {
                    visible: parent.done
                    anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
                    text: "✓"; font.family: "DejaVu Sans"; font.pixelSize: Math.floor(rw.cs * 0.3); color: root.green
                }
            }
        }
        Rectangle {
            visible: rw.dragA !== null && rw.dragB !== null
            readonly property var d: rw.dragA && rw.dragB ? L.rect(rw.dragA.r, rw.dragA.c, rw.dragB.r, rw.dragB.c) : [0, 0, 0, 0]
            x: d[1] * rw.cs; y: d[0] * rw.cs; width: (d[3] - d[1] + 1) * rw.cs; height: (d[2] - d[0] + 1) * rw.cs
            color: "#d9e6f7"; opacity: 0.8; border.width: 6; border.color: root.blue
        }
        Rectangle {
            visible: rw.hintRect !== null
            readonly property var h: rw.hintRect || [0, 0, 0, 0]
            x: h[1] * rw.cs; y: h[0] * rw.cs; width: (h[3] - h[1] + 1) * rw.cs; height: (h[2] - h[0] + 1) * rw.cs
            color: "transparent"; border.width: 10; border.color: root.blue
        }
        Repeater {
            model: rw.n * rw.n
            Text {
                x: (index % rw.n) * rw.cs; y: Math.floor(index / rw.n) * rw.cs; width: rw.cs; height: rw.cs
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                font.family: root.sans; font.pixelSize: root.fs(Math.floor(rw.cs * 0.46)); font.weight: Font.Bold
                text: rw.clues[index] ? rw.clues[index] : ""
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: !rw.busy && !opts.shown
            onPressed: (m) => { var c = rw.cellAt(m.x, m.y); rw.dragA = c; rw.dragB = c }
            onPositionChanged: (m) => { if (rw.dragA) rw.dragB = rw.cellAt(m.x, m.y) }
            onReleased: rw.finishDrag()
            onCanceled: { rw.dragA = null; rw.dragB = null }
        }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        NewBtn { width: 207; size: 24; busy: rw.hist.length > 0 && !rw.solved; filledWhen: rw.solved; onConfirmed: rw.newGame() }
        Btn { width: 207; label: root.t("Undo"); size: 24; dim: !rw.hist.length || rw.solved; onClicked: rw.undo() }
        Btn { width: 207; label: root.t("Hint"); size: 24; visible: rw.hintOn && !rw.solved && !rw.busy; onClicked: rw.showHint() }
        Btn { width: 207; label: root.t("Options"); size: 24; onClicked: opts.show() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height
        SetChoice { label: root.t("SIZE"); path: "games.rectangles.size"; dflt: 6; note: root.t("From the next game.")
                    options: [[6, "6 × 6"], [8, "8 × 8"], [10, "10 × 10"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.rectangles.level"; dflt: "easy"; note: root.t("From the next game.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("AUTO-FILL THE 1s"); path: "games.rectangles.autoOnes"; dflt: true
                    note: root.t("Every 1 gets its own single-cell rectangle as the game starts and after each move.") }
        SetToggle { label: root.t("AUTO-COMPLETE A RECTANGLE"); path: "games.rectangles.autoSingle"; dflt: false
                    note: root.t("When only one shape can still fit a number, it is drawn for you. A big help.") }
        SetToggle { label: root.t("SHOW MISTAKES"); path: "games.rectangles.showMistakes"; dflt: false
                    note: root.t("Rectangles that are not part of the solution get a red outline.") }
        SetToggle { label: root.t("COLOUR FINISHED RECTANGLES"); path: "games.rectangles.colour"; dflt: true
                    note: root.t("A rectangle with the right area and one number is tinted and gets a check.") }
    }
}
