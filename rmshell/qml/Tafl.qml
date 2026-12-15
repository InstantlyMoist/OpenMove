import QtQuick
import "Tafl.js" as T
import "GameSave.js" as GS
Item {
    id: tf
    property var st: T.newState({ board: "brandubh" })
    property var hist: []               // position keys so far, to spot threefold repetition
    property var last: null             // the last move { f, t }
    property int you: 1                 // side you play (1 attackers, 2 defenders), 0 = two players on this tablet
    property int sel: -1
    property var pend: null             // a move waiting for Confirm
    property int result: 0              // 0 playing, 1 attackers took the king, 2 king escaped, 3 / 4 no move left for defenders / attackers, 5 draw, 6 defenders repeated (Copenhagen), 7 defenders shut in (Copenhagen)
    property bool thinking: false
    property var srch: null             // the search being thought out in slices (see T.newSearch)
    property string job: ""            // what it is for: "ai" or "hint"
    readonly property int pause: { var v = Number(root.setting("games.tafl.speed", 600)); return v >= 0 && v <= 5000 ? v : 600 }
    readonly property int level: T.levelOf(root.setting("games.tafl.level", "normal"))
    property var rec: [0, 0, 0]         // wins, losses, draws against the tablet
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool dotsOn: root.setting("games.tafl.dots", true) !== false
    readonly property bool dangerOn: root.setting("games.tafl.danger", true) !== false
    readonly property bool confirmOn: root.setting("games.tafl.confirm", false) === true
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    readonly property real cs: 858 / st.n
    readonly property bool humanTurn: result === 0 && !thinking && (you === 0 || st.side === you)
    readonly property var targets: sel < 0 ? [] : T.movesFrom(st, sel)
    readonly property var danger: dangerOn && humanTurn ? T.threatened(st, st.side) : []

    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: tf.clearHint() }
    function showHint() {
        if (!humanTurn) return
        startThink("hint")
    }
    // thinking is done in small slices, one per tick of the timer, so the screen stays alive; Options and a new game cancel it
    function startThink(kind) {
        srch = kind === "hint" ? T.newSearch(st, T.HINT) : T.levelSearch(st, level)
        job = kind; thinking = true; think.restart()
    }
    function stopThink() { think.stop(); ai.stop(); srch = null; job = ""; thinking = false }
    function thought() {
        var kind = job, m = T.searchMove(srch)
        think.stop(); srch = null; job = ""; thinking = false
        if (!m) return
        if (kind === "hint") {
            var r = T.hintFor(st, m)
            if (!hintMv) hints++
            hintMv = r.m; hintText = root.t("Hint: move the dark-ringed piece to the blue-ringed square. %1", root.t(r.why)); hintT.restart()
        } else play(m)
    }
    Timer { id: think; interval: 10; repeat: true; onTriggered: if (tf.srch && T.stepSearch(tf.srch, 30)) tf.thought() }
    // the tablet's turn, after the pause
    function tabletTurn() { if (result === 0 && you > 0 && st.side !== you && !opts.shown) { thinking = true; ai.restart() } }
    onStChanged: clearHint()
    onSelChanged: clearHint()

    function save() {
        sys.writeData("tafl_game", JSON.stringify({ rec: rec, game: result === 0 ? { st: st, hist: hist, you: you, last: last } : null }))
    }
    function sideName(s) { return s === 1 ? root.t("Attackers") : root.t("Defenders") }
    // the text for a finished game
    function endText() {
        return [ "", root.t("Attackers win: the king is captured"), root.t("Defenders win: the king escaped"), root.t("Attackers win: the defenders have no move"),
                 root.t("Defenders win: the attackers have no move"), root.t("Draw: the same position came up three times"),
                 root.t("Attackers win: the defenders repeated the position three times"), root.t("Attackers win: all defenders are shut in") ][result]
    }
    function iWon() { return you > 0 && (result === 1 || result === 3 || result >= 6 ? you === 1 : result === 2 || result === 4 ? you === 2 : false) }
    function finish(code) {
        result = code; sel = -1; pend = null; stopThink()
        if (you > 0) { var r = rec.slice(); r[code === 5 ? 2 : iWon() ? 0 : 1]++; rec = r }
        save()
    }
    function play(m) {
        st = T.apply(st, m); last = m; sel = -1; pend = null
        var k = T.key(st)
        hist = hist.concat([k])
        var w = T.winner(st)
        if (w) return finish(st.win === 1 && T.encircled(st) ? 7 : st.win ? st.win : (w === 1 ? 3 : 4))
        var rp = T.repetition(st, hist)
        if (rp) return finish(rp)
        save()
        tabletTurn()
    }
    function tap(i) {
        if (!humanTurn) return
        if (sel >= 0 && targets.indexOf(i) >= 0) {
            var m = { f: sel, t: i }
            if (confirmOn) { pend = m; return }
            play(m); return
        }
        pend = null
        var p = st.b[i]
        sel = p !== 0 && (p === 1 ? 1 : 2) === st.side && T.movesFrom(st, i).length ? i : -1
    }
    function reset() {
        stopThink(); clearHint()
        var cap = root.setting("games.tafl.kingCap", 0), as = root.setting("games.tafl.playAs", "attackers")
        st = T.newState({ board: root.setting("games.tafl.board", "brandubh"), armed: root.setting("games.tafl.kingArmed", true) !== false,
                          cap: cap, edge: root.setting("games.tafl.escape", "edge") === "edge" })
        you = root.setting("games.tafl.opponent", "computer") === "two" ? 0 : as === "random" ? 1 + Math.floor(Math.random() * 2) : as === "defenders" ? 2 : 1
        hist = [T.key(st)]; last = null; sel = -1; pend = null; result = 0; hints = 0
        save()
        tabletTurn()
    }
    Timer { id: ai; interval: tf.pause; onTriggered: tf.startThink("ai") }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        if (startPage.indexOf("#options") >= 0) Qt.callLater(function () { opts.show() })
        var o = GS.parse(sys.readData("tafl_game"), function (d) { return GS.isArr(d.rec, 3) })
        if (o) rec = o.rec
        var g = o && o.game ? o.game : null
        if (g && T.validGame(g)) {
            st = g.st; hist = g.hist; you = g.you; last = g.last
            tabletTurn()
        } else reset()
    }
    Component.onDestruction: stopThink()

    AppHeader { id: hd; title: root.t("Hnefatafl"); note: root.t("W %1 · L %2 · D %3", tf.rec[0], tf.rec[1], tf.rec[2]) + (tf.hints > 0 && tf.iWon() ? " · " + (tf.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", tf.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(28); color: "#777"
            text: tf.you === 1 ? root.t("You are the attackers: capture the king")
                : tf.you === 2 ? (tf.st.edge ? root.t("You are the defenders: bring the king to the edge") : root.t("You are the defenders: bring the king to a corner"))
                : tf.st.edge ? root.t("Attackers capture the king, defenders bring it to the edge") : root.t("Attackers capture the king, defenders bring it to a corner") }
    Item {
        id: board
        y: hd.y + hd.height + 70; width: 858; height: 858
        Repeater {
            model: tf.st.n * tf.st.n
            Rectangle {
                id: cell
                readonly property int r: Math.floor(index / tf.st.n)
                readonly property int c: index % tf.st.n
                readonly property int p: tf.st.b[index]
                readonly property bool onLast: tf.last !== null && (tf.last.f === index || tf.last.t === index)
                readonly property bool isTarget: tf.targets.indexOf(index) >= 0
                x: c * tf.cs; y: r * tf.cs; width: tf.cs; height: tf.cs
                color: onLast ? "#cfe0f7" : index === T.throne(tf.st) ? "#e6dcc3" : T.isGoal(tf.st, index) ? "#fbe8bf" : "white"
                border.width: tf.sel === index ? 7 : 1; border.color: tf.sel === index ? root.accent : "#999"
                Rectangle {
                    visible: cell.p !== 0
                    anchors.centerIn: parent; width: tf.cs * 0.76; height: width; radius: width / 2
                    color: cell.p === 1 ? "#1c1c1c" : "white"
                    border.width: 4; border.color: "black"
                    Text { visible: cell.p === 3; anchors.centerIn: parent; text: "♚"; font.family: "DejaVu Sans"; font.pixelSize: tf.cs * 0.5; color: "black" }
                }
                Rectangle { visible: tf.dotsOn && cell.isTarget; anchors.centerIn: parent; width: tf.cs * 0.28; height: width; radius: width / 2; color: root.green }
                Rectangle { visible: tf.danger.indexOf(index) >= 0; anchors.centerIn: parent; width: tf.cs * 0.92; height: width; radius: width / 2
                            color: "transparent"; border.width: 5; border.color: root.accent }
                Rectangle { visible: tf.pend !== null && tf.pend.t === index; anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 6; border.color: root.blue }
                Rectangle { visible: tf.hintMv !== null && (tf.hintMv.f === index || tf.hintMv.t === index); anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 7
                            border.color: tf.hintMv !== null && tf.hintMv.f === index ? "black" : root.blue }
                MouseArea { anchors.fill: parent; onClicked: tf.tap(index) }
            }
        }
    }
    Serif { id: msg; anchors.top: board.bottom; anchors.topMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(40); font.weight: Font.DemiBold
            color: tf.result === 0 ? "black" : tf.iWon() ? root.green : tf.result === 5 || tf.you === 0 ? "black" : root.accent
            text: tf.result !== 0 ? tf.endText()
                : tf.thinking && tf.you > 0 && tf.st.side !== tf.you ? root.t("Tablet is thinking…")
                : tf.pend ? root.t("Tap Confirm to play this move")
                : tf.sel >= 0 ? root.t("Tap a square to move there")
                : tf.you === 0 ? (tf.st.side === 1 ? root.t("Attackers to move") : root.t("Defenders to move"))
                : root.t("Your move: tap a piece") }
    Serif { anchors.top: msg.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(tf.hintText ? 32 : 26); color: tf.hintText ? "black" : "#777"
            text: tf.hintText ? tf.hintText : root.t("Attackers: %1 · Defenders: %2 and the king", tf.st.na, tf.st.nd) }
    Row {
        visible: tf.pend !== null
        anchors.bottom: btns.top; anchors.bottomMargin: 20; width: 858; spacing: 12
        Btn { width: 423; label: root.t("Confirm"); filled: true; onClicked: tf.play(tf.pend) }
        Btn { width: 423; label: root.t("Cancel"); onClicked: { tf.pend = null; tf.sel = -1 } }
    }
    Row {
        id: btns
        anchors.bottom: parent.bottom; width: 858; spacing: tf.hintOn ? 9 : 12
        Btn { width: 280; visible: tf.hintOn; label: root.t("Hint"); dim: !tf.humanTurn; onClicked: tf.showHint() }
        Btn { width: tf.hintOn ? 280 : 423; label: root.t("Options"); onClicked: { tf.stopThink(); tf.clearHint(); opts.show() } }
        NewBtn { width: tf.hintOn ? 280 : 423; busy: tf.result === 0 && tf.hist.length > 1; filledWhen: tf.result !== 0; onConfirmed: tf.reset() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: tf.tabletTurn()
        SetChoice { label: root.t("BOARD"); path: "games.tafl.board"; dflt: "brandubh"; note: root.t("From the next game.")
                    options: [["brandubh", root.t("Brandubh 7x7")], ["tablut", root.t("Tablut 9x9")], ["copenhagen", root.t("Copenhagen 11x11")]] }
        SetChoice { label: root.t("PLAY AS"); path: "games.tafl.playAs"; dflt: "attackers"; note: root.t("From the next game.")
                    options: [["attackers", root.t("Attackers")], ["defenders", root.t("Defenders")], ["random", root.t("Random")]] }
        SetChoice { label: root.t("OPPONENT"); path: "games.tafl.opponent"; dflt: "computer"; note: root.t("From the next game.")
                    options: [["computer", root.t("Tablet")], ["two", root.t("2 players")]] }
        SetChoice { label: root.t("TABLET'S LEVEL"); path: "games.tafl.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("TABLET'S SPEED"); path: "games.tafl.speed"; dflt: 600; note: root.t("The pause before the tablet starts thinking.")
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetToggle { label: root.t("KING IS ARMED (HELPS CAPTURE)"); path: "games.tafl.kingArmed"; dflt: true; note: root.t("From the next game.") }
        SetChoice { label: root.t("KING CAPTURED BY"); path: "games.tafl.kingCap"; dflt: 0; note: root.t("From the next game.")
                    options: [[0, root.t("Board default")], [2, root.t("2 sides")], [4, root.t("4 sides")]] }
        SetChoice { label: root.t("TABLUT: KING ESCAPES TO"); path: "games.tafl.escape"; dflt: "edge"; note: root.t("From the next game.")
                    options: [["edge", root.t("Any edge")], ["corner", root.t("A corner")]] }
        SetToggle { label: root.t("SHOW MOVE DOTS"); path: "games.tafl.dots"; dflt: true }
        SetToggle { label: root.t("RING PIECES IN DANGER"); path: "games.tafl.danger"; dflt: true }
        SetToggle { label: root.t("CONFIRM MOVES BEFORE THEY ARE PLAYED"); path: "games.tafl.confirm"; dflt: false }
    }
}
