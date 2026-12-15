import QtQuick
import "Dominoes.js" as D
import "GameSave.js" as GS
Item {
    id: dm
    readonly property real boardH: board.height
    property var s: null               // the game (see Dominoes.js)
    property var rec: [0, 0]           // games won, lost
    property var evs: []               // the latest events, newest last
    property int sel: -1               // selected tile in your hand
    property var hintMv: null
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    function opt(k, d) { return root.setting("games.dominoes." + k, d) }
    readonly property bool myTurn: s !== null && !s.over && s.turn === 0
    readonly property var mine: s ? D.legal(s, 0) : []
    readonly property bool passNow: myTurn && D.mustPass(s, 0)
    readonly property bool drawNow: myTurn && D.canDraw(s, 0)
    readonly property var lay: s ? D.layout(s.line, 858, boardH - 40) : { items: [], h: 0, s: 60 }
    readonly property var rows: handRows()
    readonly property int handW: Math.floor((858 - 6 * (rowLen() - 1)) / rowLen())

    // tiles per hand row: 8 are 102 px wide; a bigger hand (drawing) takes two or three rows before the tiles go below 80 px
    function rowLen() { var n = s ? s.hands[0].length : 0; return n > 16 ? Math.max(8, Math.ceil(n / 3)) : 8 }
    function handRows() {
        var h = s ? s.hands[0] : [], per = rowLen(), r = []
        for (var i = 0; i < h.length; i += per) { var row = []; for (var k = i; k < Math.min(h.length, i + per); k++) row.push(k); r.push(row) }
        return r }
    function name(p) { return p === 0 ? root.t("You") : s.cfg.n === 2 ? root.t("Tablet") : [root.t("Ada"), root.t("Bram"), root.t("Cees")][p - 1] }
    function lvl() { var i = ["easy", "normal", "hard"].indexOf(opt("level", "normal")); return i < 0 ? 1 : i }
    function spd() { var v = opt("speed", 600); return typeof v === "number" && v >= 0 ? Math.max(20, v) : 600 }
    function tiles(n) { return n === 1 ? root.t("1 tile") : root.t("%1 tiles", n) }
    function note(t) { var e = evs.slice(-1); e.push(t); evs = e }
    function save() { sys.writeData("dominoes_game", JSON.stringify({ rec: rec, g: s && s.champion < 0 ? s : null })) }
    function playMsg(g) {
        var l = g.last
        return l.pts > 0 ? root.t("%1 played %2-%3 and scored %4", name(l.p), l.t[0], l.t[1], l.pts) : root.t("%1 played %2-%3", name(l.p), l.t[0], l.t[1]) }
    function newGame() {
        tick.stop(); evs = []
        s = D.newGame({ variant: opt("variant", "block"), n: opt("players", 2), set: opt("set", 6), target: opt("target", 100) }, Math.random)
        note(playMsg(s))
        settle()
    }
    function nextRound() {
        var g = D.clone(s); D.nextRound(g, Math.random); s = g; evs = []; settle() }
    function settle() {
        sel = -1; hintMv = null
        if (s.champion >= 0) { var r = rec.slice(); r[s.champion === 0 ? 0 : 1]++; rec = r }
        save(); step()
    }
    function overText() {
        var o = s.over
        return o.winner < 0 ? root.t("Round blocked, a tie: nobody scores")
              : o.kind === "out" ? root.t("%1 went out and scored %2", name(o.winner), o.pts)
              : root.t("Round blocked: %1 has the fewest pips and scores %2", name(o.winner), o.pts)
    }
    function champText() {
        return s && s.over && s.champion >= 0 ? (s.champion === 0 ? root.t("You win the game!") : root.t("%1 wins the game", name(s.champion))) : "" }
    function prompt() {
        if (!s) return ""
        if (s.over) return overText()
        if (!myTurn) return root.t("%1 is thinking…", name(s.turn))
        if (passNow) return root.t("No tile fits: pass")
        if (drawNow) return root.t("No tile fits: draw from the boneyard")
        return sel >= 0 ? root.t("Tap the end to play on") : root.t("Your turn: tap a tile")
    }
    // Starts the timer when the next step is the computer's, or one of yours that is automatic.
    function step() {
        if (s.over || opts.shown) return
        if (s.turn !== 0) { tick.restart(); return }
        if (D.mustPass(s, 0)) { if (opt("autoPass", true)) tick.restart(); return }
        if (D.canDraw(s, 0)) { if (opt("autoDraw", true)) tick.restart(); return }
        if (opt("autoOne", true) && mine.length === 1) tick.restart()
    }
    function act() {
        if (s.over || opts.shown) return
        var g = D.clone(s), p = g.turn
        if (D.mustPass(g, p)) { D.pass(g, p); note(root.t("%1 passed", name(p))) }
        else if (D.canDraw(g, p)) {
            var k = 0
            while (D.canDraw(g, p)) { D.drawTile(g, p); k++ }
            note(k === 1 ? root.t("%1 drew a tile", name(p)) : root.t("%1 drew %2 tiles", name(p), k))
            s = g; save(); step(); return
        } else {
            var m = p === 0 ? D.legal(g, 0)[0] : D.aiMove(g, p, lvl(), Math.random)
            D.play(g, p, m.i, m.side); note(playMsg(g))
        }
        s = g; settle()
    }
    function drawOne() {
        tick.stop()
        var g = D.clone(s); D.drawTile(g, 0); note(root.t("%1 drew a tile", name(0)))
        s = g; save(); step()
    }
    function sidesOf(i) { var r = []; for (var k = 0; k < mine.length; k++) if (mine[k].i === i) r.push(mine[k].side); return r }
    function playAt(i, side) {
        tick.stop()
        var g = D.clone(s); D.play(g, 0, i, side); note(playMsg(g)); s = g; settle() }
    function pick(i) {
        if (!myTurn) return
        var sd = sidesOf(i)
        if (!sd.length) return
        if (sd.length === 1) { playAt(i, sd[0]); return }
        sel = sel === i ? -1 : i
    }
    function showHint() {
        if (!myTurn || passNow || drawNow) return
        hintMv = D.aiMove(s, 0, 2, Math.random)
        sel = hintMv.i
    }
    function hintText() {
        var pts = D.preview(s, 0, hintMv.i, hintMv.side)
        return pts > 0 ? root.t("Hint: play the ringed tile on the ringed end. It scores %1.", pts) : root.t("Hint: play the ringed tile on the ringed end.") }
    Timer { id: tick; interval: dm.spd(); onTriggered: dm.act() }
    Component.onCompleted: {
        var d = GS.parse(sys.readData("dominoes_game"), function (o) { return GS.isArr(o.rec, 2) && GS.isInt(o.rec[0], 0, 1e6) && GS.isInt(o.rec[1], 0, 1e6) && (o.g === null || D.valid(o.g)) })
        if (d) { rec = d.rec; s = d.g }
        if (s) step(); else newGame()
    }

    AppHeader { id: hd; title: root.t("Dominoes"); note: root.t("W %1 · L %2", dm.rec[0], dm.rec[1]) }
    Item {
        id: status; anchors.top: hd.bottom; anchors.topMargin: 4; width: 858; height: 124
        Serif { id: log; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#555"; font.pixelSize: root.fs(28)
                text: dm.evs.join("\n") }
        Column {
            anchors.bottom: parent.bottom; width: 858
            Serif { width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignBottom
                    font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                    color: dm.s && dm.s.over ? (dm.s.champion === 0 ? root.green : dm.s.champion > 0 ? root.accent : "black") : "black"
                    text: dm.hintMv && dm.myTurn ? dm.hintText() : dm.prompt() }
            Serif { visible: text !== ""; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                    color: dm.s && dm.s.champion === 0 ? root.green : root.accent; text: dm.champText() }
        }
    }
    Row {
        id: players; anchors.top: status.bottom; spacing: 8
        readonly property int cnt: dm.s ? dm.s.cfg.n + (dm.s.cfg.variant !== "block" ? 1 : 0) : 1
        Repeater {
            model: players.cnt
            Rectangle {
                readonly property bool yard: dm.s && index === dm.s.cfg.n
                width: (858 - 8 * (players.cnt - 1)) / players.cnt; height: 104; radius: 10; color: "white"
                border.width: dm.s && !dm.s.over && !yard && dm.s.turn === index ? 7 : 3; border.color: "black"
                Column { anchors.centerIn: parent
                    Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
                            text: yard ? root.t("Boneyard") : dm.s ? dm.name(index) : "" }
                    Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(24)
                            text: !dm.s ? "" : yard ? dm.tiles(dm.s.yard.length) : dm.s.over ? dm.s.over.left[index] === 1 ? root.t("1 pip") : root.t("%1 pips", dm.s.over.left[index]) : dm.tiles(dm.s.hands[index].length) }
                    Serif { visible: !yard; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(24); color: "#555"
                            text: dm.s && !yard ? root.t("Score %1", dm.s.scores[index]) : "" }
                }
            }
        }
    }
    Item {
        id: board; anchors.top: players.bottom; anchors.topMargin: 8; anchors.bottom: acts.top; width: 858
        Item {
            y: (dm.boardH - 40 - dm.lay.h) / 2; width: 858; height: dm.lay.h
            Repeater {
                model: dm.lay.items
                Item {
                    id: cell
                    readonly property var it: modelData
                    x: it.x; y: it.y; width: it.w; height: it.h
                    readonly property bool slotOn: it.k === "s" && dm.myTurn && dm.sel >= 0 && dm.sidesOf(dm.sel).indexOf(it.side) >= 0
                    readonly property int slotV: it.k === "s" ? D.ends(dm.s.line).filter(function (e) { return e.side === it.side })[0].v : 0
                    readonly property int slotPts: slotOn && dm.hintOn && root.setting("games.dominoes.hints5", true) ? D.preview(dm.s, 0, dm.sel, it.side) : 0
                    readonly property bool hinted: dm.hintMv !== null && dm.hintMv.side === it.side
                    DominoTile { visible: it.k === "t"; a: it.k === "t" ? it.a : 0; b: it.k === "t" ? it.b : 0; sq: dm.lay.s; vertical: it.vert }
                    // an open end: grey while idle, blue when the selected tile fits, red for the hint
                    Rectangle {
                        visible: it.k === "s"; anchors.fill: parent; anchors.margins: 3; radius: 10
                        color: cell.slotOn ? "#e6eefb" : "white"
                        border.width: cell.slotOn && cell.hinted ? 7 : cell.slotOn ? 4 : 3
                        border.color: cell.slotOn ? (cell.hinted ? root.accent : root.blue) : "#999"
                        Column { anchors.centerIn: parent
                            Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
                                    color: cell.slotOn ? "black" : "#999"; text: cell.slotV }
                            Serif { visible: cell.slotPts > 0; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(24); color: root.green; font.weight: Font.DemiBold
                                    text: "+" + cell.slotPts }
                        }
                    }
                    MouseArea { enabled: cell.slotOn; anchors.fill: parent; anchors.margins: -Math.max(0, (80 - Math.min(it.w, it.h)) / 2); onClicked: dm.playAt(dm.sel, it.side) }
                }
            }
        }
        Serif { visible: dm.s && dm.s.cfg.variant === "fives" && dm.hintOn && dm.opt("hints5", true) && dm.s.line.main.length > 0
                anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(26); color: "#555"
                text: dm.s && dm.s.line.main.length ? root.t("Open ends add up to %1", D.endsSum(dm.s.line)) : "" }
    }
    Row {
        id: acts; anchors.bottom: handCol.top; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; spacing: 20; height: 84
        Btn { visible: dm.drawNow; width: 360; height: 80; label: root.t("Draw from the boneyard"); filled: true; onClicked: dm.drawOne() }
        Btn { visible: dm.passNow; width: 240; height: 80; label: root.t("Pass"); filled: true; onClicked: { tick.stop(); dm.act() } }
        Btn { visible: dm.s !== null && dm.s.over !== null && dm.s.champion < 0; width: 300; height: 80; label: root.t("Next round"); filled: true; onClicked: dm.nextRound() }
    }
    Column {
        id: handCol; anchors.bottom: bottomRow.top; anchors.bottomMargin: 12; width: 858; spacing: 8
        Repeater {
            model: dm.rows
            Row {
                id: hrow
                readonly property var idx: modelData
                x: (858 - width) / 2; spacing: 6
                Repeater {
                    model: hrow.idx
                    DominoTile {
                        readonly property var t: dm.s.hands[0][modelData]
                        a: t[0]; b: t[1]; sq: dm.handW; vertical: true
                        dim: dm.myTurn && dm.sidesOf(modelData).length === 0
                        mark: dm.hintMv && dm.hintMv.i === modelData ? "hint" : dm.sel === modelData ? "sel" : ""
                        MouseArea { anchors.fill: parent; onClicked: dm.pick(modelData) }
                    }
                }
            }
        }
    }
    Row {
        id: bottomRow; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 24
        Btn { width: 270; visible: dm.hintOn; label: root.t("Hint"); dim: !dm.myTurn || dm.passNow || dm.drawNow; onClicked: dm.showHint() }
        Btn { width: dm.hintOn ? 270 : 417; label: root.t("Options"); onClicked: opts.show() }
        NewBtn { width: dm.hintOn ? 270 : 417; busy: dm.s !== null && !dm.s.over; filledWhen: dm.s !== null && dm.s.champion >= 0; onConfirmed: dm.newGame() }
    }
    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: dm.step()
        SetChoice { label: root.t("VARIANT"); path: "games.dominoes.variant"; dflt: "block"; note: root.t("From the next game.")
                    options: [["block", root.t("Block##dominoes")], ["draw", root.t("Draw##dominoes")], ["fives", root.t("All Fives")]] }
        SetChoice { label: root.t("PLAYERS"); path: "games.dominoes.players"; dflt: 2; note: root.t("From the next game."); options: [[2, "2"], [3, "3"], [4, "4"]] }
        SetChoice { label: root.t("TILE SET"); path: "games.dominoes.set"; dflt: 6; note: root.t("Double-nine is used with 3 or 4 players. From the next game.")
                    options: [[6, root.t("Double-six")], [9, root.t("Double-nine")]] }
        SetChoice { label: root.t("TARGET SCORE"); path: "games.dominoes.target"; dflt: 100; note: root.t("From the next game.")
                    options: [[50, "50"], [100, "100"], [150, "150"], [250, "250"]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.dominoes.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.dominoes.speed"; dflt: 600
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetToggle { label: root.t("PLAY THE ONLY TILE THAT FITS"); path: "games.dominoes.autoOne"; dflt: true }
        SetToggle { label: root.t("DRAW FROM THE BONEYARD AUTOMATICALLY"); path: "games.dominoes.autoDraw"; dflt: true }
        SetToggle { label: root.t("PASS AUTOMATICALLY WHEN BLOCKED"); path: "games.dominoes.autoPass"; dflt: true }
        SetToggle { label: root.t("ALL FIVES: SHOW WHICH ENDS SCORE"); path: "games.dominoes.hints5"; dflt: true }
    }
}
