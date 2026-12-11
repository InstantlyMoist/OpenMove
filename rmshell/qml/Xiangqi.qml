import QtQuick
import "Xiangqi.js" as X
// Xiangqi (Chinese chess). Pieces sit on the points of a 9 x 10 grid. You are Red (the bottom side, moving first)
// against the tablet, or two people share the board.
Item {
    id: xq
    readonly property real gap: 95
    readonly property real half: 47.5
    property var st: X.start()
    property var hist: [X.key(X.start())]     // keys of every position so far, for the repetition rule
    property var stack: []                    // earlier states, for Undo
    property var last: null                   // last move made, marked on the board
    property int sel: -1                      // selected point (actual index)
    property string outcome: ""               // "" while the game goes on, otherwise the result (English; shown through root.t)
    // t: "Draw by repetition"
    // t: "You win!"
    // t: "Stalemate: you lose"
    // t: "Tablet wins"
    // t: "Red wins"
    // t: "Black wins"
    property string winner: ""                // "r", "b" or "" (draw)
    property string mode: "tablet"            // "tablet" = you against the tablet, "two" = two players
    property int level: 1                     // 0 Easy, 1 Medium, 2 Hard
    property bool flipped: false              // true = the board is turned round (Black at the bottom)
    property bool hanzi: false                // traditional Chinese characters instead of letters (needs a CJK font)
    property bool thinking: false
    property var rec: [0, 0, 0]               // wins, losses and draws against the tablet

    readonly property var legal: outcome !== "" ? [] : X.legalMoves(st)
    readonly property bool myTurn: outcome === "" && !thinking && (mode === "two" || st.turn === "r")
    readonly property bool inCheckNow: outcome === "" && X.inCheck(st, st.turn)
    readonly property var targets: legal.filter(function (m) { return sel >= 0 && m.from === sel })

    function save() {
        sys.writeData("xiangqi", JSON.stringify({ st: st, hist: hist.slice(-400), last: last, mode: mode, level: level,
                                                   flipped: flipped, hanzi: hanzi, rec: rec }))
    }
    function endCheck(count) {
        var r = X.status(st, hist)
        if (!r.over) { outcome = ""; winner = ""; return }
        winner = r.draw ? "" : r.winner
        if (r.draw) outcome = "Draw by repetition"
        else if (mode === "tablet") outcome = winner === "r" ? "You win!" : (r.text === "Stalemate" ? "Stalemate: you lose" : "Tablet wins")
        else outcome = winner === "r" ? "Red wins" : "Black wins"
        if (count && mode === "tablet") {
            var q = rec.slice()
            q[r.draw ? 2 : (winner === "r" ? 0 : 1)]++
            rec = q
        }
    }
    function play(m) {
        stack = stack.concat([{ st: st, hist: hist, last: last, rec: rec }])
        st = X.apply(st, m)
        last = m; sel = -1
        hist = hist.concat([X.key(st)])
        endCheck(true)
        if (outcome === "" && mode === "tablet" && st.turn === "b") { thinking = true; think.start() }
        save()
    }
    function tabletMove() {
        var m = X.choose(st, level, { ms: 1200 })
        thinking = false
        if (!m) { endCheck(true); save(); return }
        play(m)
    }
    function tap(i) {
        if (!myTurn) return
        var hits = targets.filter(function (m) { return m.to === i })
        if (hits.length) { play(hits[0]); return }
        var p = st.b[i]
        if (p && p.s === st.turn) sel = sel === i ? -1 : i
        else sel = -1
    }
    function undo() {
        if (!stack.length || thinking) return
        var s = stack.slice(), e = s.pop()
        stack = s
        restore(e)
        // Against the tablet, step back past the tablet's move too, so it is your turn again.
        if (mode === "tablet" && st.turn !== "r" && stack.length) {
            var s2 = stack.slice(), e2 = s2.pop()
            stack = s2
            restore(e2)
        }
        save()
    }
    function restore(e) {
        st = e.st; hist = e.hist; last = e.last; sel = -1
        if (e.rec) rec = e.rec
        endCheck(false)
    }
    function reset() {
        think.stop()
        st = X.start(); hist = [X.key(st)]; stack = []; last = null
        sel = -1; thinking = false
        endCheck(false)
        save()
    }
    function setMode(m) {
        think.stop(); thinking = false
        mode = m; sel = -1
        if (outcome === "" && mode === "tablet" && st.turn === "b") { thinking = true; think.start() }
        save()
    }
    Timer { id: think; interval: 400; onTriggered: xq.tabletMove() }
    Component.onCompleted: {
        try {
            var o = JSON.parse(sys.readData("xiangqi") || "null")
            if (o && o.st && o.st.b && o.st.b.length === 90) {
                st = o.st; hist = o.hist && o.hist.length ? o.hist : [X.key(st)]; last = o.last
                mode = o.mode || "tablet"; level = o.level || 0; flipped = !!o.flipped; hanzi = !!o.hanzi
                rec = o.rec || [0, 0, 0]
            }
        } catch (e) {}
        endCheck(false)
        if (outcome === "" && mode === "tablet" && st.turn === "b") { thinking = true; think.start() }
    }
    Component.onDestruction: think.stop()

    AppHeader {
        id: hd; title: root.t("Xiangqi")
        note: xq.mode === "two" ? root.t("2 PLAYERS") : root.t("W %1 · L %2", xq.rec[0], xq.rec[1])
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(28); color: "#777"
        text: root.t("Checkmate the enemy general in its palace")
    }

    // The board: lines and palaces are painted once; points are tap targets with pieces on top.
    Item {
        id: board
        x: 1; y: 200; width: 855; height: 950
        Canvas {
            id: lines
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = "#555"
                ctx.lineWidth = 2
                ctx.beginPath()
                for (var r = 0; r < 10; r++) {
                    ctx.moveTo(xq.half, xq.half + r * xq.gap); ctx.lineTo(xq.half + 8 * xq.gap, xq.half + r * xq.gap)
                }
                for (var c = 0; c < 9; c++) {
                    if (c === 0 || c === 8) {
                        ctx.moveTo(xq.half + c * xq.gap, xq.half); ctx.lineTo(xq.half + c * xq.gap, xq.half + 9 * xq.gap)
                    } else {
                        ctx.moveTo(xq.half + c * xq.gap, xq.half); ctx.lineTo(xq.half + c * xq.gap, xq.half + 4 * xq.gap)
                        ctx.moveTo(xq.half + c * xq.gap, xq.half + 5 * xq.gap); ctx.lineTo(xq.half + c * xq.gap, xq.half + 9 * xq.gap)
                    }
                }
                // Palace diagonals: top (rows 0-2) and bottom (rows 7-9), columns 3-5.
                ctx.moveTo(xq.half + 3 * xq.gap, xq.half); ctx.lineTo(xq.half + 5 * xq.gap, xq.half + 2 * xq.gap)
                ctx.moveTo(xq.half + 5 * xq.gap, xq.half); ctx.lineTo(xq.half + 3 * xq.gap, xq.half + 2 * xq.gap)
                ctx.moveTo(xq.half + 3 * xq.gap, xq.half + 7 * xq.gap); ctx.lineTo(xq.half + 5 * xq.gap, xq.half + 9 * xq.gap)
                ctx.moveTo(xq.half + 5 * xq.gap, xq.half + 7 * xq.gap); ctx.lineTo(xq.half + 3 * xq.gap, xq.half + 9 * xq.gap)
                ctx.stroke()
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: xq.half + 4 * xq.gap + 30
            text: root.t("RIVER"); font.family: root.sans; font.pixelSize: root.fs(26); font.letterSpacing: 8; color: "#888"
        }
        Repeater {
            model: 90
            Item {
                id: pt
                readonly property int vr: Math.floor(index / 9)
                readonly property int vc: index % 9
                readonly property int bi: xq.flipped ? 89 - index : index
                readonly property var pc: xq.st.b[bi]
                readonly property bool isLast: xq.last !== null && (xq.last.from === bi || xq.last.to === bi)
                readonly property bool isSel: xq.sel === bi
                readonly property bool isTarget: xq.targets.some(function (m) { return m.to === bi })
                readonly property color ink: pc && pc.s === "r" ? root.accent : "black"
                x: vc * xq.gap; y: vr * xq.gap; width: xq.gap; height: xq.gap

                Rectangle { visible: pt.isLast; anchors.centerIn: parent; width: 84; height: 84; color: "#dcdcdc" }
                Rectangle {
                    visible: !!pt.pc
                    anchors.centerIn: parent; width: 80; height: 80; radius: 40
                    color: pt.isSel ? "#dcdcdc" : "white"
                    border.width: pt.isSel ? 6 : 4; border.color: pt.ink
                    Text {
                        anchors.centerIn: parent
                        text: pt.pc ? (xq.hanzi ? X.hanzi(pt.pc) : X.label(pt.pc)) : ""
                        font.family: root.sans; font.pixelSize: root.fs(xq.hanzi ? 46 : 42); font.weight: Font.Bold
                        color: pt.ink
                    }
                }
                Rectangle { visible: pt.isTarget && !pt.pc; anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: root.green }
                Rectangle { visible: pt.isTarget && !!pt.pc; anchors.centerIn: parent; width: 84; height: 84; radius: 42
                            color: "transparent"; border.width: 6; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: xq.tap(pt.bi) }
            }
        }
    }

    Serif {
        id: stl; anchors.top: board.bottom; anchors.topMargin: 8; width: 858; horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap; font.pixelSize: root.fs(38); font.weight: Font.DemiBold
        color: xq.outcome === "You win!" ? root.green : xq.outcome !== "" ? root.accent : "black"
        text: xq.outcome !== "" ? root.t(xq.outcome)
              : xq.thinking ? root.t("Tablet is thinking…")
              : (xq.inCheckNow ? root.t("Check!") + " " : "")
                + (xq.mode === "tablet" ? (xq.st.turn === "r" ? root.t("Your move") : root.t("Tablet's move"))
                                        : (xq.st.turn === "r" ? root.t("Red to move") : root.t("Black to move")))
    }
    Serif {
        anchors.top: stl.bottom; anchors.topMargin: 4; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(26); color: "#777"
        text: xq.sel >= 0 ? root.t("Tap a green dot to move there, or a red ring to capture")
              : xq.myTurn ? root.t("Tap one of your pieces to see where it can go")
              : root.t("The tablet is playing its move")
    }

    Row {
        anchors.bottom: row2.top; anchors.bottomMargin: 20; width: 858; spacing: 9
        Btn { width: 280; label: root.t("‹ Undo"); dim: xq.stack.length === 0 || xq.thinking; onClicked: xq.undo() }
        Btn { width: 280; label: root.t("Flip board"); onClicked: { xq.flipped = !xq.flipped; xq.save() } }
        Btn { width: 280; size: 28; label: xq.hanzi ? root.t("Letters") : root.t("Characters"); onClicked: { xq.hanzi = !xq.hanzi; xq.save() } }
    }
    Row {
        id: row2
        anchors.bottom: parent.bottom; anchors.bottomMargin: 40; width: 858; spacing: 9
        Btn { width: 280; label: root.t("New game"); filled: xq.outcome !== ""; onClicked: xq.reset() }
        Btn { width: 280; size: 28; label: xq.mode === "two" ? root.t("2 players") : root.t("vs Tablet")
              onClicked: xq.setMode(xq.mode === "two" ? "tablet" : "two") }
        Btn { width: 280; size: 28; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][xq.level]); dim: xq.mode === "two"
              onClicked: { if (xq.mode === "tablet") { xq.level = (xq.level + 1) % 3; xq.save() } } }
    }
}
