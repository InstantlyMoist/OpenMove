import QtQuick
import "Pachisi.js" as P
import "GameSave.js" as GS
Item {
    id: pc
    width: 858; height: 1600
    // seats are in turn order (anticlockwise); st.arms[seat] is the arm a seat plays from: 0 bottom, 1 right, 2 top, 3 left
    readonly property real cs: 57                                   // one square of the 15 x 15 grid
    readonly property var fills: ["#222222", root.accent, root.blue, root.amber]
    readonly property var inks: ["white", "white", "white", "black"]
    readonly property var tints: ["#e6e6e6", "#f8d9d6", "#d6e4f7", "#fbe8bf"]
    readonly property var deep: ["#c4c4c4", "#eeb0aa", "#a6c4ee", "#f5d083"]
    readonly property var cpuNames: ["", "Ada", "Bram", "Cees"]   // t: "Tablet"  // t: "Ada"  // t: "Bram"  // t: "Cees"
    property var st: P.newState({ rules: "classic", n: 2, teams: false })
    property string vs: "computer"                                  // "computer" or "two" (everyone is a person)
    property var rec: [0, 0]
    property var lines: []                                          // what just happened, one sentence per line
    property var thrown: null                                       // the last throw: { roll, up, who }
    property var lastMv: null                                       // the last move: { r, c } of the square it landed on
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property string level: root.setting("games.pachisi.level", "normal")
    readonly property int speed: root.setting("games.pachisi.speed", 600)
    readonly property bool autoThrow: root.setting("games.pachisi.autoThrow", true) !== false
    readonly property bool autoMove: root.setting("games.pachisi.autoMove", true) !== false
    readonly property bool autoPass: root.setting("games.pachisi.autoPass", true) !== false
    readonly property bool showLand: root.setting("games.pachisi.showLand", true) !== false
    readonly property var moves: P.legalMoves(st)
    readonly property bool over: st.phase === "over"
    readonly property bool humanTurn: !over && human(st.turn)
    readonly property bool choosing: humanTurn && st.phase === "move" && moves.length > 0
    readonly property bool stuck: humanTurn && st.phase === "move" && moves.length === 0
    readonly property var toks: boardTokens()
    readonly property var ringXY: { var a = []; for (var i = 0; i < P.RING; i++) a.push(P.ringCell(i)); return a }

    function human(seat) { return vs === "two" || seat === 0 }
    function seatName(seat) {
        if (vs === "two") return root.t("Player %1", seat + 1)
        if (seat === 0) return root.t("You")                           // t: "You"
        return root.t(st.n === 2 ? "Tablet" : cpuNames[seat])
    }
    function seatOfArm(arm) { return st.arms.indexOf(arm) }
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    function boardTokens() {
        var by = {}, out = []
        for (var o = 0; o < st.n; o++) for (var t = 0; t < 4; t++) {
            var p = st.pos[o][t]
            if (p < 0 || p >= P.DONE) continue
            var rc = P.pathCell(st.arms[o], p), k = rc[0] * 15 + rc[1]
            var e = { o: o, t: t, r: rc[0], c: rc[1], i: 0, n: 1 }
            if (!by[k]) by[k] = []
            by[k].push(e); out.push(e)
        }
        for (var key in by) by[key].forEach(function (e, i) { e.i = i; e.n = by[key].length })
        return out
    }
    function moveOf(o, t) { for (var i = 0; i < moves.length; i++) if (moves[i].o === o && moves[i].t === t) return moves[i]; return null }

    // ---- saving
    function save() {
        sys.writeData("pachisi_game", JSON.stringify({ rec: rec, game: over ? null : { st: st, vs: vs, hints: hints, thrown: thrown, lastMv: lastMv } }))
    }
    function load() {
        var d = GS.parse(sys.readData("pachisi_game"), function (o) { return GS.isArr(o.rec, 2) && o.rec.every(function (v) { return GS.isInt(v, 0, 1000000) }) })
        if (d) rec = d.rec
        var g = d ? d.game : null
        if (!g || !P.validState(g.st) || (g.vs !== "computer" && g.vs !== "two") || !GS.isInt(g.hints, 0, 100000)) return false
        st = g.st; vs = g.vs; hints = g.hints
        var th = g.thrown
        thrown = th && GS.isInt(th.roll, 1, 25) && GS.isInt(th.up, -1, 6) && GS.isInt(th.who, 0, 3) ? { roll: th.roll, up: th.up, who: th.who } : null
        var lm = g.lastMv
        lastMv = lm && GS.isInt(lm.r, 0, 14) && GS.isInt(lm.c, 0, 14) ? { r: lm.r, c: lm.c } : null
        lines = [root.t("Welcome back. The game goes on.")]
        schedule()
        return true
    }

    // ---- a game
    function newGame() {
        bot.stop(); clearHint()
        var n = root.setting("games.pachisi.players", 2)
        vs = root.setting("games.pachisi.opponent", "computer") === "two" ? "two" : "computer"
        st = P.newState({ rules: root.setting("games.pachisi.rules", "classic") === "simple" ? "simple" : "classic", n: n === 3 || n === 4 ? n : 2,
                          teams: root.setting("games.pachisi.teams", false) === true })
        lines = []; thrown = null; lastMv = null; hints = 0
        save(); schedule()
    }
    // What is next: the computer's turns, and the steps the player asked to be done automatically.
    function pending() {
        if (over) return false
        if (st.phase === "throw") return !human(st.turn) || autoThrow
        if (moves.length === 0) return !human(st.turn) || autoPass
        return !human(st.turn) || (moves.length === 1 && autoMove)
    }
    function schedule() { if (!opts.shown && pending()) bot.restart(); else bot.stop() }
    function step() {
        if (opts.shown || !pending()) return
        if (st.phase === "throw") doThrow()
        else if (moves.length === 0) doPass()
        else play(human(st.turn) ? moves[0] : P.chooseMove(st, moves, level, Math.random))
    }
    function doThrow() {
        clearHint()
        st = P.throwDie(st, Math.random)
        thrown = { roll: st.roll, up: st.up, who: st.turn }
        lines = [root.t("%1 threw %2.", seatName(st.turn), st.roll)]
        save(); schedule()
    }
    function doPass() {
        clearHint()
        var who = st.turn, again = P.grace(st.rules, st.roll)
        lines = [who === 0 && vs === "computer" ? root.t("You have no move.") : root.t("%1 has no move.", seatName(who))]
        if (again) lines.push(throwsAgain(who))
        st = P.pass(st)
        save(); schedule()
    }
    function throwsAgain(who) { return who === 0 && vs === "computer" ? root.t("You throw again.") : root.t("%1 throws again.", seatName(who)) }
    function play(mv) {
        clearHint()
        var who = st.turn, nm = seatName(who), roll = st.roll, tk = mv.t + 1, l
        if (mv.fin) l = root.t("%1 threw %2 and took token %3 to the centre.", nm, roll, tk)
        else if (mv.cap.length) l = mv.cap[0].o === 0 && vs === "computer" ? root.t("%1 threw %2, moved token %3 and sent one of your tokens home.", nm, roll, tk)
                                                                            : root.t("%1 threw %2, moved token %3 and sent a token of %4 home.", nm, roll, tk, seatName(mv.cap[0].o))
        else if (mv.enter) l = root.t("%1 threw %2 and brought token %3 out.", nm, roll, tk)
        else l = root.t("%1 threw %2 and moved token %3.", nm, roll, tk)
        var rc = P.pathCell(st.arms[mv.o], mv.to)
        lastMv = mv.fin ? null : { r: rc[0], c: rc[1] }
        st = P.applyMove(st, mv)
        lines = [l]
        if (st.phase === "throw") lines.push(throwsAgain(who))
        if (over) finish()
        save(); schedule()
    }
    function finish() {
        if (vs === "computer") { var z = rec.slice(); z[P.teamOf(st, 0) === st.winner ? 0 : 1]++; rec = z }
    }
    function winLine() {
        var w = st.winner
        if (st.teams) return w === 0 && vs === "computer" ? root.t("You and %1 win!", seatName(2)) : root.t("%1 and %2 win.", seatName(w), seatName(w + 2))
        return w === 0 && vs === "computer" ? root.t("You win!") : root.t("%1 wins.", seatName(w))
    }
    readonly property string statusLine: {
        if (over) return winLine()
        var nm = seatName(st.turn)
        if (hintText) return hintText
        if (st.phase === "throw") return human(st.turn) ? (vs === "two" ? root.t("%1: throw!", nm) : root.t("Your turn: throw!")) : root.t("%1 is throwing…", nm)
        if (!human(st.turn)) return root.t("%1 is choosing…", nm)
        return stuck ? root.t("No move. Tap Pass.") : root.t("Choose a token to move.")
    }

    // ---- taps
    function tapToken(o, t) {
        if (!choosing || o !== P.mover(st)) return
        var m = moveOf(o, t)
        if (m) play(m)
    }
    function tapSquare(r, c) {
        if (!choosing) return
        var hit = moves.filter(function (m) { if (m.enter) return false; var rc = P.pathCell(st.arms[m.o], m.from); return rc[0] === r && rc[1] === c })
        if (hit.length === 1) play(hit[0])                          // two movable tokens here: the Token buttons decide
    }
    function showHint() {
        if (!choosing) return
        var r = P.hint(st, moves)
        if (!r) return
        if (!hintMv) hints++
        hintMv = r.m
        hintText = root.t("Hint: move token %1. %2", r.m.t + 1, root.t(r.why))
        hintT.restart()
    }
    function openOptions() { bot.stop(); opts.show() }
    Timer { id: hintT; interval: 8000; onTriggered: pc.clearHint() }
    Timer { id: bot; interval: Math.max(30, pc.speed); onTriggered: pc.step() }
    Component.onCompleted: {
        if (!load()) newGame()
        if (root.page.indexOf("#hint") > 0) Qt.callLater(showHint)
        if (root.page.indexOf("#options") > 0) openOptions()
    }

    AppHeader { id: hd; title: root.t("Pachisi"); note: root.t("W %1 · L %2", pc.rec[0], pc.rec[1]) + (pc.hints > 0 && pc.over && pc.vs === "computer" && pc.st.winner === 0 ? " · " + (pc.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", pc.hints)) : "") }

    // what happened, and what to do
    Column { id: msg; y: hd.y + hd.height + 4; width: 858; spacing: 2
        Repeater { model: pc.lines
            Serif { width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(27); color: "#555"; elide: Text.ElideRight; text: modelData } }
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
                color: pc.over ? (pc.st.winner === 0 && pc.vs === "computer" ? root.green : root.accent) : pc.hintText ? root.accent : "black"; text: pc.statusLine } }

    // the board
    Item {
        id: board; x: 1; y: 276; width: 15 * pc.cs; height: width
        Repeater { model: P.RING                                    // the ring: 13 squares to an arm, castles marked with a star
            Rectangle { readonly property int arm: Math.floor(index / P.ARM_SQ)
                readonly property int k: index % P.ARM_SQ
                x: pc.ringXY[index][1] * pc.cs; y: pc.ringXY[index][0] * pc.cs; width: pc.cs; height: pc.cs
                color: pc.seatOfArm(arm) < 0 ? "#f4f4f4" : k === 6 ? pc.deep[arm] : pc.tints[arm]; border.width: k === 6 ? 4 : 2; border.color: "black"
                Text { visible: P.isSafeRing(index, pc.st.rules); anchors.centerIn: parent; text: "★"; font.family: "DejaVu Sans"; font.pixelSize: 34; color: "#555" } } }
        Repeater { model: 4 * P.HOME_LEN                            // each arm's own middle column
            Rectangle { readonly property int arm: Math.floor(index / P.HOME_LEN)
                readonly property var rc: P.homeCell(arm, index % P.HOME_LEN)
                x: rc[1] * pc.cs; y: rc[0] * pc.cs; width: pc.cs; height: pc.cs
                color: pc.seatOfArm(arm) < 0 ? "#f4f4f4" : pc.deep[arm]; border.width: 2; border.color: "black" } }
        Rectangle { x: 6 * pc.cs; y: 6 * pc.cs; width: 3 * pc.cs; height: width; color: "white"; border.width: 4; border.color: "black"
            Caps { anchors.centerIn: parent; text: root.t("HOME"); font.pixelSize: root.fs(22) } }

        Repeater { model: 4                                         // the yards: tokens waiting to come out, and a ✓ for each one home
            Rectangle { readonly property int arm: index
                readonly property int seat: pc.seatOfArm(arm)
                x: (arm === 0 || arm === 3 ? 0 : 9) * pc.cs; y: (arm === 0 || arm === 1 ? 9 : 0) * pc.cs; width: 6 * pc.cs; height: width
                visible: seat >= 0; color: pc.tints[arm]; border.width: pc.st.turn === seat && !pc.over ? 8 : 3; border.color: pc.st.turn === seat && !pc.over ? "black" : "#888"; radius: 16
                Caps { x: 12; y: 12; width: parent.width - 24; elide: Text.ElideRight; text: parent.seat < 0 ? "" : !pc.st.teams ? pc.seatName(parent.seat) : pc.vs === "two" ? root.t("%1 (TEAM %2)", pc.seatName(parent.seat), parent.seat % 2 + 1) : parent.seat === 2 ? root.t("%1 (YOUR PARTNER)", pc.seatName(parent.seat)) : pc.seatName(parent.seat); font.pixelSize: root.fs(21) }
                Repeater { model: 4
                    Item { readonly property int t: index
                        readonly property int p: parent.seat >= 0 ? pc.st.pos[parent.seat][t] : -1
                        x: 74 + (t % 2) * 104; y: 76 + Math.floor(t / 2) * 104; width: 90; height: 90
                        PachisiToken { anchors.centerIn: parent; d: 76; num: parent.t + 1; fill: pc.fills[arm]; ink: pc.inks[arm]
                            ghost: parent.p >= 0 && parent.p < P.DONE; done: parent.p === P.DONE
                            movable: pc.choosing && parent.p < 0 && pc.moveOf(P.mover(pc.st), parent.t) !== null && P.mover(pc.st) === seat
                            hinted: pc.hintMv !== null && pc.hintMv.o === seat && pc.hintMv.t === parent.t && parent.p < 0
                            onClicked: if (parent.p < 0) pc.tapToken(seat, parent.t) } } } } }

        Rectangle { visible: pc.lastMv !== null; x: pc.lastMv ? pc.lastMv.c * pc.cs : 0; y: pc.lastMv ? pc.lastMv.r * pc.cs : 0; width: pc.cs; height: pc.cs
                    color: "transparent"; border.width: 6; border.color: root.amber }
        Repeater { model: pc.toks                                   // tokens on the ring and in the middle columns
            PachisiToken { readonly property int cols: modelData.n <= 2 ? modelData.n : modelData.n <= 4 ? 2 : 3
                readonly property real step: modelData.n === 1 ? 0 : modelData.n <= 4 ? 28 : 19
                readonly property int seat: modelData.o
                d: modelData.n === 1 ? 46 : modelData.n <= 4 ? 27 : 18
                x: modelData.c * pc.cs + pc.cs / 2 - d / 2 + (modelData.i % cols - (cols - 1) / 2) * step
                y: modelData.r * pc.cs + pc.cs / 2 - d / 2 + (Math.floor(modelData.i / cols) - (Math.ceil(modelData.n / cols) - 1) / 2) * step
                tappable: false; num: modelData.t + 1; fill: pc.fills[pc.st.arms[seat]]; ink: pc.inks[pc.st.arms[seat]]
                movable: pc.choosing && pc.moveOf(seat, modelData.t) !== null
                hinted: pc.hintMv !== null && pc.hintMv.o === seat && pc.hintMv.t === modelData.t
                } }
        MouseArea { anchors.fill: parent                            // a tap on a ring square moves the mover's one movable token there
            onPressed: function (m) { var c = Math.floor(m.x / pc.cs), r = Math.floor(m.y / pc.cs); m.accepted = !((r < 6 || r > 8) && (c < 6 || c > 8)) }
            onClicked: function (m) { pc.tapSquare(Math.floor(m.y / pc.cs), Math.floor(m.x / pc.cs)) } }
        Repeater { model: pc.choosing && pc.showLand ? pc.moves : []   // where each movable token would land
            Rectangle { readonly property var rc: P.pathCell(pc.st.arms[modelData.o], modelData.to)
                readonly property bool hinted: pc.hintMv !== null && pc.hintMv.t === modelData.t
                width: 26; height: 26; radius: 5; color: "white"; border.width: 3; border.color: hinted ? root.accent : root.blue
                x: rc[1] * pc.cs + (modelData.t % 2) * 28 + 2; y: rc[0] * pc.cs + Math.floor(modelData.t / 2) * 28 + 2
                Text { anchors.centerIn: parent; text: modelData.t + 1; font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; color: parent.hinted ? root.accent : root.blue } } }
    }

    // the throw
    Item { id: throwBox; y: board.y + board.height + 16; width: 858; height: 112
        Row { visible: pc.thrown !== null && pc.thrown.up >= 0; anchors.verticalCenter: parent.verticalCenter; x: 20; spacing: 10     // six cowrie shells
            Repeater { model: 6
                Rectangle { readonly property bool mouthUp: pc.thrown !== null && index < pc.thrown.up
                    width: 50; height: 78; radius: 25; color: mouthUp ? "white" : "#999"; border.width: 4; border.color: "black"
                    Rectangle { visible: parent.mouthUp; anchors.centerIn: parent; width: 8; height: 40; radius: 4; color: "black" } } } }
        Die { visible: pc.thrown !== null && pc.thrown.up < 0; anchors.verticalCenter: parent.verticalCenter; x: 20; width: 104; height: 104; v: pc.thrown ? pc.thrown.roll : 1 }
        Serif { anchors.verticalCenter: parent.verticalCenter; x: 410; width: 140; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(84); font.weight: Font.DemiBold
                text: pc.thrown ? pc.thrown.roll : "–" }
        Column { anchors.verticalCenter: parent.verticalCenter; x: 560; width: 280; spacing: 4
            Caps { width: 280; elide: Text.ElideRight; font.pixelSize: root.fs(20); color: "#777"; text: pc.thrown ? pc.seatName(pc.thrown.who) : root.t("NO THROW YET") }
            Serif { width: 280; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
                    text: pc.thrown && P.entering(pc.st.rules, pc.thrown.roll) ? root.t("Brings a token out, and another throw.") : "" } } }

    // the tokens you can move
    Row { id: tokRow; y: throwBox.y + throwBox.height + 6; spacing: 12; x: 21
        Repeater { model: 4
            Btn { width: 195; size: 26; label: root.t("Token %1", index + 1)
                  readonly property bool can: pc.choosing && pc.moveOf(P.mover(pc.st), index) !== null
                  filled: can; dim: !can; onClicked: pc.tapToken(P.mover(pc.st), index) } } }
    Row { id: tools; y: tokRow.y + tokRow.height + 14; spacing: 12; x: 21
        Btn { width: 195; size: 26; filled: pc.humanTurn && (pc.st.phase === "throw" || pc.stuck); dim: !filled
              label: pc.stuck ? root.t("Pass") : root.t("Throw")
              onClicked: { if (pc.stuck) pc.doPass(); else if (pc.humanTurn && pc.st.phase === "throw") pc.doThrow() } }
        Btn { width: 195; size: 26; label: root.t("Hint"); visible: pc.hintOn; dim: !pc.choosing; onClicked: pc.showHint() }
        Btn { width: 195; size: 26; label: root.t("Options"); onClicked: pc.openOptions() }
        NewBtn { width: pc.hintOn ? 195 : 402; size: 26; caption: root.t("New game"); filledWhen: pc.over
                 busy: !pc.over && pc.st.pos.some(function (a) { return a.some(function (p) { return p >= 0 }) }); onConfirmed: pc.newGame() } }

    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: pc.schedule()
        SetChoice { label: root.t("RULES"); path: "games.pachisi.rules"; dflt: "classic"
                    options: [["classic", root.t("Classic")], ["simple", root.t("Simple")]]; note: root.t("From the next game.") }
        SetChoice { label: root.t("PLAYERS"); path: "games.pachisi.players"; dflt: 2
                    options: [[2, "2"], [3, "3"], [4, "4"]]; note: root.t("From the next game.") }
        SetToggle { label: root.t("TEAMS (4 PLAYERS, CLASSIC)"); path: "games.pachisi.teams"; dflt: false; note: root.t("From the next game.") }
        SetChoice { label: root.t("OPPONENTS"); path: "games.pachisi.opponent"; dflt: "computer"
                    options: [["computer", root.t("Computer")], ["two", root.t("Pass and play")]]; note: root.t("From the next game.") }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.pachisi.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.pachisi.speed"; dflt: 600
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]]; note: root.t("How long the game waits before each computer step and each automatic step.") }
        SetToggle { label: root.t("THROW FOR ME AT THE START OF MY TURN"); path: "games.pachisi.autoThrow"; dflt: true }
        SetToggle { label: root.t("MOVE FOR ME WHEN I HAVE ONLY ONE MOVE"); path: "games.pachisi.autoMove"; dflt: true }
        SetToggle { label: root.t("PASS FOR ME WHEN I HAVE NO MOVE"); path: "games.pachisi.autoPass"; dflt: true }
        SetToggle { label: root.t("SHOW WHERE EACH TOKEN LANDS"); path: "games.pachisi.showLand"; dflt: true }
    }
}
