import QtQuick
import "RoyalUr.js" as R
import "GameSave.js" as GS
Item {
    id: ur
    readonly property real cell: 104
    // board squares: outer rows (0 = opponent, 2 = you) have the two gaps at columns 4 and 5
    readonly property var squares: {
        var a = []
        for (var pos = 1; pos <= 14; pos++) {
            if (R.shared(pos)) a.push({ pos: pos, col: pos - 5, row: 1, owner: -1 })
            else for (var p = 0; p < 2; p++) a.push({ pos: pos, col: pos <= 4 ? 4 - pos : 20 - pos, row: p === 0 ? 2 : 0, owner: p })
        }
        return a
    }
    property var s: R.newState(R.options("finkel", true, true))
    property bool vs: true                  // against the tablet (you are player 0)
    property var faces: [false, false, false, false]
    property int last: -1                   // square of the last move
    property int lastBy: -1
    property string ev: ""                  // what just happened
    property int winnerP: -1
    property var rec: [0, 0]
    property var hintMv: null
    property string hintText: ""
    property int hints: 0
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property int level: { var i = ["easy", "normal", "hard"].indexOf(root.setting("games.royalur.level", "normal")); return i >= 0 ? i : 1 }
    readonly property bool autoRoll: root.setting("games.royalur.autoRoll", true) !== false
    readonly property bool autoMove: root.setting("games.royalur.autoMove", true) !== false
    readonly property bool autoPass: root.setting("games.royalur.autoPass", true) !== false
    readonly property bool showLanding: root.setting("games.royalur.landing", true) !== false
    readonly property int pause: { var v = Number(root.setting("games.royalur.speed", 600)); return v >= 0 && v <= 5000 ? v : 600 }
    readonly property var legal: R.moves(s)
    readonly property bool cpuTurn: vs && s.t === 1
    readonly property bool myTurn: winnerP < 0 && !cpuTurn
    function nm(p) { return vs ? (p === 0 ? root.t("You") : root.t("Tablet")) : root.t("Player %1", p + 1) }
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    onSChanged: clearHint()
    function showHint() {
        if (!myTurn || !legal.length) return
        var h = R.hint(s, Math.random); if (!h) return
        if (!hintMv) hints++
        hintMv = h.m; hintText = root.t("Hint: %1", root.t(h.why)); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: ur.clearHint() }
    function save() {
        sys.writeData("royalur", JSON.stringify(rec))
        sys.writeData("royalur_game", winnerP < 0 ? JSON.stringify({ s: s, vs: vs, last: last, lastBy: lastBy, hints: hints }) : "")
    }
    function reset() {
        step.stop()
        var o = R.options(root.setting("games.royalur.variant", "finkel"), root.setting("games.royalur.safe", true) !== false, root.setting("games.royalur.extra", true) !== false)
        vs = root.setting("games.royalur.opponent", "cpu") !== "two"
        s = R.newState(o); faces = [false, false, false, false]; last = -1; lastBy = -1; ev = ""; winnerP = -1; hints = 0
        save(); schedule()
    }
    function finish(w) {
        winnerP = w
        if (vs) { var z = rec.slice(); z[w === 0 ? 0 : 1]++; rec = z }
        ev = root.t("%1 won with %2 pieces borne off", nm(w), s.o.goal)
    }
    function doRoll() {
        faces = R.rollFaces(Math.random)
        var n = R.count(faces)
        s = R.roll(s, n)
        ev = root.t("%1 rolled %2", nm(s.t), n)
        save(); schedule()
    }
    function doPass() { ev = root.t("%1 could not move", nm(s.t)); s = R.pass(s); save(); schedule() }
    function commit(m) {
        var who = s.t
        s = R.apply(s, m); last = m.to === R.OFF ? -1 : m.to; lastBy = who
        var again = s.t === who
        ev = m.to === R.OFF ? root.t("%1 bore a piece off", nm(who))
           : m.cap ? root.t("%1 sent a piece back to the start", nm(who))
           : again ? root.t("%1 landed on a rosette: another roll", nm(who)) : root.t("%1 moved a piece", nm(who))
        if (R.winner(s) >= 0) finish(R.winner(s))
        save(); schedule()
    }
    // what happens next without a tap: "roll", "pass", "ai" (computer moves), "auto" (the only move) or ""
    function plan() {
        if (winnerP >= 0 || opts.shown) return ""
        if (s.r < 0) return cpuTurn || autoRoll ? "roll" : ""
        if (!legal.length) return cpuTurn || autoPass ? "pass" : ""
        if (cpuTurn) return "ai"
        return legal.length === 1 && autoMove ? "auto" : ""
    }
    function schedule() { if (plan() !== "") step.restart(); else step.stop() }
    Timer { id: step; onTriggered: {
        var a = ur.plan()
        if (a === "roll") ur.doRoll()
        else if (a === "pass") ur.doPass()
        else if (a === "ai") ur.commit(R.aiMove(ur.s, ur.level, Math.random))
        else if (a === "auto") ur.commit(ur.legal[0]) } }
    onPauseChanged: step.interval = pause
    function tapPos(pos, owner) {            // a board square (owner -1 shared) or 0 for the start pool
        if (!myTurn || s.r <= 0 || (owner >= 0 && owner !== s.t)) return
        var to = -1
        for (var i = 0; i < legal.length; i++) {
            if (legal[i].f === pos) { commit(legal[i]); return }
            if (legal[i].to === pos) to = i
        }
        if (to >= 0) commit(legal[to])
    }
    function tapOff() { if (!myTurn) return; for (var i = 0; i < legal.length; i++) if (legal[i].to === R.OFF) { commit(legal[i]); return } }
    function canMoveFrom(p, pos) { return myTurn && p === s.t && legal.some(function (m) { return m.f === pos }) }
    function landsOn(pos) { return showLanding && myTurn && legal.some(function (m) { return m.to === pos }) }
    readonly property string prompt: winnerP >= 0 ? "" : cpuTurn ? root.t("Tablet is thinking…")
        : s.r < 0 ? root.t("Roll the dice") : !legal.length ? (s.r === 0 ? root.t("Nothing rolled: pass") : root.t("No legal move: pass")) : root.t("Tap a piece to move it")
    Component.onCompleted: {
        try { var a = JSON.parse(sys.readData("royalur") || "null"); if (GS.isArr(a, 2) && GS.isInt(a[0], 0, 99999) && GS.isInt(a[1], 0, 99999)) rec = a } catch (e) {}
        var g = GS.parse(sys.readData("royalur_game"), function (o) { return R.valid(o.s) && typeof o.vs === "boolean" })
        if (g) { s = g.s; vs = g.vs; last = GS.isInt(g.last, -1, 14) ? g.last : -1; lastBy = GS.isInt(g.lastBy, -1, 1) ? g.lastBy : -1
                 hints = GS.isInt(g.hints, 0, 999) ? g.hints : 0; faces = R.facesFor(Math.max(0, s.r)) }
        else reset()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(function () { ur.doRoll(); ur.showHint() })       // screenshot hook
        step.interval = pause; schedule()
    }

    AppHeader { id: hd; title: root.t("Royal Ur"); note: !ur.vs ? root.t("2 PLAYERS") : ur.hints > 0 && ur.winnerP === 0 ? root.t("W %1 · L %2 · %3 HINTS", ur.rec[0], ur.rec[1], ur.hints) : root.t("W %1 · L %2", ur.rec[0], ur.rec[1]) }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; height: 100; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(34); font.weight: Font.DemiBold; color: ur.winnerP >= 0 ? (ur.vs && ur.winnerP === 1 ? root.accent : root.green) : "black"
            text: ur.hintText && ur.winnerP < 0 ? ur.hintText : ur.ev && ur.prompt ? ur.ev + " · " + ur.prompt : ur.ev || ur.prompt }

    // start pool and borne-off count of one player
    component Strip: Item {
        property int who: 0
        readonly property int pool: ur.s.c[who][0]
        readonly property bool poolMove: ur.canMoveFrom(who, 0)
        width: 832; height: 120
        Caps { x: 4; y: 0; font.pixelSize: root.fs(20); text: ur.nm(who) + (ur.winnerP < 0 && ur.s.t === who ? "  ◀" : "") }
        Rectangle { x: 0; y: 34; width: 4 * ur.cell - 8; height: 82; radius: 10; color: "white"
            border.width: ur.hintMv && ur.hintMv.f === 0 && ur.s.t === who ? 8 : poolMove ? 5 : 2
            border.color: ur.hintMv && ur.hintMv.f === 0 && ur.s.t === who ? root.accent : poolMove ? root.blue : "#999"
            Row { anchors.centerIn: parent; spacing: 6
                Repeater { model: ur.s.o.pieces
                    Rectangle { width: 48; height: 48; radius: 24; color: index < pool ? (who === 0 ? "black" : "white") : "transparent"
                                border.width: index < pool ? 3 : 1; border.color: index < pool ? "black" : "#bbb" } } }
            MouseArea { anchors.fill: parent; onClicked: ur.tapPos(0, who) } }
        Rectangle { x: 6 * ur.cell; y: 34; width: 2 * ur.cell - 8; height: 82; radius: 10; color: "white"
            readonly property bool dest: ur.landsOn(R.OFF) && ur.s.t === who
            border.width: dest ? 6 : 2; border.color: dest ? root.blue : "#999"
            Serif { anchors.centerIn: parent; font.pixelSize: root.fs(30); text: root.t("Off %1 / %2", ur.s.c[who][R.OFF], ur.s.o.goal) }
            MouseArea { anchors.fill: parent; onClicked: if (ur.s.t === who) ur.tapOff() } }
    }
    Strip { id: topStrip; who: 1; anchors.top: st.bottom; anchors.topMargin: 60; anchors.horizontalCenter: parent.horizontalCenter }
    Item {
        id: board; anchors.top: topStrip.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; width: 832; height: 3 * ur.cell
        Repeater { model: ur.squares
            Item { x: modelData.col * ur.cell; y: modelData.row * ur.cell; width: ur.cell - 8; height: ur.cell - 8
                readonly property int pos: modelData.pos
                readonly property int owner: modelData.owner
                readonly property int who: owner >= 0 ? (ur.s.c[owner][pos] ? owner : -1) : ur.s.c[0][pos] ? 0 : ur.s.c[1][pos] ? 1 : -1
                readonly property int mover: owner >= 0 ? owner : who          // whose piece could move from here
                readonly property bool dest: ur.landsOn(pos) && (owner < 0 || owner === ur.s.t)
                Rectangle { anchors.fill: parent; radius: 8; color: R.isRosette(pos) ? "#fbe8bf" : (owner < 0 ? "#efe6d2" : "white"); border.width: 2; border.color: "#555" }
                Text { visible: R.isRosette(pos); anchors.centerIn: parent; text: "✿"; font.family: "DejaVu Sans"; font.pixelSize: 62; color: who >= 0 ? "#d6b878" : "#c99a2e" }
                Rectangle { visible: dest; anchors.fill: parent; anchors.margins: 4; radius: 6; color: "transparent"; border.width: 6; border.color: root.blue }
                Rectangle { visible: ur.hintMv !== null && ur.s.t === (owner >= 0 ? owner : ur.s.t) && (ur.hintMv.f === pos || ur.hintMv.to === pos)
                            anchors.fill: parent; anchors.margins: -3; radius: 10; color: "transparent"; border.width: 7; border.color: root.accent }
                Rectangle { visible: who >= 0; anchors.centerIn: parent; width: 64; height: 64; radius: 32; color: who === 0 ? "black" : "white"
                    border.width: who >= 0 && ur.canMoveFrom(who, pos) ? 7 : 3; border.color: who >= 0 && ur.canMoveFrom(who, pos) ? root.blue : "black"
                    Rectangle { visible: ur.last === pos && ur.lastBy === 1 && ur.vs && who === 1; anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: root.amber } }
                MouseArea { anchors.fill: parent; onClicked: ur.tapPos(pos, owner) } } }
    }
    Strip { id: botStrip; who: 0; anchors.top: board.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter }

    // the four tetrahedral dice: a dot on the tip means that die counts
    Row { id: dice; anchors.top: botStrip.bottom; anchors.topMargin: 110; x: 13; spacing: 12
        Repeater { model: 4
            Canvas { width: 130; height: 118
                readonly property bool up: ur.faces[index]
                readonly property bool rolled: ur.s.r >= 0
                onUpChanged: requestPaint(); onRolledChanged: requestPaint()
                onPaint: { var c = getContext("2d"); c.reset()
                    c.beginPath(); c.moveTo(65, 6); c.lineTo(124, 112); c.lineTo(6, 112); c.closePath()
                    c.fillStyle = rolled ? "white" : "#eee"; c.fill(); c.lineWidth = 5; c.strokeStyle = rolled ? "black" : "#aaa"; c.stroke()
                    if (rolled && up) { c.beginPath(); c.arc(65, 44, 15, 0, 2 * Math.PI); c.fillStyle = "black"; c.fill() } } } } }
    Serif { anchors.left: dice.right; anchors.leftMargin: 20; anchors.verticalCenter: dice.verticalCenter; font.pixelSize: root.fs(84); font.weight: Font.DemiBold
            text: ur.s.r >= 0 ? ur.s.r : "" }
    Btn { anchors.right: parent.right; anchors.rightMargin: 13; anchors.verticalCenter: dice.verticalCenter; width: 200
          visible: ur.myTurn && (ur.s.r < 0 || !ur.legal.length)
          label: ur.s.r < 0 ? root.t("Roll") : root.t("Pass"); filled: true
          onClicked: { if (ur.s.r < 0) ur.doRoll(); else ur.doPass() } }

    Row { anchors.bottom: parent.bottom; spacing: 24; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: ur.hintOn ? 270 : 417; label: root.t("Options"); onClicked: { step.stop(); opts.show() } }
        Btn { width: 270; visible: ur.hintOn; label: root.t("Hint"); dim: !ur.myTurn || !ur.legal.length; onClicked: ur.showHint() }
        NewBtn { width: ur.hintOn ? 270 : 417; busy: ur.winnerP < 0 && (ur.s.c[0][R.OFF] + ur.s.c[1][R.OFF] > 0 || ur.last >= 0); filledWhen: ur.winnerP >= 0; onConfirmed: ur.reset() } }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: ur.schedule()
        SetChoice { label: root.t("VARIANT"); path: "games.royalur.variant"; dflt: "finkel"; note: root.t("From the next game.")
            options: [["finkel", root.t("Finkel: 7 off")], ["blitz", root.t("Blitz: 5 off")]] }
        SetChoice { label: root.t("OPPONENT"); path: "games.royalur.opponent"; dflt: "cpu"; note: root.t("From the next game.")
            options: [["cpu", root.t("Tablet")], ["two", root.t("2 players")]] }
        SetChoice { label: root.t("TABLET'S LEVEL"); path: "games.royalur.level"; dflt: "normal"
            options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetToggle { label: root.t("CENTRE ROSETTE IS SAFE"); path: "games.royalur.safe"; dflt: true; note: root.t("From the next game.") }
        SetToggle { label: root.t("ROSETTES GIVE ANOTHER ROLL"); path: "games.royalur.extra"; dflt: true; note: root.t("From the next game.") }
        SetToggle { label: root.t("AUTO-ROLL AT THE START OF YOUR TURN"); path: "games.royalur.autoRoll"; dflt: true }
        SetToggle { label: root.t("AUTO-MOVE WHEN ONLY ONE MOVE"); path: "games.royalur.autoMove"; dflt: true }
        SetToggle { label: root.t("AUTO-PASS ON 0 OR NO MOVE"); path: "games.royalur.autoPass"; dflt: true }
        SetToggle { label: root.t("SHOW WHERE A PIECE WILL LAND"); path: "games.royalur.landing"; dflt: true }
        SetChoice { label: root.t("TABLET'S SPEED"); path: "games.royalur.speed"; dflt: 600; note: root.t("The pause before the tablet and the automatic steps act.")
            options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
    }
}
