import QtQuick
import "GoNine.js" as G
Item {
    id: go
    readonly property real pitch: 858 / 9
    property var b: G.newBoard()
    property int turn: 1
    property int ko: -1
    property int passes: 0
    property var caps: [0, 0]          // stones captured by black, by white
    property int me: 1
    property int last: -1
    property bool over: false
    property bool resigned: false
    property var dead: []
    property var est: null              // territory estimate while playing
    property var hist: []
    property int moveNo: 0
    property string msg: ""
    property var rec: ({ w: 0, l: 0 })
    property string counted: ""       // result recorded for the finished game
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintPt: -1
    property string hintText: ""
    function clearHint() { hintPt = -1; hintText = ""; hintT.stop(); hintGo.stop() }
    function showHint() {
        if (over || turn !== me) return
        if (hintText !== "") { hintT.restart(); return }
        hints++; hintText = root.t("Hint: thinking…"); hintGo.start()
    }
    Timer { id: hintGo; interval: 60; onTriggered: {
        if (go.over || go.turn !== go.me) { go.clearHint(); return }
        var r = G.hint(go.b, go.me, go.ko, go.moveNo)
        // t: "Pass: nothing worth playing is left"
        // t: "Captures 1 stone"
        // t: "Captures %1 stones"
        // t: "A good point on the board"
        go.hintPt = r.mv; go.hintText = r.mv >= 0 ? root.t("Hint: play on the ringed point. %1", root.t(r.why)) : root.t("Hint: %1", root.t(r.why)); hintT.restart() } }
    Timer { id: hintT; interval: 8000; onTriggered: go.clearHint() }
    onBChanged: clearHint()
    onTurnChanged: clearHint()
    readonly property var sc: over ? G.scoreWithDead(b, dead) : null
    readonly property string who: me === 1 ? root.t("Black") : root.t("White")

    function save() {
        sys.writeData("gonine", JSON.stringify({ b: b, turn: turn, ko: ko, passes: passes, caps: caps, me: me, last: last, over: over, resigned: resigned,
                                                 dead: dead, moveNo: moveNo, rec: rec, counted: counted }))
    }
    function snap() { var h = hist.slice(); h.push({ b: b, turn: turn, ko: ko, passes: passes, caps: caps, last: last, moveNo: moveNo }); if (h.length > 40) h.shift(); hist = h }
    function reset(side) {
        me = side; b = G.newBoard(); turn = 1; ko = -1; passes = 0; caps = [0, 0]; last = -1; over = false; resigned = false; dead = []; est = null; counted = ""
        hist = []; moveNo = 0; msg = ""; hints = 0; clearHint(); save()
        if (turn !== me) ai.start()
    }
    function play(i) {
        var t = b.slice(), c = G.place(t, i, turn, ko)
        if (c < 0) { msg = i === ko ? root.t("Illegal: ko. Play elsewhere first.") : root.t("Illegal: no liberties (suicide)."); return false }
        snap()
        var k = G.lastKo(), cp = caps.slice(); cp[turn - 1] += c
        b = t; ko = k; caps = cp; last = i; passes = 0; est = null; moveNo++
        turn = 3 - turn; msg = ""; save()
        return true
    }
    function doPass() {
        snap(); passes++; ko = -1; last = -1; est = null; moveNo++
        var who = turn
        turn = 3 - turn
        msg = who === me ? root.t("You passed.") : root.t("Tablet passed.")
        if (passes >= 2) finish(); else save()
        if (!over && turn !== me) ai.start()
    }
    function finish() {
        var own = G.ownership(b, turn, ko, 80, Math.random)
        dead = G.deadStones(b, own); over = true; est = null
        var s = G.scoreWithDead(b, dead), iWin = me === 1 ? s.margin > 0 : s.margin < 0
        if (counted) return
        counted = iWin ? "w" : "l"
        var r = { w: rec.w + (iWin ? 1 : 0), l: rec.l + (iWin ? 0 : 1) }; rec = r
        save()
    }
    function tap(i) {
        if (over) {
            if (b[i] === 0) return
            var g = G.group(b, i).s, d = dead.slice(), on = d.indexOf(i) >= 0
            if (on) d = d.filter(function (x) { return g.indexOf(x) < 0 }); else d = d.concat(g)
            dead = d
            if (counted && !resigned) {
                var s2 = G.scoreWithDead(b, dead), w2 = me === 1 ? s2.margin > 0 : s2.margin < 0
                if ((counted === "w") !== w2) {
                    rec = { w: rec.w + (w2 ? 1 : -1), l: rec.l + (w2 ? -1 : 1) }
                    counted = w2 ? "w" : "l"
                }
            }
            save(); return
        }
        if (turn !== me) return
        if (b[i] !== 0) return
        if (play(i)) ai.start()
    }
    function resign() {
        if (over) return
        over = true; resigned = true; dead = []; est = null
        if (counted === "w") rec = { w: rec.w - 1, l: rec.l }
        else if (counted === "l") rec = { w: rec.w, l: rec.l - 1 }
        counted = "l"
        rec = { w: rec.w, l: rec.l + 1 }; save()
    }
    function undo() {
        if (!hist.length) return
        var h = hist.slice(), s
        while (h.length) { s = h.pop(); if (s.turn === me) break }
        b = s.b; turn = s.turn; ko = s.ko; passes = s.passes; caps = s.caps; last = s.last; moveNo = s.moveNo
        if (over && counted) rec = { w: rec.w - (counted === "w" ? 1 : 0), l: rec.l - (counted === "l" ? 1 : 0) }
        counted = ""
        hist = h; over = false; resigned = false; dead = []; est = null; msg = ""; save()
        if (turn !== me) ai.start()
    }
    function estimate() {
        if (over) return
        msg = ""; est = G.ownership(b, turn, ko, 60, Math.random)
    }
    function aiTurn() {
        if (over || turn === me) return
        var r = G.genMove(b, turn, ko, 600, passes === 1, moveNo, Math.random)
        if (r.mv < 0) { doPass(); return }
        if (!play(r.mv)) doPass()
    }
    Timer { id: ai; interval: 450; onTriggered: go.aiTurn() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("gonine") || "null")
            if (o && o.b && o.b.length === 81) {
                b = o.b; turn = o.turn; ko = o.ko; passes = o.passes; caps = o.caps; me = o.me; last = o.last; over = o.over; resigned = !!o.resigned
                dead = o.dead || []; moveNo = o.moveNo || 0; rec = o.rec || rec; counted = o.counted || ""
                if (!over && turn !== me) ai.start()
            }
        } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Go 9×9"); note: root.t("WON %1 · LOST %2", go.rec.w, go.rec.l) + (go.hints > 0 && go.over && !go.resigned && go.sc && (go.me === 1 ? go.sc.margin > 0 : go.sc.margin < 0) ? " · " + (go.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", go.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(30); color: "#777"
            text: go.me === 1 ? root.t("You are Black · area scoring · komi 6.5") : root.t("You are White · area scoring · komi 6.5") }
    Rectangle {
        id: board; anchors.top: sub.bottom; anchors.topMargin: 14; width: 858; height: 858; color: "#e8c98f"; radius: 8
        Repeater { model: 9; Rectangle { x: go.pitch / 2 + index * go.pitch - 1; y: go.pitch / 2; width: 2; height: 858 - go.pitch; color: "#6b4f2a" } }
        Repeater { model: 9; Rectangle { y: go.pitch / 2 + index * go.pitch - 1; x: go.pitch / 2; height: 2; width: 858 - go.pitch; color: "#6b4f2a" } }
        Repeater { model: [20, 24, 56, 60, 40]
            Rectangle { visible: go.b[modelData] === 0; x: (modelData % 9 + 0.5) * go.pitch - 6; y: (Math.floor(modelData / 9) + 0.5) * go.pitch - 6; width: 12; height: 12; radius: 6; color: "#6b4f2a" } }
        Repeater { model: 81
            Item {
                id: cell
                x: (index % 9) * go.pitch; y: Math.floor(index / 9) * go.pitch; width: go.pitch; height: go.pitch
                readonly property int v: go.b[index] || 0
                readonly property bool isDead: go.over && go.dead.indexOf(index) >= 0
                readonly property real ownV: go.over ? (go.sc ? (go.sc.own[index] === 1 ? 1 : go.sc.own[index] === 2 ? -1 : 0) : 0) : (go.est ? go.est[index] : 0)
                Rectangle { visible: cell.v > 0; anchors.centerIn: parent; width: 86; height: 86; radius: 43
                            color: cell.v === 1 ? "#111" : "white"; border.width: 2; border.color: "black"; opacity: cell.isDead ? 0.4 : 1 }
                Text { visible: cell.isDead; anchors.centerIn: parent; text: "×"; font.family: root.sans; font.pixelSize: root.fs(60); font.weight: Font.Bold; color: root.accent }
                Rectangle { visible: (cell.v === 0 || cell.isDead) && cell.ownV !== 0 && (go.over || Math.abs(cell.ownV) > 0.5)
                            anchors.centerIn: parent; width: 28; height: 28
                            color: cell.ownV > 0 ? "#111" : "white"; border.width: 3; border.color: "#111"; opacity: go.over ? 1 : 0.7 }
                Rectangle { visible: cell.v === 0 && go.ko === index && !go.over; anchors.centerIn: parent; width: 36; height: 36; color: "transparent"; border.width: 4; border.color: root.accent }
                Rectangle { visible: go.hintPt === index; anchors.centerIn: parent; width: 78; height: 78; radius: 39; color: "transparent"; border.width: 8; border.color: root.accent }
                Rectangle { visible: go.last === index && !cell.isDead; anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: go.tap(index) }
            } }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(46); font.weight: Font.DemiBold
            color: go.over ? ((go.resigned || !go.sc || (go.me === 1 ? go.sc.margin < 0 : go.sc.margin > 0)) ? root.accent : root.green) : "black"
            text: go.over ? (go.resigned ? root.t("You resigned") : !go.sc ? root.t("Game over") : go.sc.margin > 0 ? root.t("Black wins by %1", Math.abs(go.sc.margin)) : root.t("White wins by %1", Math.abs(go.sc.margin)))
                          : go.turn === go.me ? root.t("Your move") : root.t("Tablet is thinking…") }
    Serif { id: st2; anchors.top: st.bottom; anchors.topMargin: 2; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: go.msg ? root.accent : "#555"
            text: go.msg ? go.msg : go.hintText ? go.hintText : go.over && go.sc ? root.t("Black %1  ·  White %2 + 6.5  ·  tap a group to mark dead/alive", go.sc.b, go.sc.w)
                          : root.t("Captured: by Black %1 · by White %2", go.caps[0], go.caps[1]) + (go.est ? "   · " + root.t("faint squares = estimate") : "") }
    Column {
        anchors.bottom: parent.bottom; spacing: 14
        Row { spacing: go.hintOn ? 12 : 18
            Btn { width: go.hintOn ? 205 : 274; label: root.t("Pass"); dim: go.over || go.turn !== go.me; onClicked: if (!go.over && go.turn === go.me) go.doPass() }
            Btn { width: 205; visible: go.hintOn; label: root.t("Hint"); dim: go.over || go.turn !== go.me; onClicked: go.showHint() }
            Btn { width: go.hintOn ? 205 : 274; label: root.t("Territory"); size: go.hintOn ? 28 : 32; dim: go.over; onClicked: go.estimate() }
            Btn { width: go.hintOn ? 205 : 274; label: root.t("Undo"); dim: go.hist.length === 0; onClicked: go.undo() } }
        Row { spacing: 18
            Btn { width: 274; label: root.t("Resign"); dim: go.over; onClicked: go.resign() }
            Btn { width: 274; label: root.t("New: Black"); onClicked: go.reset(1) }
            Btn { width: 274; label: root.t("New: White"); filled: go.over; onClicked: go.reset(2) } }
    }
}
