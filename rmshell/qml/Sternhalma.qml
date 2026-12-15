import QtQuick
import "Sternhalma.js" as S
import "GameSave.js" as GS
Item {
    id: sh
    // The star of 121 holes (see Sternhalma.js). You play the bottom corner; the other corners belong to the computer
    // players, or to more people when playing pass and play.
    property var st: S.newState({ players: 2 })
    property string humans: "one"      // "one": you are seat 0 and the tablet plays the rest; "all": everybody plays on this tablet
    property int result: -2             // -2 playing, -1 nobody can move, 0.. the winning player
    property int sel: -1                // the marble you picked up
    property var pend: null             // a move waiting for Confirm: { f, t }
    property var lastPath: []           // the holes of the last move, from where the marble was to where it stopped
    property string note: ""            // what happened to the players who had to pass
    property bool thinking: false
    property var srch: null             // the search being thought out in slices (see S.newSearch)
    property string job: ""             // what it is for: "ai" or "hint"
    property var rec: [0, 0, 0]         // wins, losses, draws against the tablet
    property int hints: 0
    property var hintMv: null
    property var hintPath: []
    property string hintText: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property int pause: { var v = Number(root.setting("games.sternhalma.speed", 600)); return v >= 0 && v <= 5000 ? v : 600 }
    readonly property string level: root.setting("games.sternhalma.level", "normal")
    readonly property bool dotsOn: root.setting("games.sternhalma.targets", true) !== false
    readonly property bool lastOn: root.setting("games.sternhalma.showLast", true) !== false
    readonly property bool autoMove: root.setting("games.sternhalma.autoMove", true) !== false
    readonly property bool confirmOn: root.setting("games.sternhalma.confirm", false) === true
    // the board: D is the distance between two holes on the page
    readonly property real dist: 64
    readonly property real cx: 429
    readonly property real cy: 470
    readonly property var cornerTint: ["#d6d6d6", "#f7d6d3", "#d3e1f5", "#f0f0f0", "#d3ecdb", "#fbe9bd"]
    readonly property var cornerCol: ["black", root.accent, root.blue, "white", root.green, root.amber]
    readonly property var computerNames: [root.t("Ada"), root.t("Bram"), root.t("Cees"), root.t("Dirk"), root.t("Els")]
    readonly property bool humanTurn: result === -2 && !thinking && (humans === "all" || st.t === 0)
    readonly property var targets: sel < 0 ? [] : S.reach(st, sel).dest
    readonly property var counts: st.pos.map(function (a, p) { return S.inGoal(st, p) })
    readonly property int viewer: humans === "all" ? st.t : 0       // whose goal is outlined

    function px(c) { return cx + S.UX[c] * dist }
    function py(c) { return cy + S.UY[c] * dist }
    function seatCol(p) { return cornerCol[st.seats[p]] }
    function who(p) {
        if (humans === "all") return root.t("Player %1", p + 1)
        return p === 0 ? root.t("You") : st.n === 2 ? root.t("Tablet") : computerNames[p - 1]
    }
    function clearHint() { hintMv = null; hintPath = []; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: sh.clearHint() }
    onStChanged: clearHint()
    onSelChanged: clearHint()

    // thinking is done in small slices, one per tick of the timer, so the screen stays alive; Options and a new game cancel it
    function startThink(kind) {
        srch = S.newSearch(st, kind === "hint" ? S.HINT : S.LEVELS[S.levelOf(level)])
        job = kind; thinking = true; think.restart()
    }
    function stopThink() { think.stop(); ai.stop(); autoT.stop(); srch = null; job = ""; thinking = false }
    function thought() {
        var kind = job, m = S.searchMove(srch)
        think.stop(); srch = null; job = ""; thinking = false
        if (!m) return
        if (kind === "hint") {
            var k = S.moveKind(st, m)
            if (!hintMv) hints++
            hintMv = m; hintPath = [m.f].concat(S.route(st, m.f, m.t)); hintT.restart()
            hintText = root.t("Hint: move the red-ringed marble to the blue-ringed hole. %1", k.kind === "win" ? root.t("It fills your goal triangle.")
                : k.kind === "enter" ? root.t("It brings a marble into your goal triangle.")
                : k.kind === "straggler" ? root.t("It moves your rearmost marble forward.")
                : k.kind === "chain" ? root.t("A chain of jumps brings a marble %1 steps closer.", k.n)
                : root.t("It moves a marble closer to the goal."))
        } else play(m)
    }
    Timer { id: think; interval: 10; repeat: true; onTriggered: if (sh.srch && S.stepSearch(sh.srch, 30)) sh.thought() }
    // what happens next: the tablet's turn after its pause, or your only move played for you
    function nextStep() {
        if (result !== -2 || opts.shown || thinking) return
        if (humans === "one" && st.t !== 0) { thinking = true; ai.restart() }
        else if (autoMove && S.moves(st).length === 1) { thinking = true; autoT.restart() }
    }
    Timer { id: ai; interval: sh.pause; onTriggered: sh.startThink("ai") }
    Timer { id: autoT; interval: Math.max(sh.pause, 400); onTriggered: { sh.thinking = false; if (!opts.shown) sh.play(S.moves(sh.st)[0]) } }

    function save() {
        sys.writeData("sternhalma_game", JSON.stringify({ rec: rec, game: result === -2 ? { s: st, last: lastPath, hints: hints, humans: humans } : null }))
    }
    function finish(code) {
        result = code; sel = -1; pend = null; stopThink()
        if (humans === "one") { var r = rec.slice(); r[code === 0 ? 0 : code < 0 ? 2 : 1]++; rec = r }
        save()
    }
    function play(m) {
        var mover = st.t, path = [m.f].concat(S.route(st, m.f, m.t))
        var r = S.apply(st, m), skipped = S.settle(r)
        lastPath = path; sel = -1; pend = null; st = r
        var w = S.winner(r, mover)
        if (w >= 0) return finish(w)
        if (skipped === null) return finish(-1)
        note = skipped.length === 1 ? (skipped[0] === 0 && humans === "one" ? root.t("You have no move and pass.") : root.t("%1 has no move and passes.", who(skipped[0]))) : skipped.length > 1 ? root.t("Some players have no move and pass.") : ""
        save()
        nextStep()
    }
    // the hole nearest to a point on the board, and how far away it is in hole distances
    function nearest(x, y, among) {
        var best = -1, bd = 1e9
        for (var i = 0; i < among.length; i++) {
            var c = among[i], d = Math.sqrt((px(c) - x) * (px(c) - x) + (py(c) - y) * (py(c) - y)) / dist
            if (d < bd) { bd = d; best = c }
        }
        return { c: best, d: bd }
    }
    readonly property var allHoles: { var a = []; for (var i = 0; i < S.HOLES; i++) a.push(i); return a }
    // a tap: a marble of yours picks it up, a hole you can reach moves it there. A tap near a reachable hole counts as on it.
    function tap(x, y) {
        if (!humanTurn) return
        var h = nearest(x, y, allHoles)
        if (h.d > 0.8) h = nearest(x, y, targets)
        if (st.g[h.c] !== st.t && targets.indexOf(h.c) < 0 && (sel < 0 || st.g[h.c] < 0)) {   // picking up: snap to the nearest own marble that can move
            var own = st.pos[st.t].filter(function (c) { return S.reach(st, c).dest.length > 0 }), o = nearest(x, y, own)
            if (o.c >= 0 && o.d <= 1.0) h = o
        }
        if (h.d > 1.2 || h.c < 0) { sel = -1; pend = null; return }
        pend = null
        if (st.g[h.c] === st.t) {
            if (h.c === sel) { sel = -1; return }
            if (!S.reach(st, h.c).dest.length) { note = root.t("That marble is blocked."); sel = -1; return }
            note = ""; sel = h.c; return
        }
        if (sel < 0) return
        if (targets.indexOf(h.c) < 0) { var n = nearest(x, y, targets); if (n.d > 1.2) { sel = -1; return } h = n }
        var m = { f: sel, t: h.c }
        if (confirmOn) { pend = m; return }
        play(m)
    }
    function reset() {
        stopThink(); clearHint()
        st = S.newState({ players: root.setting("games.sternhalma.players", 2), pass: root.setting("games.sternhalma.pass", true) !== false,
                          stop: root.setting("games.sternhalma.stop", true) !== false, anti: root.setting("games.sternhalma.anti", true) !== false })
        humans = root.setting("games.sternhalma.opponent", "computer") === "two" ? "all" : "one"
        lastPath = []; sel = -1; pend = null; result = -2; hints = 0; note = ""
        save()
        nextStep()
    }
    function status() {
        if (result === 0 && humans === "one") return root.t("You win!")
        if (result >= 0) return root.t("%1 wins", who(result))
        if (result === -1) return root.t("Nobody can move: a draw")
        if (thinking && job === "hint") return root.t("Looking for a good move…")
        if (thinking && humans === "one" && st.t !== 0) return root.t("%1 is thinking…", who(st.t))
        if (pend) return root.t("Tap Confirm to play this move")
        if (sel >= 0) return dotsOn ? root.t("Tap a ringed hole to move there") : root.t("Tap a hole to move there")
        return humans === "one" ? root.t("Your move: tap a marble") : root.t("%1 to move: tap a marble", who(st.t))
    }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        if (startPage.indexOf("#options") >= 0) Qt.callLater(function () { opts.show() })
        var o = GS.parse(sys.readData("sternhalma_game"), function (d) { return GS.isArr(d.rec, 3) })
        if (o) rec = o.rec
        var g = o && o.game ? o.game : null
        if (g && S.validGame(g)) {
            st = g.s; humans = g.humans; hints = g.hints; lastPath = g.last || []
            nextStep()
        } else reset()
    }
    Component.onDestruction: stopThink()
    function showHint() { if (humanTurn) startThink("hint") }

    // the lines of the path to show: the move waiting for Confirm, the hint, or the last move
    readonly property var lines: {
        var path = pend ? [pend.f].concat(S.route(st, pend.f, pend.t)) : hintMv ? hintPath : lastOn ? lastPath : []
        var col = pend || hintMv ? root.blue : root.amber, out = []
        for (var i = 0; i + 1 < path.length; i++) {
            var ax = px(path[i]), ay = py(path[i]), bx = px(path[i + 1]), by = py(path[i + 1])
            out.push({ x: ax, y: ay, len: Math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay)), ang: Math.atan2(by - ay, bx - ax) * 180 / Math.PI, col: col })
        }
        return out
    }

    AppHeader { id: hd; title: root.t("Chinese Checkers"); note: root.t("W %1 · L %2 · D %3", sh.rec[0], sh.rec[1], sh.rec[2]) + (sh.hints > 0 && sh.result === 0 && sh.humans === "one" ? " · " + (sh.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", sh.hints)) : "") }
    Serif { id: msg; anchors.top: hd.bottom; width: 858; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(36); font.weight: Font.DemiBold
            color: sh.result === 0 && sh.humans === "one" ? root.green : sh.result > 0 && sh.humans === "one" ? root.accent : "black"; text: sh.status() }
    Row {
        id: strip; anchors.top: msg.bottom; width: 858
        Repeater {
            model: sh.st.n
            Item {
                width: 858 / sh.st.n; height: 90
                Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 10; color: "transparent"; border.width: sh.result === -2 && sh.st.t === index ? 4 : 0; border.color: "black" }
                Rectangle { x: 12; y: 12; width: 26; height: 26; radius: 13; color: sh.seatCol(index); border.width: 3; border.color: "black" }
                Text { x: 46; y: 6; width: parent.width - 52; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(sh.st.n > 4 ? 24 : 28); font.weight: Font.DemiBold; text: sh.who(index) }
                Text { x: 12; y: 44; font.family: root.serif; font.pixelSize: root.fs(sh.st.n > 4 ? 22 : 26); color: "#555"; text: root.t("%1 / %2 home", sh.counts[index], S.MARBLES) }
            }
        }
    }
    Item {
        id: board; anchors.top: strip.bottom; anchors.topMargin: 8; width: 858; height: 940
        Repeater {                                                   // the holes; the corners are tinted, your goal is outlined
            model: S.HOLES
            Rectangle {
                readonly property int k: S.CORNER[index]
                readonly property bool mine: k >= 0 && k === S.goalOf(sh.st.seats[sh.viewer])
                x: sh.px(index) - width / 2; y: sh.py(index) - width / 2; width: 30; height: 30; radius: 15
                color: k >= 0 && sh.st.seats.indexOf(k) >= 0 ? sh.cornerTint[k] : mine ? sh.cornerTint[sh.st.seats[sh.viewer]] : "#eeeeee"
                border.width: mine ? 4 : 2; border.color: mine ? sh.seatCol(sh.viewer) === "white" ? "black" : sh.seatCol(sh.viewer) : "#aaa"
            }
        }
        Repeater {
            model: sh.lines
            Rectangle { x: modelData.x; y: modelData.y - 3; width: modelData.len; height: 6; color: modelData.col; rotation: modelData.ang; transformOrigin: Item.Left }
        }
        Repeater {
            model: S.HOLES
            Item {
                id: hole
                readonly property int v: sh.st.g[index]
                readonly property bool isTarget: sh.targets.indexOf(index) >= 0
                x: sh.px(index); y: sh.py(index)
                Rectangle { visible: hole.isTarget && sh.dotsOn; anchors.centerIn: parent; width: 48; height: 48; radius: 24; color: "white"; border.width: 6; border.color: root.green }
                Rectangle { visible: hole.isTarget && sh.pend !== null && sh.pend.t === index; anchors.centerIn: parent; width: 48; height: 48; radius: 24; color: "white"; border.width: 8; border.color: root.blue }
                Rectangle { visible: hole.v >= 0; anchors.centerIn: parent; width: 54; height: 54; radius: 27; color: hole.v >= 0 ? sh.seatCol(hole.v) : "white"; border.width: 3; border.color: "black" }
                Rectangle { visible: sh.sel === index; anchors.centerIn: parent; width: 64; height: 64; radius: 32; color: "transparent"; border.width: 8; border.color: root.blue }
                Rectangle { visible: sh.lastOn && sh.lastPath.length > 1 && sh.lastPath[0] === index && hole.v < 0; anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: root.amber }
                Rectangle { visible: sh.hintMv !== null && sh.hintMv.f === index; anchors.centerIn: parent; width: 64; height: 64; radius: 32; color: "transparent"; border.width: 7; border.color: root.accent }
                Rectangle { visible: sh.hintMv !== null && sh.hintMv.t === index; anchors.centerIn: parent; width: 56; height: 56; radius: 28; color: "transparent"; border.width: 8; border.color: root.blue }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: function (mouse) { sh.tap(mouse.x, mouse.y) } }
    }
    Serif { id: sub; anchors.top: board.bottom; anchors.topMargin: 6; width: 858; height: 76; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(sh.hintText ? 30 : 26); color: sh.hintText ? "black" : "#777"
            text: sh.hintText ? sh.hintText : sh.note ? sh.note : root.t("Tap a marble, then where it should go. Chains of jumps are found for you.") }
    Row {
        visible: sh.pend !== null
        anchors.bottom: btns.top; anchors.bottomMargin: 14; width: 858; spacing: 12
        Btn { width: 423; label: root.t("Confirm"); filled: true; onClicked: sh.play(sh.pend) }
        Btn { width: 423; label: root.t("Cancel"); onClicked: { sh.pend = null; sh.sel = -1 } }
    }
    Row {
        id: btns
        anchors.bottom: parent.bottom; width: 858; spacing: sh.hintOn ? 9 : 12
        Btn { width: 280; visible: sh.hintOn; label: root.t("Hint"); dim: !sh.humanTurn; onClicked: sh.showHint() }
        Btn { width: sh.hintOn ? 280 : 423; label: root.t("Options"); onClicked: { sh.stopThink(); sh.clearHint(); opts.show() } }
        NewBtn { width: sh.hintOn ? 280 : 423; busy: sh.result === -2 && sh.lastPath.length > 0; filledWhen: sh.result !== -2; onConfirmed: sh.reset() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: sh.nextStep()
        SetChoice { label: root.t("PLAYERS"); path: "games.sternhalma.players"; dflt: 2; note: root.t("From the next game.")
                    options: [[2, "2"], [3, "3"], [4, "4"], [6, "6"]] }
        SetChoice { label: root.t("OPPONENTS"); path: "games.sternhalma.opponent"; dflt: "computer"
                    note: root.t("Against the computer you play the bottom corner and the tablet plays the others. From the next game.")
                    options: [["computer", root.t("Computer")], ["two", root.t("Pass and play")]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.sternhalma.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.sternhalma.speed"; dflt: 600; note: root.t("The pause before the computer starts thinking.")
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetToggle { label: root.t("PASS THROUGH OTHER TRIANGLES"); path: "games.sternhalma.pass"; dflt: true
                    note: root.t("On: a chain of jumps may land in a triangle that is not yours on the way. From the next game.") }
        SetToggle { label: root.t("STOP IN OTHER TRIANGLES"); path: "games.sternhalma.stop"; dflt: true
                    note: root.t("Off: a move may not end in a triangle that is neither your start nor your goal, unless the marble is already in it. From the next game.") }
        SetToggle { label: root.t("HOLES HELD BY OTHERS COUNT AS YOURS"); path: "games.sternhalma.anti"; dflt: true
                    note: root.t("On: you win when every hole of your goal is full and at least one is yours, so a marble that never left cannot block you. Off: all ten marbles must be in. From the next game.") }
        SetToggle { label: root.t("SHOW WHERE A MARBLE CAN GO"); path: "games.sternhalma.targets"; dflt: true }
        SetToggle { label: root.t("SHOW THE LAST MOVE"); path: "games.sternhalma.showLast"; dflt: true }
        SetToggle { label: root.t("PLAY MY ONLY MOVE FOR ME"); path: "games.sternhalma.autoMove"; dflt: true }
        SetToggle { label: root.t("CONFIRM MOVES BEFORE THEY ARE PLAYED"); path: "games.sternhalma.confirm"; dflt: false }
    }
}
