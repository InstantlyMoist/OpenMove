import QtQuick
import "Go.js" as G
import "GoProblems.js" as P
// Go on 9x9, 13x13 and 19x19: against the tablet or two players on one tablet, plus life-and-death problems.
// Tap a point once to preview the stone, tap it again to place it (no stones placed by mis-taps).
Item {
    id: go
    readonly property real side: 858
    property string view: "menu"          // menu | game | problems | problem
    property int n: 9
    readonly property real cell: side / n
    property var b: G.newBoard(9)
    property int turn: 1
    property int ko: -1
    property int passes: 0
    property var caps: [0, 0]             // stones captured by black, by white
    property int me: 1                    // the colour the player takes against the tablet
    property bool vsAI: true
    property int last: -1
    property bool over: false
    property bool resigned: false
    property var dead: []
    property var est: null                // territory estimate while playing
    property var score: null              // area score with the dead stones removed, once the game is over
    property var hist: []
    property int moveNo: 0
    property string msg: ""
    property var rec: ({ w: 0, l: 0 })
    property int counted: 0               // result added to rec for the current finished game: +1 win, -1 loss, 0 none
    property int preview: -1
    property int rev: 0
    property bool hasSaved: false
    property int strength: 1             // 0 easy, 1 normal, 2 strong (kept in config.json)
    property bool youBlack: true
    readonly property var strengthNames: ["Easy", "Normal", "Strong"]   // t: "Easy"  // t: "Normal"  // t: "Strong"
    readonly property var strengthMs: [600, 1500, 2600]

    // problems
    property bool probMode: false
    property int pIdx: 0
    property var pRegion: []
    property var done: []
    property int pPage: 0
    property int pStage: 0                // 0 playing, 1 solved, 2 wrong
    readonly property int pPerPage: 7

    function cx() { return G.ctx(n) }
    function touch() { rev++ }
    function pointAt(x, y) {
        var c = Math.min(n - 1, Math.max(0, Math.floor(x / cell))), r = Math.min(n - 1, Math.max(0, Math.floor(y / cell)))
        return r * n + c
    }
    function save() {
        if (probMode) return
        sys.writeData("gogame", JSON.stringify({ n: n, b: b, turn: turn, ko: ko, passes: passes, caps: caps, me: me, vsAI: vsAI,
                                                 last: last, over: over, resigned: resigned, dead: dead, moveNo: moveNo, rec: rec, counted: counted }))
        hasSaved = !over
    }
    function refreshScore() { score = over ? G.scoreWithDead(cx(), b, dead) : null }
    function snap() {
        var h = hist.slice()
        h.push({ b: b, turn: turn, ko: ko, passes: passes, caps: caps, last: last, moveNo: moveNo })
        if (h.length > 60) h.shift()
        hist = h
    }
    function newGame(size, vs, youBlackSide) {
        n = size; b = G.newBoard(size); turn = 1; ko = -1; passes = 0; caps = [0, 0]; last = -1
        over = false; resigned = false; counted = 0; dead = []; est = null; score = null; hist = []; moveNo = 0; msg = ""; preview = -1
        vsAI = vs; me = youBlackSide ? 1 : 2; probMode = false; view = "game"
        save(); touch()
        if (vsAI && turn !== me) aiTimer.restart()
    }
    function loadSaved() {
        try {
            var o = JSON.parse(sys.readData("gogame") || "null")
            return (o && o.b && o.b.length === o.n * o.n) ? o : null
        } catch (e) { return null }
    }
    function resume() {
        var o = loadSaved()
        if (!o) return false
        n = o.n; b = o.b; turn = o.turn; ko = o.ko; passes = o.passes; caps = o.caps; me = o.me; vsAI = o.vsAI !== false
            last = o.last; over = !!o.over; resigned = !!o.resigned; dead = o.dead || []; moveNo = o.moveNo || 0
            rec = o.rec || rec; counted = o.counted || 0; hist = []; est = null; msg = ""; preview = -1; probMode = false; view = "game"
        refreshScore(); touch()
        if (!over && vsAI && turn !== me) aiTimer.restart()
        return true
    }
    function play(i) {
        var t = b.slice(), r = G.place(cx(), t, i, turn, ko)
        if (!r) {
            msg = i === ko ? root.t("Not allowed: that is the ko. Play somewhere else first.") : root.t("Not allowed: a stone with no liberties.")
            touch(); return false
        }
        snap()
        var cp = caps.slice(); cp[turn - 1] += r.cap
        b = t; ko = r.ko; caps = cp; last = i; passes = 0; est = null; moveNo++
        turn = 3 - turn; msg = ""
        save(); touch()
        return true
    }
    function doPass() {
        if (over) return
        snap()
        passes++; ko = -1; last = -1; est = null; moveNo++
        var who = turn
        turn = 3 - turn
        msg = (vsAI ? (who === me ? root.t("You passed.") : root.t("The tablet passed.")) : (who === 1 ? root.t("Black passed.") : root.t("White passed.")))
        if (passes >= 2) finish()
        else { save(); touch(); if (vsAI && turn !== me) aiTimer.restart() }
    }
    // Two passes: estimate the territory, mark the dead groups, and count the result.
    function finish() {
        var o = G.ownership(cx(), b, turn, ko, 700, Math.random)
        dead = G.deadStones(cx(), b, o.own)
        over = true; est = null
        refreshScore()
        if (vsAI) {
            var iWin = me === 1 ? score.margin > 0 : score.margin < 0
            rec = { w: rec.w + (iWin ? 1 : 0), l: rec.l + (iWin ? 0 : 1) }
            counted = iWin ? 1 : -1
        }
        msg = root.t("Tap a stone group to mark it dead or alive, then count.")
        save(); touch()
    }
    function resign() {
        if (over) return
        over = true; resigned = true; dead = []; est = null; score = null
        rec = { w: rec.w, l: rec.l + 1 }; counted = -1
        msg = ""; save(); touch()
    }
    readonly property bool canUndo: { for (var i = 0; i < hist.length; i++) if (!vsAI || hist[i].turn === me) return true; return false }
    function undo() {
        if (over || !hist.length) return
        var h = hist.slice(), s = null
        if (vsAI) { while (h.length) { var c = h.pop(); if (c.turn === me) { s = c; break } } }
        else s = h.pop()
        if (!s) return
        b = s.b; turn = s.turn; ko = s.ko; passes = s.passes; caps = s.caps; last = s.last; moveNo = s.moveNo
        hist = h; preview = -1; est = null; msg = ""
        save(); touch()
        if (vsAI && turn !== me) aiTimer.restart()
    }
    function estimate() {
        if (over) return
        msg = ""; est = G.ownership(cx(), b, turn, ko, 900, Math.random).own; touch()
    }
    function tap(i) {
        if (probMode) return tapProblem(i)
        if (over) {
            if (b[i] === 0) return
            var grp = G.group(cx(), b, i).s, d = dead.slice(), on = d.indexOf(i) >= 0
            if (on) d = d.filter(function (x) { return grp.indexOf(x) < 0 })
            else d = d.concat(grp)
            dead = d; refreshScore()
            if (vsAI && !resigned && score && counted !== 0) {
                var win = me === 1 ? score.margin > 0 : score.margin < 0, nc = win ? 1 : -1
                if (nc !== counted) rec = { w: rec.w + nc, l: rec.l - nc }
                counted = nc
            }
            save(); touch()
            return
        }
        if (vsAI && turn !== me) return
        if (b[i] !== 0) return
        if (preview === i) {
            preview = -1
            if (play(i) && vsAI && turn !== me) aiTimer.restart()
            return
        }
        preview = i; est = null
        msg = root.t("Tap the same point again to place the stone.")
        touch()
    }
    function aiTurn() {
        if (over || (vsAI && turn === me)) return
        if (probMode) return probReply()
        var r = G.genMove(cx(), b, turn, ko, strengthMs[strength], passes === 1, moveNo, Math.random)
        if (r.mv < 0) { doPass(); return }
        if (!play(r.mv)) doPass()
    }
    Timer { id: aiTimer; interval: 350; onTriggered: go.aiTurn() }
    Timer { id: replyTimer; interval: 500; onTriggered: go.probReply() }

    // ---- problems ----
    function probStart(idx) {
        replyTimer.stop()
        var list = P.PROBLEMS
        pIdx = idx
        var p = list[idx]
        n = p.n; b = P.board(p); turn = p.to; me = p.to; ko = -1; passes = 0; caps = [0, 0]; last = -1
        over = false; resigned = false; dead = []; est = null; score = null; hist = []; moveNo = 0; preview = -1
        probMode = true; vsAI = true; pStage = 0; view = "problem"
        pRegion = G.region(cx(), b, 1)
        msg = ""
        touch()
    }
    function markDone() {
        if (done.indexOf(pIdx) < 0) done = done.concat([pIdx])
        sys.writeData("goprob", JSON.stringify({ done: done }))
    }
    function probRule(p) {
        return p.goal === "capture" ? root.t("Black to play. Capture all the white stones.")
                                    : root.t("Black to play. Make the black stones live (two eyes).")
    }
    function tapProblem(i) {
        if (pStage !== 0 || turn !== me || b[i] !== 0) return
        if (preview !== i) {
            preview = i; msg = root.t("Tap the same point again to place the stone."); touch(); return
        }
        preview = -1
        var p = P.PROBLEMS[pIdx]
        var ok = G.isWinningMove(cx(), b, me, p.goal, p.depth, pRegion, ko, i)
        if (!ok) {
            play(i)
            pStage = 2; msg = root.t("Wrong. That move does not solve it. Tap Retry to try again."); touch(); return
        }
        play(i)
        if (G.terminal(cx(), b, me, p.goal) > 0) { solved(); return }
        msg = root.t("Correct. The tablet answers…"); touch()
        replyTimer.restart()
    }
    function solved() {
        pStage = 1; msg = root.t("Correct! Problem solved."); markDone(); touch()
    }
    function probReply() {
        if (!probMode) return                  // left the problem before the reply came
        var p = P.PROBLEMS[pIdx]
        if (pStage !== 0) return
        var r = G.defenderReply(cx(), b, me, p.goal, p.depth, pRegion, ko, 3 - me)
        if (r) play(r.mv)
        else { turn = me; touch() }
        if (G.terminal(cx(), b, me, p.goal) > 0) { solved(); return }
        if (G.terminal(cx(), b, me, p.goal) < 0) { pStage = 2; msg = root.t("Wrong. Tap Retry to try again."); touch(); return }
        msg = root.t("Your move.")
        touch()
    }
    function probRetry() { probStart(pIdx) }
    function probNext() {
        var next = pIdx + 1
        if (next >= P.PROBLEMS.length) { view = "problems"; probMode = false; pPage = Math.floor(pIdx / pPerPage); touch(); return }
        probStart(next)
    }

    Component.onCompleted: {
        try { done = (JSON.parse(sys.readData("goprob") || "null") || {}).done || [] } catch (e) { done = [] }
        strength = Number(root.setting("games.go.strength", 1)) || 0
        youBlack = root.setting("games.go.youBlack", true) !== false
        var sv = loadSaved()
        hasSaved = !!sv && !sv.over
        if (startPage.indexOf("#problems") >= 0) { view = "problems"; touch() }     // screenshot hooks
        else if (startPage.indexOf("#problem") >= 0) probStart(0)
        else if (startPage.indexOf("#game") >= 0) newGame(9, true, true)
        else if (startPage.indexOf("#resume") >= 0) resume()
        touch()
    }

    AppHeader {
        id: hd
        title: go.view === "problems" || go.view === "problem" ? root.t("Go problems") : root.t("Go")
        note: go.view === "game" ? (go.vsAI ? root.t("WON %1 · LOST %2", go.rec.w, go.rec.l) : root.t("TWO PLAYERS")) + " · " + go.n + "×" + go.n
             : go.view === "problem" ? root.t("PROBLEM %1 OF %2", go.pIdx + 1, P.PROBLEMS.length)
             : go.view === "problems" ? root.t("SOLVED %1 OF %2", go.done.length, P.PROBLEMS.length) : ""
    }

    // ---- menu ----
    Item {
        id: menu
        visible: go.view === "menu"
        anchors.top: hd.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        Column {
            x: 0; y: 20; spacing: 16; width: 858
            Serif { text: root.t("Play the tablet"); font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
            Row { spacing: 18
                Btn { width: 274; label: "9 × 9"; onClicked: go.newGame(9, true, go.youBlack) }
                Btn { width: 274; label: "13 × 13"; onClicked: go.newGame(13, true, go.youBlack) }
                Btn { width: 274; label: "19 × 19"; onClicked: go.newGame(19, true, go.youBlack) } }
            Row { spacing: 18
                Btn { width: 420; label: root.t("Strength: %1", root.t(go.strengthNames[go.strength]))
                      onClicked: { go.strength = (go.strength + 1) % 3; root.setSetting("games.go.strength", go.strength) } }
                Btn { width: 420; label: go.youBlack ? root.t("You play Black") : root.t("You play White")
                      onClicked: { go.youBlack = !go.youBlack; root.setSetting("games.go.youBlack", go.youBlack) } } }
            Item { width: 1; height: 14 }
            Serif { text: root.t("Two players on this tablet"); font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
            Row { spacing: 18
                Btn { width: 274; label: "9 × 9"; onClicked: go.newGame(9, false, true) }
                Btn { width: 274; label: "13 × 13"; onClicked: go.newGame(13, false, true) }
                Btn { width: 274; label: "19 × 19"; onClicked: go.newGame(19, false, true) } }
            Item { width: 1; height: 14 }
            Row { spacing: 18
                Btn { width: 420; label: root.t("Continue game"); filled: go.hasSaved; dim: !go.hasSaved; onClicked: if (go.hasSaved) go.resume() }
                Btn { width: 420; label: root.t("Go problems"); onClicked: { go.view = "problems"; go.pPage = 0; go.touch() } } }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#444"
                text: root.t("Place stones on the grid to surround the other colour. Surrounded stones are captured. Stones with no empty point next to them can't be placed. Two passes end the game: groups are counted as territory, with 6.5 added for White.") }
        }
    }

    // ---- problems list ----
    Item {
        id: plist
        visible: go.view === "problems"
        anchors.top: hd.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        Serif { id: plTop; x: 0; y: 6; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#444"
                text: root.t("Each problem shows a position and the rule. Tap a point once to preview, then tap it again to play. The tablet answers.") }
        Column {
            x: 0; y: 110; spacing: 12
            Repeater {
                model: go.pPerPage
                Rectangle {
                    readonly property int idx: go.pPage * go.pPerPage + index
                    visible: idx < P.PROBLEMS.length
                    width: 858; height: 96; radius: 12; border.width: 3; border.color: "black"; color: "white"
                    Serif { anchors.verticalCenter: parent.verticalCenter; x: 28; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
                            text: (idx + 1) + ".  " + (P.PROBLEMS[idx] ? (P.PROBLEMS[idx].goal === "capture" ? root.t("Capture the white stones") : root.t("Make the stones live")) : "")
                                  + "  (" + (P.PROBLEMS[idx] ? P.PROBLEMS[idx].n : 0) + "×" + (P.PROBLEMS[idx] ? P.PROBLEMS[idx].n : 0) + ")" }
                    Text { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 28
                           visible: go.done.indexOf(idx) >= 0; text: "✓"; font.family: "DejaVu Sans"; font.pixelSize: 44; color: root.green }
                    MouseArea { anchors.fill: parent; onClicked: go.probStart(parent.idx) }
                }
            }
        }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 260; label: root.t("‹ Prev"); dim: go.pPage === 0; onClicked: if (go.pPage > 0) { go.pPage--; go.touch() } }
            Btn { width: 260; label: root.t("Next ›"); dim: (go.pPage + 1) * go.pPerPage >= P.PROBLEMS.length
                  onClicked: if ((go.pPage + 1) * go.pPerPage < P.PROBLEMS.length) { go.pPage++; go.touch() } }
            Btn { width: 260; label: root.t("‹ Menu"); onClicked: go.view = "menu" } }
    }

    // ---- board, shared by the game and the problems ----
    Canvas {
        id: cv
        visible: go.view === "game" || go.view === "problem"
        x: 0; y: 190; width: go.side; height: go.side
        renderTarget: Canvas.Image
        property int r: go.rev
        onRChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"), s = go.cell, nn = go.n, i, k
            c.reset()
            c.fillStyle = "#e8c98f"; c.fillRect(0, 0, width, height)
            c.strokeStyle = "#6b4f2a"; c.lineWidth = 2
            c.beginPath()
            for (k = 0; k < nn; k++) {
                c.moveTo(s / 2, (k + 0.5) * s); c.lineTo(width - s / 2, (k + 0.5) * s)
                c.moveTo((k + 0.5) * s, s / 2); c.lineTo((k + 0.5) * s, height - s / 2)
            }
            c.stroke()
            var hoshi = nn === 9 ? [2, 6] : nn === 13 ? [3, 6, 9] : [3, 9, 15]
            c.fillStyle = "#6b4f2a"
            for (var a = 0; a < hoshi.length; a++) for (var z = 0; z < hoshi.length; z++) {
                c.beginPath(); c.arc((hoshi[a] + 0.5) * s, (hoshi[z] + 0.5) * s, s * 0.11, 0, 2 * Math.PI); c.fill()
            }
            if (nn === 9) { c.beginPath(); c.arc(4.5 * s, 4.5 * s, s * 0.11, 0, 2 * Math.PI); c.fill() }
            // territory and estimate
            for (i = 0; i < nn * nn; i++) {
                var v = 0
                if (go.over && go.score) v = go.score.own[i] === 1 ? 1 : go.score.own[i] === 2 ? -1 : 0
                else if (go.est) v = go.est[i] > 0.5 ? 1 : go.est[i] < -0.5 ? -1 : 0
                if (v === 0 || (go.b[i] !== 0 && !(go.over && go.dead.indexOf(i) >= 0))) continue
                var cx0 = (i % nn + 0.5) * s, cy0 = (Math.floor(i / nn) + 0.5) * s
                c.fillStyle = v > 0 ? "#111" : "#fff"
                c.fillRect(cx0 - s * 0.14, cy0 - s * 0.14, s * 0.28, s * 0.28)
                if (v < 0) { c.strokeStyle = "#111"; c.lineWidth = 2; c.strokeRect(cx0 - s * 0.14, cy0 - s * 0.14, s * 0.28, s * 0.28) }
            }
            // stones
            for (i = 0; i < nn * nn; i++) {
                if (go.b[i] === 0) continue
                var sx = (i % nn + 0.5) * s, sy = (Math.floor(i / nn) + 0.5) * s, isDead = go.over && go.dead.indexOf(i) >= 0
                c.beginPath(); c.arc(sx, sy, s * 0.45, 0, 2 * Math.PI)
                c.fillStyle = go.b[i] === 1 ? "#111" : "#fff"; c.fill()
                c.strokeStyle = "#111"; c.lineWidth = 2; c.stroke()
                if (isDead) {
                    c.strokeStyle = "#d4141c"; c.lineWidth = 6
                    c.beginPath(); c.moveTo(sx - s * 0.25, sy - s * 0.25); c.lineTo(sx + s * 0.25, sy + s * 0.25)
                    c.moveTo(sx + s * 0.25, sy - s * 0.25); c.lineTo(sx - s * 0.25, sy + s * 0.25); c.stroke()
                }
            }
            // last move, ko point, preview
            if (go.last >= 0 && go.b[go.last] !== 0 && !go.over) {
                c.fillStyle = "#d4141c"; c.beginPath()
                c.arc((go.last % nn + 0.5) * s, (Math.floor(go.last / nn) + 0.5) * s, s * 0.07, 0, 2 * Math.PI); c.fill()
            }
            if (go.ko >= 0 && !go.over && go.b[go.ko] === 0) {
                c.strokeStyle = "#d4141c"; c.lineWidth = 4
                c.strokeRect((go.ko % nn + 0.5) * s - s * 0.2, (Math.floor(go.ko / nn) + 0.5) * s - s * 0.2, s * 0.4, s * 0.4)
            }
            if (go.preview >= 0 && go.b[go.preview] === 0) {
                c.strokeStyle = "#d4141c"; c.lineWidth = 6
                c.beginPath(); c.arc((go.preview % nn + 0.5) * s, (Math.floor(go.preview / nn) + 0.5) * s, s * 0.42, 0, 2 * Math.PI); c.stroke()
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: go.tap(go.pointAt(mouse.x, mouse.y))
        }
    }

    // ---- game and problem status ----
    Serif {
        id: sub; visible: go.view === "game" || go.view === "problem"
        x: 0; y: 128; width: go.side; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(30); color: "#555"
        text: go.view === "problem" ? go.probRule(P.PROBLEMS[go.pIdx])
            : go.vsAI ? (go.me === 1 ? root.t("You are Black · %1 tablet · komi 6.5 to White", root.t(go.strengthNames[go.strength])) : root.t("You are White · %1 tablet · komi 6.5 to White", root.t(go.strengthNames[go.strength])))
            : root.t("Two players · komi 6.5 to White")
    }
    Serif {
        id: st; visible: go.view === "game" || go.view === "problem"
        x: 0; y: 1050; width: go.side; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(46); font.weight: Font.DemiBold
        color: go.over ? (go.resigned ? root.accent : root.green) : go.pStage === 2 ? root.accent : go.pStage === 1 ? root.green : "black"
        text: go.view === "problem" ? (go.pStage === 1 ? root.t("Solved!") : go.pStage === 2 ? root.t("Wrong") : root.t("Your move"))
            : go.resigned ? root.t("You resigned")
            : go.over ? (go.score ? (go.score.margin > 0 ? root.t("Black wins by %1", go.score.margin.toFixed(1)) : root.t("White wins by %1", (-go.score.margin).toFixed(1))) : root.t("Counting…"))
            : go.vsAI ? (go.turn === go.me ? root.t("Your move") : root.t("The tablet is thinking…"))
            : (go.turn === 1 ? root.t("Black to play") : root.t("White to play"))
    }
    Serif {
        id: st2; visible: go.view === "game" || go.view === "problem"
        x: 0; y: 1112; width: go.side; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(28)
        color: go.msg !== "" ? root.accent : "#555"
        text: go.view === "problem" ? go.msg
            : go.msg !== "" ? go.msg
            : go.over && go.score ? root.t("Black %1 · White %2 + 6.5 · tap a group to mark it dead or alive", go.score.b, go.score.w)
            : go.est ? root.t("Captured: by Black %1 · by White %2 · faint squares = likely territory", go.caps[0], go.caps[1]) : root.t("Captured: by Black %1 · by White %2", go.caps[0], go.caps[1])
    }

    // ---- game buttons ----
    Column {
        visible: go.view === "game"
        x: 0; y: 1190; spacing: 14; width: go.side
        Row { spacing: 18; visible: !go.over
            Btn { width: 274; label: root.t("Pass"); dim: go.vsAI && go.turn !== go.me; onClicked: { if (!(go.vsAI && go.turn !== go.me)) { go.preview = -1; go.doPass() } } }
            Btn { width: 274; label: root.t("Undo"); dim: !go.canUndo; onClicked: go.undo() }
            Btn { width: 274; label: root.t("Territory"); size: 30; onClicked: go.estimate() } }
        Row { spacing: 18; visible: !go.over
            Btn { width: 274; label: root.t("‹ Menu"); onClicked: { go.preview = -1; go.view = "menu"; go.touch() } }
            Btn { width: 274; label: root.t("Resign"); visible: go.vsAI; onClicked: go.resign() } }
        Row { spacing: 18; visible: go.over
            Btn { width: 274; label: root.t("‹ Menu"); onClicked: { go.view = "menu"; go.touch() } }
            Btn { width: 274; label: root.t("New game"); filled: true; onClicked: go.newGame(go.n, go.vsAI, go.me === 1) } }
    }
    // problem buttons
    Row {
        visible: go.view === "problem"
        x: 0; y: 1190; spacing: 18
        Btn { width: 274; label: root.t("Retry"); onClicked: go.probRetry() }
        Btn { width: 274; label: root.t("Next ›"); filled: go.pStage === 1; dim: go.pStage !== 1; onClicked: if (go.pStage === 1) go.probNext() }
        Btn { width: 274; label: root.t("‹ List"); onClicked: { replyTimer.stop(); go.probMode = false; go.view = "problems"; go.pPage = Math.floor(go.pIdx / go.pPerPage); go.touch() } }
    }
}
