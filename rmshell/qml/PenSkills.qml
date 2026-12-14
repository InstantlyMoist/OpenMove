import QtQuick
import "PenSkills.js" as PS
import "GameSave.js" as GS
// Pen Skills: short pen rounds scored 0-100 (trace, mirror, perfect shapes, steady line, copy from memory).
// Solo, or 2-4 players passing the pen: each draws the same target, the scores come together after the round.
// The pen is the only thing that draws. Steady Hand is judged on a straight line and, when the pen reports its pressure
// (sys.penPressure), on following the heavy-light-heavy pressure curve; without pressure on an even speed.
Item {
    id: pg
    property string phase: "menu"           // menu | turn | look | draw | result | final
    property var plan: []                   // [{ m: mode, s: seed }]
    property int players: 1
    property int level: 2
    property int round: 0
    property int player: 0                  // whose turn it is
    property var scores: []                 // scores[round][player]
    property var roundStrokes: []           // this round so far: [{ p: player, strokes }]
    property var task: null
    property var rec: PS.emptyRec()
    property var summary: null              // the finished solo game: { bests, avg, newAvg }
    property string pausedIn: ""            // the phase the Menu button interrupted
    property bool inGame: false
    property bool fingerSeen: false
    property bool noPressure: true          // no pen pressure: Steady Hand is scored on straightness and speed (decided when a round starts)
    property int live: -1                   // score so far for the live-score option
    // options read now and again when the options panel closes (the first group applies from the next game)
    property bool autoNext: true
    property bool showTrace: true
    property bool liveScore: false
    property bool leftHanded: false
    readonly property var playerCols: ["black", root.accent, root.green, root.amber]
    readonly property bool needsLook: task !== null && (task.kind === "memory" || (task.kind === "trace" && !showTrace))
    readonly property string seedHook: startPage.indexOf("#seed=") >= 0 ? startPage.split("#seed=")[1] : ""

    function modeName(m) {
        return m === "trace" ? root.t("Trace") : m === "mirror" ? root.t("Mirror") : m === "shape" ? root.t("Perfect Shape")
             : m === "steady" ? root.t("Steady Hand") : root.t("Memory Copy")
    }
    function modeCaps(m) {
        return m === "trace" ? root.t("TRACE") : m === "mirror" ? root.t("MIRROR") : m === "shape" ? root.t("PERFECT SHAPE")
             : m === "steady" ? root.t("STEADY HAND") : root.t("MEMORY COPY")
    }
    function levelName(l) { return l === 1 ? root.t("Easy") : l === 3 ? root.t("Hard") : root.t("Medium") }
    function levelOpt() { var v = opt("level", "medium"); return v === "easy" ? 1 : v === "hard" ? 3 : 2 }
    // pressure mode only when there is a pen that reports pressure (not in the VM)
    function checkPressure() { noPressure = !(typeof sys.penPressure === "function" && sys.penPressure() >= 0) }
    function opt(name, dflt) { return root.setting("games.penskills." + name, dflt) }
    function loadOpts() {
        autoNext = opt("auto", true) !== false; showTrace = opt("showTrace", true) !== false
        liveScore = opt("live", false) === true; leftHanded = opt("left", false) === true
    }
    function prompt() {
        var t = task
        if (!t) return ""
        if (phase === "look") return t.kind === "memory" ? root.t("Remember this shape. It disappears in 3 seconds.") : root.t("Look at the path. It disappears in 3 seconds.")
        if (t.kind === "trace") return root.t("Trace the dotted path from the green dot to the ring.")
        if (t.kind === "mirror") return root.t("Draw the mirror image of the squiggle on the other side of the dashed line.")
        if (t.kind === "steady") return noPressure ? root.t("Draw a straight line from the green dot to the ring, slowly and at an even speed.")
            : root.t("Draw a straight line from the green dot to the ring. Press as the curve above shows: hard, light, hard.")
        if (t.kind === "memory") return root.t("Draw the shape you saw.")
        return t.shape === "circle" ? root.t("Draw a circle.") : t.shape === "square" ? root.t("Draw a square.")
             : t.shape === "triangle" ? root.t("Draw a triangle.") : root.t("Draw a star.")
    }

    // ── a game ──
    function startGame() {
        var modes = PS.MODES.filter(function (m) { return opt("m_" + m, true) !== false })
        players = Number(opt("players", 1)); level = levelOpt()
        var n = Number(opt("rounds", 5)), seed = seedHook ? Number(seedHook) : Math.floor(Math.random() * 1e9)
        plan = PS.makePlan(modes, n, seed)
        scores = plan.map(function () { return [] })
        round = 0; player = 0; roundStrokes = []; summary = null
        inGame = true
        beginTurn()
        persist()
    }
    function beginTurn() {
        lookT.stop(); resultT.stop()
        task = PS.makeTask(plan[round].m, plan[round].s, level)
        field.clear(); live = -1; fingerSeen = false
        if (players > 1 || needsLook) phase = "turn"
        else { checkPressure(); phase = "draw" }
    }
    function ready() { if (needsLook) { phase = "look"; lookT.restart() } else { checkPressure(); phase = "draw" } }
    function submit() {
        if (!field.strokes.length) return
        var s = PS.score(task, field.strokes, level, leftHanded)
        var a = scores.slice(); a[round] = a[round].concat([s]); scores = a
        roundStrokes = roundStrokes.concat([{ p: player, strokes: field.strokes }])
        if (player + 1 < players) { player++; beginTurn(); persist(); return }
        phase = "result"
        if (round + 1 >= plan.length) finishGame(); else { persist(); if (autoNext) resultT.restart() }
    }
    function finishGame() {
        inGame = false
        sys.writeData("penskills_game", "")
        if (players === 1) {
            var r = PS.addGame(rec, plan, scores)
            rec = r.rec; summary = r
            sys.writeData("penskills", JSON.stringify(rec))
        }
        if (autoNext) resultT.restart()
    }
    function next() {
        resultT.stop()
        if (round + 1 < plan.length) { round++; player = 0; roundStrokes = []; beginTurn() }
        else phase = "final"
    }
    // the turn that comes next is saved: once a round is over that is the first player of the next one
    function persist() {
        var done = phase === "result"
        sys.writeData("penskills_game", JSON.stringify({ plan: plan, players: players, level: level,
            round: done ? round + 1 : round, player: done ? 0 : player, scores: scores }))
    }
    function restore() {
        var o = GS.parse(sys.readData("penskills_game"), PS.validSave)
        if (!o) return false
        plan = o.plan; players = o.players; level = o.level; round = o.round; player = o.player; scores = o.scores
        roundStrokes = []; inGame = true
        beginTurn()
        return true
    }
    function menu() { lookT.stop(); resultT.stop(); pausedIn = phase; phase = "menu" }
    // a round whose scores are in is never played again: back to its result, else the turn starts afresh
    function resume() {
        if (pausedIn === "result") { phase = "result"; if (autoNext) resultT.restart() }
        else beginTurn()
        pausedIn = ""
    }

    Component.onCompleted: {
        rec = PS.cleanRec(GS.parse(sys.readData("penskills"), function (o) { return typeof o === "object" }))
        loadOpts()
        if (!restore()) phase = "menu"
    }
    Timer { id: lookT; interval: PS.SHOW_MS; onTriggered: { pg.checkPressure(); pg.phase = "draw" } }
    Timer { id: resultT; interval: 6000; onTriggered: pg.next() }

    AppHeader { id: hd; title: root.t("Pen Skills"); note: root.t("PEN ONLY") }

    // ── menu ──
    Item {
        visible: pg.phase === "menu"
        x: 0; y: hd.height; width: 858; height: 1480
        Serif {
            id: intro; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); y: 10
            text: root.t("Short pen rounds, each scored from 0 to 100: trace a path, mirror a squiggle, draw perfect shapes, keep a line steady and copy a shape from memory.")
        }
        Serif {
            id: penNote; anchors.top: intro.bottom; anchors.topMargin: 14; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(27); color: "#555"
            text: root.t("Only the pen draws; fingers don't.")
        }
        Caps { id: bt; anchors.top: penNote.bottom; anchors.topMargin: 40; text: root.t("BEST SCORES"); color: "#777" }
        Column {
            id: best
            anchors.top: bt.bottom; anchors.topMargin: 10; width: 858
            Repeater {
                model: PS.MODES
                Item {
                    width: 858; height: 70
                    readonly property string mode: modelData
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: "#ccc" }
                    Serif { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(36); text: pg.modeName(parent.mode) }
                    Serif { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                            text: pg.rec.best[parent.mode] !== undefined ? pg.rec.best[parent.mode] : "–" }
                }
            }
        }
        Serif {
            id: stats; anchors.top: best.bottom; anchors.topMargin: 30; width: 858; font.pixelSize: root.fs(28); color: "#555"
            text: root.t("Solo games played: %1. Best game average: %2.", pg.rec.games, pg.rec.games ? pg.rec.avg : "–")
        }
        Serif {
            anchors.top: stats.bottom; anchors.topMargin: 14; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28)
            text: root.t("%1 rounds, %2, %3 difficulty", pg.opt("rounds", 5), Number(pg.opt("players", 1)) === 1 ? root.t("solo") : root.t("%1 players", pg.opt("players", 1)), pg.levelName(pg.levelOpt()))
        }
        Row {
            anchors.top: stats.bottom; anchors.topMargin: 120; spacing: 10
            Btn { width: 420; label: root.t("Start a game"); filled: true; onClicked: { pg.loadOpts(); pg.startGame() } }
            Btn { width: 200; label: root.t("Resume"); visible: pg.inGame; onClicked: pg.resume() }
            Btn { width: 200; label: root.t("Options"); onClicked: opts.show() }
        }
    }

    // ── a round ──
    Caps {
        visible: pg.phase !== "menu" && pg.phase !== "final"
        x: 0; y: hd.height + 4; width: 858; elide: Text.ElideRight; color: "#777"
        text: pg.plan.length ? (pg.players > 1 && pg.phase !== "result" ? root.t("ROUND %1 OF %2 · %3 · PLAYER %4", pg.round + 1, pg.plan.length, pg.modeCaps(pg.plan[pg.round].m), pg.player + 1)
                                                                     : root.t("ROUND %1 OF %2 · %3", pg.round + 1, pg.plan.length, pg.modeCaps(pg.plan[pg.round].m))) : ""
    }
    Serif {
        id: ask
        visible: pg.phase === "look" || pg.phase === "draw"
        x: 0; y: hd.height + 44; width: 858; height: 120; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34)
        text: pg.prompt()
    }
    PenSkillsField {
        id: field
        visible: pg.phase === "look" || pg.phase === "draw" || pg.phase === "result"
        x: 29; y: 300; task: pg.task; guide: pg.showTrace; flipped: pg.leftHanded
        view: pg.phase === "look" ? "look" : pg.phase === "result" ? "result" : "draw"
        active: pg.phase === "draw" && !opts.shown
        overlays: pg.phase === "result" ? pg.roundStrokes.map(function (r) { return { strokes: r.strokes, col: pg.players > 1 ? pg.playerCols[r.p] : "black" } }) : []
        pressureGuide: !pg.noPressure && pg.task !== null && pg.task.kind === "steady" && pg.phase !== "result"
        onInked: {
            if (pg.liveScore) pg.live = PS.score(pg.task, strokes, pg.level, pg.leftHanded)
        }
        onFingerDown: pg.fingerSeen = true
    }
    Serif {
        visible: pg.phase === "draw"
        x: 0; y: 1076; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26)
        color: pg.fingerSeen ? root.accent : "#777"
        text: pg.fingerSeen ? root.t("That was a finger. Use the pen to draw.") : root.t("Draw with the pen. Fingers don't draw here.")
    }
    Row {
        visible: pg.phase === "draw"
        x: 0; y: 1130; spacing: 10
        Btn { width: 260; label: root.t("Clear"); dim: !field.strokes.length; onClicked: { field.clear(); pg.live = -1 } }
        Btn { width: 340; label: root.t("Done"); filled: field.strokes.length > 0; dim: !field.strokes.length; onClicked: pg.submit() }
    }
    Column {                                                  // under the buttons
        visible: pg.phase === "draw"
        x: 0; y: 1236; width: 858; spacing: 8
        Serif {
            visible: pg.task !== null && pg.task.kind === "steady" && pg.noPressure
            width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#555"
            text: root.t("This pen's pressure isn't available, so the line is scored on how straight it is and how even your speed is.")
        }
        Serif {
            visible: pg.liveScore && pg.live >= 0
            width: 858; font.pixelSize: root.fs(36)
            text: root.t("Score so far: %1", pg.live)
        }
    }

    // turn screen: pass the pen
    Column {
        visible: pg.phase === "turn"
        x: 0; y: 380; width: 858; spacing: 28
        Serif {
            width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(72); font.weight: Font.DemiBold
            text: pg.players > 1 ? root.t("Player %1", pg.player + 1) : root.t("Get ready")
        }
        Serif {
            width: 700; x: 79; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: "#555"
            text: pg.needsLook ? root.t("Take the pen. The target shows for 3 seconds, then it is hidden.") : root.t("Take the pen. Everyone draws the same target.")
        }
        Item { width: 1; height: 20 }
        Btn { x: 229; width: 400; label: root.t("Ready"); filled: true; onClicked: pg.ready() }
    }

    // result of a round
    Column {
        visible: pg.phase === "result"
        x: 0; y: 1076; width: 858; spacing: 6
        Repeater {
            model: pg.phase === "result" ? pg.scores[pg.round].length : 0
            Item {
                width: 858; height: 62
                readonly property bool lead: pg.players > 1 && pg.scores[pg.round][index] === Math.max.apply(null, pg.scores[pg.round])
                Rectangle { width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter; color: pg.players > 1 ? pg.playerCols[index] : "black" }
                Serif { x: 44; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(36); font.weight: parent.lead ? Font.Bold : Font.Normal
                        text: pg.players > 1 ? root.t("Player %1", index + 1) : root.t("Your score") }
                Serif { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(44); font.weight: Font.Bold
                        text: pg.scores[pg.round][index] }
            }
        }
    }
    Row {
        visible: pg.phase === "result"
        x: 0; y: 1076 + 62 * (pg.phase === "result" ? pg.scores[pg.round].length : 0) + 30; spacing: 10
        Btn { width: 420; filled: true; label: pg.round + 1 < pg.plan.length ? root.t("Next round") : root.t("Final scores"); onClicked: pg.next() }
    }

    // end of the game
    Item {
        visible: pg.phase === "final"
        x: 0; y: hd.height; width: 858; height: 1300
        Serif { id: ft; width: 858; y: 6; font.pixelSize: root.fs(48); font.weight: Font.DemiBold
                text: pg.players === 1 ? root.t("Game over") : pg.winnerText() }
        Column {
            id: tab; y: 90; width: 858
            Repeater {
                model: pg.phase === "final" ? pg.plan.length : 0
                Item {
                    id: rw
                    readonly property int rno: index
                    width: 858; height: 56
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: "#ddd" }
                    Serif { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(30); text: root.t("%1.  %2", rw.rno + 1, pg.modeName(pg.plan[rw.rno].m)) }
                    Row {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: pg.scores[rw.rno]
                            Serif { width: pg.players > 2 ? 100 : 130; horizontalAlignment: Text.AlignRight; font.pixelSize: root.fs(32)
                                    color: pg.players > 1 ? pg.playerCols[index] : "black"; text: modelData }
                        }
                    }
                }
            }
        }
        Item {
            y: 90 + 56 * pg.plan.length + 8; width: 858; height: 70
            Serif { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(36); font.weight: Font.Bold; text: pg.players === 1 ? root.t("Average") : root.t("Total") }
            Row {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: pg.phase === "final" ? PS.totals(pg.scores, pg.players) : []
                    Serif { width: pg.players > 2 ? 100 : 130; horizontalAlignment: Text.AlignRight; font.pixelSize: root.fs(36); font.weight: Font.Bold
                            color: pg.players > 1 ? pg.playerCols[index] : "black"
                            text: pg.players === 1 ? Math.round(modelData / pg.plan.length) : modelData }
                }
            }
        }
        Serif {
            y: 90 + 56 * pg.plan.length + 100; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: root.green
            visible: pg.summary !== null && (pg.summary.bests.length > 0 || pg.summary.newAvg)
            text: !pg.summary ? "" : pg.summary.newAvg ? root.t("New best average: %1", pg.summary.avg)
                                  : root.t("New best in: %1", pg.summary.bests.map(pg.modeName).reduce(function (a, b) { return root.t("%1, %2", a, b) }))
        }
    }
    function winnerText() {
        var w = PS.winners(PS.totals(scores, players))
        return w.length > 1 ? root.t("It's a tie") : root.t("Player %1 wins", w[0] + 1)
    }

    Row {
        visible: pg.phase !== "menu"
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        NewBtn { width: 270; size: 24; busy: pg.inGame && (pg.round > 0 || pg.player > 0 || pg.phase === "draw"); caption: root.t("New game")
                 onConfirmed: { pg.loadOpts(); pg.startGame() } }
        Btn { width: 270; size: 24; label: root.t("Options"); onClicked: opts.show() }
        Btn { width: 270; size: 24; label: root.t("Menu"); onClicked: pg.menu() }
    }

    // ── options ──
    Connections { target: opts; function onShownChanged() { if (opts.shown) { lookT.stop(); resultT.stop() } } }
    OptionsPanel {
        id: opts; y: hd.y + hd.height
        onClosed: {
            pg.loadOpts()
            if (pg.phase === "look") lookT.restart()
            else if (pg.phase === "result" && pg.autoNext) resultT.restart()
        }
        SetChoice { label: root.t("PLAYERS"); path: "games.penskills.players"; dflt: 1; note: root.t("From the next game."); options: [[1, root.t("Solo")], [2, "2"], [3, "3"], [4, "4"]] }
        SetChoice { label: root.t("ROUNDS"); path: "games.penskills.rounds"; dflt: 5; note: root.t("From the next game."); options: [[3, "3"], [5, "5"], [8, "8"], [10, "10"]] }
        SetChoice { label: root.t("DIFFICULTY"); path: "games.penskills.level"; dflt: "medium"; note: root.t("From the next game. Target complexity and strictness.")
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]] }
        Caps { text: root.t("MODES IN THE MIX · FROM THE NEXT GAME"); color: "#777"; font.pixelSize: root.fs(18) }
        SetToggle { label: root.t("TRACE"); path: "games.penskills.m_trace"; dflt: true }
        SetToggle { label: root.t("MIRROR"); path: "games.penskills.m_mirror"; dflt: true }
        SetToggle { label: root.t("PERFECT SHAPE"); path: "games.penskills.m_shape"; dflt: true }
        SetToggle { label: root.t("STEADY HAND"); path: "games.penskills.m_steady"; dflt: true }
        SetToggle { label: root.t("MEMORY COPY"); path: "games.penskills.m_memory"; dflt: true }
        SetToggle { label: root.t("AUTO-ADVANCE TO THE NEXT ROUND"); path: "games.penskills.auto"; dflt: true; note: root.t("After 6 seconds on the result.") }
        SetToggle { label: root.t("SHOW THE PATH WHILE TRACING"); path: "games.penskills.showTrace"; dflt: true; note: root.t("Off: the path shows for 3 seconds, then you trace it from memory.") }
        SetToggle { label: root.t("SHOW MY SCORE WHILE DRAWING"); path: "games.penskills.live"; dflt: false }
        SetToggle { label: root.t("LEFT-HANDED LAYOUT"); path: "games.penskills.left"; dflt: false; note: root.t("Mirror: the squiggle is on the right and you draw on the left.") }
    }
}
