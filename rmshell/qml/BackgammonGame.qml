import QtQuick
import "Backgammon.js" as B
import "GameSave.js" as GS
// Backgammon, Plakoto and Fevga against the tablet. Rules and the tablet's play are in Backgammon.js.
Item {
    id: bg
    property var st: B.start(0)
    property var dice: []
    property var diceLeft: []                     // dice still to use this turn
    property int phase: 0                     // 0 roll, 1 you move, 2 tablet, 3 over
    property int sel: -100
    property var turnStart: null
    property var aiQueue: []
    property bool thinking: false                 // the tablet is still choosing its moves
    property var search: null
    property bool aiNone: false
    property bool noAuto: false                   // after Undo the single move is not played for you again
    property bool youWon: false
    property string msg: "Roll to start · you are white, moving to the bottom right"     // English; shown through root.t with msgA
    property var msgA: []
    // t: "Roll to start · you are white, moving to the bottom right"
    // t: "Roll to start"
    // t: "No moves possible"
    // t: "Tablet is thinking…"
    // t: "You win!"
    // t: "Tablet wins"
    // t: "You win a mars: 2 points!"
    // t: "Tablet wins a mars: 2 points"
    // t: "You pinned the tablet's mother checker: 2 points!"
    // t: "The tablet pinned your mother checker: 2 points"
    // t: "Tablet rolls %1–%2"
    // t: "Tablet rolls %1–%2 · no moves"
    // t: "Tablet rolls %1–%2 · your roll"
    // t: "Tablet rolls %1–%2 · no moves · your roll"
    property var scores: [[0, 0], [0, 0], [0, 0]]       // YOU / TABLET wins per variant
    readonly property var score: scores[st.v || 0]
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property string level: { var l = root.setting("games.backgammon.level", "normal"); return l === "easy" || l === "hard" ? l : "normal" }
    readonly property int speed: { var v = Number(root.setting("games.backgammon.speed", 600)); return v >= 0 && v <= 5000 ? v : 600 }
    readonly property bool autoRoll: root.setting("games.backgammon.autoRoll", true) !== false
    readonly property bool autoMove: root.setting("games.backgammon.autoMove", true) !== false
    readonly property bool autoPass: root.setting("games.backgammon.autoPass", true) !== false
    readonly property int newVariant: { var v = root.setting("games.backgammon.variant", "backgammon"); return v === "plakoto" ? 1 : v === "fevga" ? 2 : 0 }
    readonly property string variantName: st.v === 1 ? root.t("Plakoto") : st.v === 2 ? root.t("Fevga") : root.t("Backgammon")
    property int hints: 0
    property var hintMv: null                 // {f, t, d}: f 24 = bar, t -1 = bear off
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    function showHint() {
        if (phase !== 1) return
        var r = B.hint(st, seqs); if (!r) return
        if (!hintMv) hints++
        hintMv = r.m
        var why = root.t(r.why)
        hintText = r.m.f === 24 ? (r.m.t === -1 ? root.t("Hint: bring a checker in from the bar and bear it off with the %1. %2", r.m.d, why)
                                                : root.t("Hint: bring a checker in from the bar with the %1. %2", r.m.d, why))
                                : (r.m.t === -1 ? root.t("Hint: move from the red-ringed point and bear it off with the %1. %2", r.m.d, why)
                                                : root.t("Hint: move from the red-ringed point to the dark-ringed point with the %1. %2", r.m.d, why))
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: bg.clearHint() }
    onStChanged: clearHint()
    onSelChanged: clearHint()
    readonly property var seqs: phase === 1 ? B.sequences(st, true, diceLeft) : []
    readonly property var firsts: { var out = []; seqs.forEach(function(q) { if (q.moves.length) out.push(q.moves[0]) }); return out }
    readonly property var targets: firsts.filter(function(m) { return m.f === sel })
    readonly property var distinct: { var seen = {}, out = []; firsts.forEach(function(m) { var k = m.f + "," + m.t + "," + m.d; if (!seen[k]) { seen[k] = 1; out.push(m) } }); return out }
    readonly property bool stuck: phase === 1 && diceLeft.length > 0 && !firsts.length
    function canFrom(f) { return firsts.some(function(m) { return m.f === f }) }
    function setMsg(m, a) { msg = m; msgA = a || [] }
    // the game in progress (board, dice, whose turn, the tablet's queued moves) is kept in data/backgammon.json
    function saveGame() {
        sys.writeData("backgammon", JSON.stringify({ scores: scores, game: phase === 3 ? null : { st: st, dice: dice, diceLeft: diceLeft, phase: phase, turnStart: turnStart, aiQueue: aiQueue,
                                                                                               thinking: thinking, aiNone: aiNone, msg: msg, msgA: msgA, hints: hints } }))
    }
    function goodGame(o) {
        var g = o.game
        if (!g) return true
        function mv(m) { return m && GS.isInt(m.f, -1, 24) && GS.isInt(m.t, -1, 24) && GS.isInt(m.d, 1, 6) }
        return B.valid(g.st) && GS.isInt(g.phase, 0, 2) && GS.isArr(g.dice) && g.dice.every(function(x) { return GS.isInt(x, 1, 6) }) && GS.isArr(g.diceLeft) && g.diceLeft.length <= 4
            && g.diceLeft.every(function(x) { return GS.isInt(x, 1, 6) }) && GS.isArr(g.aiQueue) && g.aiQueue.every(mv) && typeof g.msg === "string" && (g.msgA === undefined || GS.isArr(g.msgA))
            && (!g.turnStart || B.valid(g.turnStart))
    }
    function loadGame() {
        var d = GS.parse(sys.readData("backgammon")); if (!d) return false
        function okPair(a) { return GS.isArr(a, 2) && GS.isInt(a[0], 0, 99999) && GS.isInt(a[1], 0, 99999) }
        if (GS.isArr(d.scores, 3) && d.scores.every(okPair)) scores = d.scores
        else if (okPair(d.score)) scores = [d.score, [0, 0], [0, 0]]        // the old single tally was Backgammon's
        var g = d.game; if (!g || !goodGame(d)) return false
        st = B.normalize(g.st); dice = g.dice; diceLeft = g.diceLeft; aiQueue = g.aiQueue; msg = g.msg; msgA = g.msgA || []; hints = g.hints || 0
        thinking = g.thinking === true; aiNone = g.aiNone === true
        turnStart = g.turnStart ? (JSON.stringify(g.turnStart) === JSON.stringify(g.st) ? st : B.normalize(g.turnStart)) : null
        phase = g.phase
        return true
    }
    function roll() { return 1 + Math.floor(Math.random() * 6) }
    function rolled(a, b) { return a === b ? [a, a, a, a] : [a, b] }
    function myRoll() {
        var a = roll(), b = roll(); dice = [a, b]; diceLeft = rolled(a, b); phase = 1; turnStart = st; sel = -100; noAuto = false; setMsg("")
        if (!firsts.length) setMsg("No moves possible")
        saveGame(); kick()
    }
    function move(m) {
        st = B.apply(st, true, m); var l = diceLeft.slice(); l.splice(l.indexOf(m.d), 1); diceLeft = l; sel = -100
        if (B.winner(st)) { finish(B.winner(st)); return }
        if (stuck) setMsg("No moves possible")
        saveGame(); kick()
    }
    function finish(w) {
        phase = 3; thinking = false; search = null; stopTimers(); youWon = w === 1
        var p = B.points(st, w), all = scores.slice(), s = all[st.v || 0].slice(); s[w - 1] += p; all[st.v || 0] = s; scores = all
        if (p === 1) setMsg(w === 1 ? "You win!" : "Tablet wins")
        else if (B.mother(st)) setMsg(w === 1 ? "You pinned the tablet's mother checker: 2 points!" : "The tablet pinned your mother checker: 2 points")
        else setMsg(w === 1 ? "You win a mars: 2 points!" : "Tablet wins a mars: 2 points")
        saveGame()
    }
    function stopTimers() { rollT.stop(); endMine.stop(); autoT.stop(); thinkT.stop(); aiStep.stop() }
    // What happens next by itself. Nothing moves while the options are open; closing them calls this again.
    function kick() {
        if (opts.shown) return
        if (phase === 0) { if (autoRoll) rollT.restart() }
        else if (phase === 1) {
            if (diceLeft.length === 0 || (stuck && autoPass)) endMine.restart()
            else if (autoMove && !noAuto && distinct.length === 1) autoT.restart()
        } else if (phase === 2) { if (thinking) thinkT.restart(); else aiStep.restart() }
    }
    function endTurn() { stopTimers(); phase = 2; var a = roll(), b = roll(); dice = [a, b]; aiQueue = []; aiNone = false; thinking = true; search = null; setMsg("Tablet is thinking…"); saveGame(); kick() }
    function newGame() {
        stopTimers(); clearHint(); hints = 0; thinking = false; search = null; aiQueue = []; st = B.start(newVariant); dice = []; diceLeft = []; sel = -100; turnStart = null
        phase = 0; youWon = false; setMsg("Roll to start"); saveGame(); kick()
    }
    Timer { id: rollT; interval: Math.max(1, bg.speed / 2); onTriggered: if (!opts.shown && bg.phase === 0) bg.myRoll() }
    Timer { id: autoT; interval: Math.max(1, bg.speed / 2); onTriggered: if (!opts.shown && bg.phase === 1 && bg.distinct.length === 1) bg.move(bg.distinct[0]) }
    Timer { id: endMine; interval: Math.max(900, bg.speed * 1.5); onTriggered: if (!opts.shown && bg.phase === 1) bg.endTurn() }
    Timer { id: thinkT; interval: 1; repeat: true; onTriggered: {
        if (opts.shown || bg.phase !== 2) { thinkT.stop(); return }
        if (!bg.search) { bg.search = B.newSearch(bg.st, bg.rolled(bg.dice[0], bg.dice[1]), bg.level); return }
        if (!B.stepSearch(bg.search, 25)) return
        thinkT.stop(); bg.aiQueue = bg.search.moves; bg.search = null; bg.thinking = false; bg.aiNone = !bg.aiQueue.length
        bg.setMsg(bg.aiNone ? "Tablet rolls %1–%2 · no moves" : "Tablet rolls %1–%2", bg.dice); bg.saveGame(); aiStep.restart() } }
    Timer { id: aiStep; interval: Math.max(1, bg.speed); onTriggered: {
        if (opts.shown || bg.phase !== 2) return
        if (bg.aiQueue.length) {
            var q = bg.aiQueue.slice()
            do { bg.st = B.apply(bg.st, false, q.shift()) } while (bg.speed === 0 && q.length && !B.winner(bg.st))
            bg.aiQueue = q
            if (B.winner(bg.st)) { bg.finish(B.winner(bg.st)); return }
            bg.saveGame(); aiStep.restart()
        } else { bg.phase = 0; bg.diceLeft = []; bg.setMsg(bg.aiNone ? "Tablet rolls %1–%2 · no moves · your roll" : "Tablet rolls %1–%2 · your roll", bg.dice); bg.saveGame(); bg.kick() } } }
    Component.onCompleted: {
        if (!loadGame()) { st = B.start(newVariant); setMsg("Roll to start · you are white, moving to the bottom right") }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(function() { if (phase === 0) myRoll(); showHint() })       // screenshot hook
        else kick()
    }
    readonly property real pw: 66
    function colX(idx) { var col = idx < 12 ? 11 - idx : idx - 12; return col * pw + (col >= 6 ? pw : 0) }
    function tapPoint(idx) {
        if (phase !== 1) return
        var t = targets.filter(function(m) { return m.t === idx }); if (t.length) { move(t[0]); return }
        sel = canFrom(idx) ? idx : -100
    }
    AppHeader { id: hd; title: bg.variantName
        note: bg.hints > 0 && bg.phase === 3 && bg.youWon ? (bg.hints === 1 ? root.t("YOU %1 · TABLET %2 · 1 HINT", bg.score[0], bg.score[1]) : root.t("YOU %1 · TABLET %2 · %3 HINTS", bg.score[0], bg.score[1], bg.hints))
                                                         : root.t("YOU %1 · TABLET %2", bg.score[0], bg.score[1]) }
    Row { id: info; anchors.top: hd.bottom; anchors.topMargin: 2; spacing: 30
        Caps { text: root.t("PIPS  YOU %1 · TABLET %2", B.pips(bg.st, true), B.pips(bg.st, false)); color: "#777" }
        Caps { text: root.t("OFF  %1 · %2", bg.st.off[0], bg.st.off[1]); color: "#777" } }
    Item {
        id: board; anchors.top: info.bottom; anchors.topMargin: 10; width: 858; height: 1060
        Rectangle { anchors.fill: parent; color: "#efe3c8"; radius: 10; border.width: 3; border.color: "#6b4f2a" }
        Rectangle { x: 6 * bg.pw; width: bg.pw; height: parent.height; color: "#6b4f2a" }
        Canvas {
            anchors.fill: parent
            onPaint: { var c = getContext("2d"); c.reset()
                for (var i = 0; i < 24; i++) { var x = bg.colX(i), top = i >= 12
                    c.fillStyle = i % 2 ? "#9c3b2e" : "#2f5d8a"; c.beginPath()
                    if (top) { c.moveTo(x + 3, 6); c.lineTo(x + bg.pw - 3, 6); c.lineTo(x + bg.pw / 2, 440) } else { c.moveTo(x + 3, height - 6); c.lineTo(x + bg.pw - 3, height - 6); c.lineTo(x + bg.pw / 2, height - 440) }
                    c.closePath(); c.fill() } }
        }
        Repeater { model: 24
            Item {
                readonly property int idx: index
                readonly property bool upper: index >= 12
                readonly property int pinned: bg.st.pin[index]            // +1 a white, -1 a black checker is pinned under the others
                readonly property int cnt: Math.abs(bg.st.pts[index]) + (pinned ? 1 : 0)
                readonly property bool white: bg.st.pts[index] > 0
                readonly property bool isTarget: bg.targets.some(function(m) { return m.t === index })
                x: bg.colX(index); y: upper ? 0 : board.height - 500; width: bg.pw; height: 500
                Rectangle { visible: bg.hintMv !== null && (bg.hintMv.f === parent.idx || bg.hintMv.t === parent.idx); x: 2; width: bg.pw - 4; height: 380; radius: 10; color: "transparent"; border.width: 7
                            border.color: bg.hintMv !== null && bg.hintMv.f === parent.idx ? root.accent : "black"; y: parent.upper ? 2 : 500 - 382 }
                Rectangle { visible: parent.isTarget; x: 8; width: bg.pw - 16; height: 16; radius: 8; color: root.amber; y: parent.upper ? 450 : 34 }
                Repeater { model: Math.min(5, parent.cnt)
                    Rectangle { readonly property bool isPin: index === 0 && parent.pinned !== 0
                                readonly property bool isWhite: isPin ? parent.pinned > 0 : parent.white
                                x: 3; width: 60; height: 60; radius: 30; y: parent.upper ? 8 + index * 62 : 500 - 68 - index * 62
                                color: isWhite ? "white" : "#1a1a1a"; border.width: isPin ? 7 : bg.sel === parent.idx && index === Math.min(5, parent.cnt) - 1 ? 6 : 3
                                border.color: isPin ? root.amber : bg.sel === parent.idx ? root.accent : isWhite ? "black" : "#888"
                        Text { anchors.centerIn: parent; visible: index === 4 && parent.parent.cnt > 5; text: parent.parent.cnt; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(26)
                               color: parent.isWhite ? "black" : "white" } } }
                MouseArea { anchors.fill: parent; onClicked: bg.tapPoint(parent.idx) }
            } }
        // bar
        Column { x: 6 * bg.pw + 3; y: 200; spacing: 4
            Repeater { model: bg.st.bar[0]; Rectangle { width: 60; height: 60; radius: 30; color: "white"; border.width: bg.sel === 24 ? 6 : 3; border.color: bg.sel === 24 ? root.accent : "black" } } }
        Column { x: 6 * bg.pw + 3; y: 640; spacing: 4
            Repeater { model: bg.st.bar[1]; Rectangle { width: 60; height: 60; radius: 30; color: "#1a1a1a"; border.width: 3; border.color: "#888" } } }
        Rectangle { visible: bg.hintMv !== null && bg.hintMv.f === 24; x: 6 * bg.pw + 1; y: 190; width: bg.pw - 2; height: 84; radius: 10; color: "transparent"; border.width: 7; border.color: root.accent }
        MouseArea { x: 6 * bg.pw; width: bg.pw; height: 500; onClicked: if (bg.phase === 1 && bg.canFrom(24)) bg.sel = 24 }
        // dice in the middle band
        Row { x: 80; y: 480; spacing: 16
            Repeater { model: bg.dice
                Die { width: 90; height: 90; v: modelData; opacity: bg.phase === 1 && bg.diceLeft.indexOf(modelData) < 0 ? 0.3 : 1 } } }
        Row { x: 6 * bg.pw + 120; y: 480; spacing: 16; visible: bg.phase === 1
            Repeater { model: bg.diceLeft.length > 2 ? bg.diceLeft.length : 0
                Rectangle { width: 26; height: 26; radius: 13; color: root.amber; anchors.verticalCenter: parent.verticalCenter } } }
    }
    Row { id: offRow; anchors.top: board.bottom; anchors.topMargin: 16; spacing: 18
        Rectangle { width: bg.hintOn ? 300 : 400; height: 110; radius: 14
            readonly property bool can: bg.targets.some(function(m) { return m.t === -1 })
            border.color: bg.hintMv !== null && bg.hintMv.t === -1 ? "black" : can ? root.amber : "black"; border.width: bg.hintMv !== null && bg.hintMv.t === -1 ? 9 : 4; color: can ? "#fff3d6" : "white"
            Serif { anchors.centerIn: parent; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14
                    text: root.t("Bear off · %1/15", bg.st.off[0]); font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
            MouseArea { anchors.fill: parent; onClicked: { var t = bg.targets.filter(function(m) { return m.t === -1 }); if (t.length) bg.move(t[0]) } } }
        Btn { width: bg.hintOn ? 150 : 200; height: 110; label: root.t("Undo"); dim: bg.phase !== 1 || bg.turnStart === bg.st || endMine.running
              onClicked: if (bg.phase === 1 && bg.turnStart && !endMine.running) { bg.st = bg.turnStart; bg.diceLeft = bg.rolled(bg.dice[0], bg.dice[1]); bg.sel = -100; bg.noAuto = true; autoT.stop(); bg.saveGame() } }
        Btn { width: 150; height: 110; visible: bg.hintOn; label: root.t("Hint"); dim: bg.phase !== 1; onClicked: bg.showHint() }
        Btn { width: bg.hintOn ? 190 : 220; height: 110; filled: bg.phase === 0 || bg.stuck; dim: (bg.phase === 1 && !bg.stuck) || bg.phase >= 2; size: 32
              label: bg.stuck ? root.t("Pass") : root.t("Roll")
              onClicked: { if (bg.phase === 0) bg.myRoll(); else if (bg.stuck) bg.endTurn() } } }
    Row { id: rowB; anchors.top: offRow.bottom; anchors.topMargin: 14; spacing: 18
        Btn { width: 420; height: 90; label: root.t("Options"); onClicked: opts.show() }
        NewBtn { width: 420; height: 90; busy: bg.phase !== 3 && JSON.stringify(bg.st) !== JSON.stringify(B.start(bg.st.v)); filledWhen: bg.phase === 3; onConfirmed: bg.newGame() } }
    Serif { anchors.top: rowB.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(bg.hintText && bg.phase === 1 ? 30 : 36); font.weight: Font.DemiBold
            color: bg.youWon && bg.phase === 3 ? root.green : "black"
            text: (bg.hintText && bg.phase === 1 ? bg.hintText : "") || (bg.msg ? (bg.msgA.length === 2 ? root.t(bg.msg, bg.msgA[0], bg.msgA[1]) : root.t(bg.msg)) : "")
                  || (bg.phase === 1 ? (bg.sel === -100 ? root.t("Tap a checker to move") : root.t("Tap an amber point")) : "") }
    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: bg.kick()
        SetChoice { label: root.t("GAME"); path: "games.backgammon.variant"; dflt: "backgammon"
                    options: [["backgammon", root.t("Backgammon")], ["plakoto", root.t("Plakoto")], ["fevga", root.t("Fevga")]]
                    note: root.t("From the next game.") }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.backgammon.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.backgammon.speed"; dflt: 600
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]]; note: root.t("How long the tablet waits between its moves.") }
        SetToggle { label: root.t("ROLL MY DICE FOR ME"); path: "games.backgammon.autoRoll"; dflt: true }
        SetToggle { label: root.t("PLAY A SINGLE LEGAL MOVE FOR ME"); path: "games.backgammon.autoMove"; dflt: true }
        SetToggle { label: root.t("PASS FOR ME WHEN I CAN'T MOVE"); path: "games.backgammon.autoPass"; dflt: true
                    note: root.t("Off: you tap Pass yourself.") }
    }
}
