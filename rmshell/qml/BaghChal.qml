import QtQuick
import "BaghChal.js" as B
import "BaghSearch.js" as S
import "GameSave.js" as GS
Item {
    id: bc
    readonly property real mg: 75                     // space around the outer points
    readonly property real pitch: (858 - 2 * mg) / 4
    property string kind: "baghchal"                  // the game being played: "baghchal" (Tigers & Goats) or "alquerque"
    readonly property var game: kind === "alquerque" ? B.ALQ : B.BAGH
    property var st: B.newBagh(5)
    property var last: null                           // the last move { f, t }
    property int you: 1                               // the side you play (1 or 2), 0 = two players on this tablet
    property int sel: -1
    property var tapped: []                           // Alquerque: the landing points tapped so far on the way to a capture
    property int result: 0                            // 0 playing, 1 or 2 that side won, 3 draw
    property bool thinking: false
    property var srch: null                           // the search being thought out in slices (see S.newSearch)
    property string job: ""                           // what it is for: "ai" or "hint"
    property var rec: ({ baghchal: [0, 0, 0], alquerque: [0, 0, 0] })      // wins, losses, draws against the tablet
    readonly property int pause: { var v = Number(root.setting("games.baghchal.speed", 600)); return v >= 0 && v <= 5000 ? v : 600 }
    readonly property string level: S.levelOf(root.setting("games.baghchal.level", "normal"))
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool dotsOn: root.setting("games.baghchal.dots", true) !== false
    readonly property bool dangerOn: root.setting("games.baghchal.danger", true) !== false
    readonly property bool autoOn: root.setting("games.baghchal.auto", false) === true
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    readonly property bool humanTurn: result === 0 && !thinking && (you === 0 || st.side === you)
    readonly property var legal: result === 0 ? game.moves(st) : []
    readonly property bool placing: kind === "baghchal" && st.side === 1 && st.hand > 0
    readonly property var cands: kind === "alquerque" && humanTurn && sel >= 0 ? B.alqCands(legal, sel, tapped) : []
    readonly property var targets: !humanTurn ? [] : placing ? legal : sel < 0 ? [] : kind === "alquerque" ? B.alqTargets(cands, tapped) : legal.filter(function (m) { return m.f === sel })
    readonly property var danger: dangerOn && humanTurn ? (kind === "baghchal" ? game.threatened(st) : game.threatened(st, st.side)) : []
    readonly property bool mustCapture: kind === "alquerque" && st.comp && legal.length > 0 && legal[0].c.length > 0

    function px(i) { return mg + (i % 5) * pitch }
    function py(i) { return mg + Math.floor(i / 5) * pitch }
    function targetAt(i) { for (var k = 0; k < targets.length; k++) if (targets[k].t === i) return targets[k]; return null }
    function isCapture(m) { return kind === "baghchal" ? m.c >= 0 : m.c.length > 0 }
    function sideName(s) { return kind === "baghchal" ? (s === 1 ? root.t("Goats") : root.t("Tigers")) : (s === 1 ? root.t("Dark") : root.t("Light")) }

    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: bc.clearHint() }
    function showHint() { if (humanTurn) startThink("hint") }
    // thinking is done in small slices, one per tick of the timer, so the screen stays alive; Options and a new game cancel it
    function startThink(what) {
        srch = S.newSearch(game, st, what === "hint" ? S.HINT : S.LEVELS[level])
        job = what; thinking = true; think.restart()
    }
    function stopThink() { think.stop(); ai.stop(); autoT.stop(); srch = null; job = ""; thinking = false }
    function thought() {
        var what = job, m = S.searchMove(srch)
        think.stop(); srch = null; job = ""; thinking = false
        if (!m) return
        if (what === "hint") {
            var why = root.t(game.why(st, m))
            if (!hintMv) hints++
            hintMv = m
            hintText = m.f < 0 ? root.t("Hint: place a goat on the blue-ringed point. %1", why) : root.t("Hint: move the amber-ringed piece to the blue-ringed point. %1", why)
            hintT.restart()
        } else play(m)
    }
    Timer { id: think; interval: 10; repeat: true; onTriggered: if (bc.srch && S.stepSearch(bc.srch, 30)) bc.thought() }
    Timer { id: ai; interval: bc.pause; onTriggered: bc.startThink("ai") }
    Timer { id: autoT; interval: 500; onTriggered: if (bc.autoOn && bc.humanTurn && !opts.shown && bc.legal.length === 1) bc.play(bc.legal[0]) }
    // what happens next when nothing is going on: the tablet moves, or the only move is played for you
    function resume() {
        if (result !== 0 || opts.shown || thinking) return
        if (you > 0 && st.side !== you) { thinking = true; ai.restart() }
        else if (autoOn && legal.length === 1) autoT.restart()
    }
    onStChanged: clearHint()
    onSelChanged: { clearHint(); tapped = [] }

    function save() {
        sys.writeData("baghchal_game", JSON.stringify({ rec: rec, game: result === 0 ? { kind: kind, st: st, you: you, last: last, hints: hints } : null }))
    }
    function endText() {
        if (result === 3) return root.t("Draw: no capture in %1 moves", B.DRAWQ)
        if (kind === "baghchal") return result === 1 ? root.t("Goats win: every tiger is trapped")
            : st.cap >= st.need ? root.t("Tigers win: %1 goats captured", st.need) : root.t("Tigers win: the goats cannot move")
        var none = st.b.indexOf(3 - result) < 0
        return result === 1 ? (none ? root.t("Dark wins: Light has no pieces left") : root.t("Dark wins: Light cannot move"))
            : none ? root.t("Light wins: Dark has no pieces left") : root.t("Light wins: Dark cannot move")
    }
    function iWon() { return you > 0 && result === you }
    function finish(r) {
        result = r; sel = -1; stopThink()
        if (you > 0) { var x = { baghchal: rec.baghchal.slice(), alquerque: rec.alquerque.slice() }; x[kind][r === 3 ? 2 : iWon() ? 0 : 1]++; rec = x }
        save()
    }
    function play(m) {
        st = game.play(st, m); last = { f: m.f, t: m.t }; sel = -1; tapped = []
        var r = game.status(st)
        if (r) return finish(r)
        save(); resume()
    }
    function tap(i) {
        if (!humanTurn) return
        var m = null, k
        if (kind === "alquerque" && sel >= 0) {
            var pk = B.alqPick(cands, tapped, i)
            if (pk && pk.play) { play(pk.play); return }
            if (pk) { tapped = pk.path; return }
        } else if (placing || sel >= 0) for (k = 0; k < targets.length; k++) if (targets[k].t === i && (!m || isCapture(targets[k]) && targets[k].c.length > m.c.length)) m = targets[k]
        if (m) { play(m); return }
        var own = false
        for (k = 0; k < legal.length; k++) if (legal[k].f === i) own = true
        tapped = []
        sel = own ? i : -1
    }
    function reset() {
        stopThink(); clearHint()
        kind = root.setting("games.baghchal.game", "baghchal") === "alquerque" ? "alquerque" : "baghchal"
        var second = root.setting("games.baghchal.side", "first") === "second"
        you = root.setting("games.baghchal.opponent", "tablet") === "two" ? 0 : second ? 2 : 1
        var need = Number(root.setting("games.baghchal.need", 5))
        st = kind === "baghchal" ? B.newBagh([4, 5, 6].indexOf(need) < 0 ? 5 : need) : B.newAlq(root.setting("games.baghchal.compulsory", true) !== false)
        last = null; sel = -1; result = 0; hints = 0
        save(); resume()
    }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        if (startPage.indexOf("#options") >= 0) Qt.callLater(function () { opts.show() })
        var o = GS.parse(sys.readData("baghchal_game"), function (d) { return GS.isArr(d.rec.baghchal, 3) && GS.isArr(d.rec.alquerque, 3) })
        if (o) rec = o.rec
        var g = o ? o.game : null
        var gm = g && g.kind === "alquerque" ? B.ALQ : g && g.kind === "baghchal" ? B.BAGH : null
        if (gm && gm.valid(g.st) && GS.isInt(g.you, 0, 2) && (g.last === null || g.last && GS.isInt(g.last.f, -1, 24) && GS.isInt(g.last.t, 0, 24))) {
            kind = g.kind; st = g.st; you = g.you; last = g.last; hints = GS.isInt(g.hints, 0, 9999) ? g.hints : 0
            resume()
        } else reset()
    }
    Component.onDestruction: stopThink()

    AppHeader { id: hd; title: bc.kind === "baghchal" ? root.t("Tigers & Goats") : root.t("Alquerque")
                note: root.t("W %1 · L %2 · D %3", bc.rec[bc.kind][0], bc.rec[bc.kind][1], bc.rec[bc.kind][2]) + (bc.hints > 0 && bc.iWon() ? " · " + (bc.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", bc.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(28); color: "#777"
            text: bc.kind === "baghchal"
                  ? (bc.you === 1 ? root.t("You are the goats: trap all four tigers")
                     : bc.you === 2 ? root.t("You are the tigers: capture %1 goats", bc.st.need) : root.t("Goats trap the tigers, tigers capture %1 goats", bc.st.need))
                  : (bc.you === 1 ? root.t("You play dark, at the bottom, and move first")
                     : bc.you === 2 ? root.t("You play light, at the top") : root.t("Dark (bottom) moves first, light (top) second")) }
    Item {
        id: board
        y: hd.y + hd.height + 70; width: 858; height: 858
        Rectangle { anchors.fill: parent; color: "#f6f1e4" }
        Repeater {
            model: B.EDGES
            Rectangle {
                readonly property real x1: bc.px(modelData[0]); readonly property real y1: bc.py(modelData[0])
                readonly property real dx: bc.px(modelData[1]) - x1; readonly property real dy: bc.py(modelData[1]) - y1
                readonly property real len: Math.sqrt(dx * dx + dy * dy)
                x: x1 + dx / 2 - len / 2; y: y1 + dy / 2 - 1.5; width: len; height: 3; color: "#777"
                rotation: Math.atan2(dy, dx) * 180 / Math.PI
            }
        }
        Repeater {
            model: 25
            Item {
                id: pt
                readonly property int p: bc.st.b[index]
                readonly property var tg: bc.targetAt(index)
                readonly property bool onLast: bc.last !== null && (bc.last.f === index || bc.last.t === index)
                x: bc.px(index) - width / 2; y: bc.py(index) - height / 2; width: 130; height: 130
                Rectangle { visible: pt.p === 0; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "white"; border.width: 3; border.color: "#777" }
                Rectangle { visible: pt.onLast; anchors.centerIn: parent; width: 122; height: 122; radius: 61; color: "transparent"; border.width: 4; border.color: root.amber }
                Rectangle {
                    visible: pt.p !== 0; anchors.centerIn: parent; width: 98; height: 98; radius: 49
                    color: bc.kind === "baghchal" ? (pt.p === 2 ? root.accent : "white") : (pt.p === 1 ? "#1c1c1c" : "white")
                    border.width: bc.sel === index ? 8 : 4; border.color: bc.sel === index ? root.amber : "black"
                    Text { visible: bc.kind === "baghchal"; anchors.centerIn: parent; text: pt.p === 2 ? "T" : "G"; color: pt.p === 2 ? "white" : "black"
                           font.family: root.sans; font.pixelSize: root.fs(42); font.weight: Font.Bold }
                }
                Rectangle { visible: bc.dotsOn && !bc.placing && pt.tg !== null && !bc.isCapture(pt.tg); anchors.centerIn: parent; width: 44; height: 44; radius: 22; color: root.green }
                Rectangle { visible: bc.dotsOn && pt.tg !== null && bc.isCapture(pt.tg); anchors.centerIn: parent; width: 60; height: 60; radius: 30; color: "#f7d0d2"; border.width: 5; border.color: root.accent }
                Rectangle { visible: bc.danger.indexOf(index) >= 0; anchors.centerIn: parent; width: 118; height: 118; radius: 59; color: "transparent"; border.width: 5; border.color: root.accent }
                Rectangle { visible: bc.hintMv !== null && (bc.hintMv.f === index || bc.hintMv.t === index); anchors.centerIn: parent; width: 112; height: 112; radius: 56; color: "transparent"; border.width: 10
                            border.color: bc.hintMv !== null && bc.hintMv.f === index ? root.amber : root.blue }
                Rectangle { visible: bc.tapped.indexOf(index) >= 0; anchors.centerIn: parent; width: 34; height: 34; radius: 17; color: root.amber; border.width: 4; border.color: "black" }
                MouseArea { anchors.fill: parent; onClicked: bc.tap(index) }
            }
        }
    }
    Serif { id: msg; anchors.top: board.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(40); font.weight: Font.DemiBold
            color: bc.result === 0 ? "black" : bc.iWon() ? root.green : bc.result === 3 || bc.you === 0 ? "black" : root.accent
            text: bc.result !== 0 ? bc.endText()
                : bc.thinking && bc.job === "hint" ? root.t("Thinking…")
                : bc.thinking ? root.t("Tablet is thinking…")
                : bc.you === 0 && bc.sel < 0 && !bc.placing ? root.t("%1 to move", bc.sideName(bc.st.side))
                : bc.placing ? root.t("Tap an empty point to place a goat")
                : bc.sel >= 0 ? root.t("Tap a point to move there")
                : bc.mustCapture ? root.t("You must capture: tap a piece that can") : root.t("Your move: tap a piece") }
    Serif { anchors.top: msg.bottom; anchors.topMargin: 4; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(bc.hintText ? 32 : 28); color: bc.hintText ? "black" : "#777"
            text: bc.hintText ? bc.hintText
                : bc.kind === "baghchal" ? root.t("Goats in hand %1 · captured %2 of %3", bc.st.hand, bc.st.cap, bc.st.need)
                : root.t("Dark %1 · Light %2", bc.st.b.filter(function (x) { return x === 1 }).length, bc.st.b.filter(function (x) { return x === 2 }).length) }
    Row {
        id: btns
        anchors.bottom: parent.bottom; width: 858; spacing: bc.hintOn ? 9 : 12
        Btn { width: 280; visible: bc.hintOn; label: root.t("Hint"); dim: !bc.humanTurn; onClicked: bc.showHint() }
        Btn { width: bc.hintOn ? 280 : 423; label: root.t("Options"); onClicked: { bc.stopThink(); bc.clearHint(); opts.show() } }
        NewBtn { width: bc.hintOn ? 280 : 423; busy: bc.result === 0 && bc.last !== null; filledWhen: bc.result !== 0; onConfirmed: bc.reset() }
    }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: bc.resume()
        SetChoice { label: root.t("GAME"); path: "games.baghchal.game"; dflt: "baghchal"; note: root.t("From the next game.")
                    options: [["baghchal", root.t("Tigers & Goats")], ["alquerque", root.t("Alquerque")]] }
        SetChoice { label: root.t("PLAY AS"); path: "games.baghchal.side"; dflt: "first"
                    note: root.t("First: the goats, or dark at the bottom. Second: the tigers, or light at the top. From the next game.")
                    options: [["first", root.t("First player")], ["second", root.t("Second player")]] }
        SetChoice { label: root.t("OPPONENT"); path: "games.baghchal.opponent"; dflt: "tablet"; note: root.t("From the next game.")
                    options: [["tablet", root.t("Tablet")], ["two", root.t("2 players")]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.baghchal.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.baghchal.speed"; dflt: 600; note: root.t("The pause before the tablet starts thinking.")
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetChoice { label: root.t("TIGERS NEED THIS MANY CAPTURES"); path: "games.baghchal.need"; dflt: 5; note: root.t("Tigers & Goats only. From the next game.")
                    options: [[4, "4"], [5, "5"], [6, "6"]] }
        SetToggle { label: root.t("CAPTURING IS COMPULSORY"); path: "games.baghchal.compulsory"; dflt: true; note: root.t("Alquerque only. From the next game.") }
        SetToggle { label: root.t("SHOW LEGAL MOVES"); path: "games.baghchal.dots"; dflt: true }
        SetToggle { label: root.t("RING PIECES THAT CAN BE CAPTURED"); path: "games.baghchal.danger"; dflt: true; note: root.t("The goats in Tigers & Goats, your pieces in Alquerque.") }
        SetToggle { label: root.t("PLAY THE ONLY LEGAL MOVE FOR ME"); path: "games.baghchal.auto"; dflt: false }
    }
}
