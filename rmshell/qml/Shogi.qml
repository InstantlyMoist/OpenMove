import QtQuick
import "Shogi.js" as S
// Shogi on a 9x9 board. You are Sente (the bottom side, moving first) against the tablet, or two people share the board.
Item {
    id: sg
    readonly property real cell: 95
    property var st: S.start()
    property var hist: [S.key(S.start())]     // keys of every position so far, for the repetition rule
    property var stack: []                    // earlier states, for Undo
    property var last: null                   // last move made, marked on the board
    property int sel: -1                      // selected board point (actual index)
    property string dropSel: ""               // piece letter chosen from a hand, to drop
    property var promo: null                  // two moves to the same point: promote or not?
    property bool thinking: false
    property string outcome: ""               // "" while the game goes on, otherwise the result
    property string winner: ""                // "b", "w" or "" (draw)
    property string mode: "tablet"            // "tablet" = you against the tablet, "two" = two players
    property int level: 1                     // 0 Easy, 1 Medium, 2 Hard
    property bool flipped: false              // true = the board is turned round (Gote at the bottom)
    property bool kanji: false                // Japanese characters instead of Latin letters (needs a Japanese font)
    property var rec: [0, 0, 0]               // wins, losses and draws against the tablet

    readonly property var legal: outcome !== "" ? [] : S.legalMoves(st)
    readonly property bool myTurn: outcome === "" && !thinking && (mode === "two" || st.turn === "b")
    readonly property bool inCheckNow: outcome === "" && S.inCheck(st, st.turn)
    readonly property var targets: legal.filter(function (m) {
        return dropSel !== "" ? m.drop === dropSel : (sel >= 0 && !m.drop && m.from === sel)
    })
    readonly property string bottomSide: flipped ? "w" : "b"
    readonly property string topSide: flipped ? "b" : "w"

    function save() {
        sys.writeData("shogi", JSON.stringify({ st: st, hist: hist.slice(-400), last: last, mode: mode, level: level,
                                                 flipped: flipped, kanji: kanji, rec: rec }))
    }
    function endCheck(count) {
        var r = S.status(st, hist)
        if (!r.over) { outcome = ""; winner = ""; return }
        winner = r.draw ? "" : r.winner
        if (r.draw) outcome = "Draw by repetition"
        else if (mode === "tablet") outcome = winner === "b" ? "You win!" : "Tablet wins"
        else outcome = winner === "b" ? "Sente wins" : "Gote wins"
        if (count && mode === "tablet") {
            var q = rec.slice()
            q[r.draw ? 2 : (winner === "b" ? 0 : 1)]++
            rec = q
        }
    }
    function play(m) {
        stack = stack.concat([{ st: st, hist: hist, last: last }])
        st = S.apply(st, m)
        last = m; sel = -1; dropSel = ""; promo = null
        hist = hist.concat([S.key(st)])
        endCheck(true)
        if (outcome === "" && mode === "tablet" && st.turn === "w") { thinking = true; think.start() }
        save()
    }
    function tabletMove() {
        var m = S.choose(st, level, { ms: level === 2 ? 2000 : 800 })
        thinking = false
        if (!m) { endCheck(true); save(); return }
        play(m)
    }
    function tap(i) {
        if (!myTurn || promo !== null) return
        var hits = targets.filter(function (m) { return m.to === i })
        if (hits.length === 1) { play(hits[0]); return }
        if (hits.length > 1) { promo = hits; return }
        var p = st.b[i]
        if (p && p.s === st.turn) sel = sel === i ? -1 : i
        else sel = -1
        dropSel = ""
    }
    function tapHand(side, letter) {
        if (!myTurn || promo !== null || side !== st.turn || !st.h[side][letter]) return
        dropSel = dropSel === letter ? "" : letter
        sel = -1; promo = null
    }
    function choosePromo(p) {
        var m = promo.filter(function (x) { return x.promote === p })[0]
        if (m) play(m)
    }
    function undo() {
        if (!stack.length || thinking) return
        if (outcome !== "" && mode === "tablet") {      // take back the result already counted
            var uq = rec.slice()
            uq[outcome === "Draw by repetition" ? 2 : (winner === "b" ? 0 : 1)]--
            rec = uq
        }
        var s = stack.slice(), e = s.pop()
        stack = s
        restore(e)
        // Against the tablet, step back past the tablet's move too, so it is your turn again.
        if (mode === "tablet" && st.turn !== "b" && stack.length) {
            var s2 = stack.slice(), e2 = s2.pop()
            stack = s2
            restore(e2)
        }
        save()
    }
    function restore(e) {
        st = e.st; hist = e.hist; last = e.last
        sel = -1; dropSel = ""; promo = null
        endCheck(false)
    }
    function reset() {
        think.stop()
        st = S.start(); hist = [S.key(st)]; stack = []; last = null
        sel = -1; dropSel = ""; promo = null; thinking = false
        endCheck(false)
        save()
    }
    function setMode(m) {
        think.stop(); thinking = false
        mode = m; sel = -1; dropSel = ""; promo = null
        if (outcome === "" && mode === "tablet" && st.turn === "w") { thinking = true; think.start() }
        save()
    }
    // Draws one piece in a point (or hand) of size w x h. Pieces point at their owner's opponent.
    function paintPiece(ctx, w, h, p, look) {
        ctx.clearRect(0, 0, w, h)
        if (!p) return
        ctx.save()
        if (p.s === "w") { ctx.translate(w, h); ctx.rotate(Math.PI) }
        ctx.beginPath()
        ctx.moveTo(w * 0.5, h * 0.03)
        ctx.lineTo(w * 0.93, h * 0.28)
        ctx.lineTo(w * 0.82, h * 0.97)
        ctx.lineTo(w * 0.18, h * 0.97)
        ctx.lineTo(w * 0.07, h * 0.28)
        ctx.closePath()
        ctx.fillStyle = p.p ? "#f4dcd7" : "white"
        ctx.fill()
        ctx.lineWidth = 3
        ctx.strokeStyle = "black"
        ctx.stroke()
        ctx.fillStyle = p.p ? "" + root.accent : "black"
        var txt = look === "k" ? S.kanji(p) : S.label(p)
        var size = look === "k" ? (txt.length > 1 ? 0.27 : 0.4) : (txt.length > 2 ? 0.27 : 0.36)
        ctx.font = (look === "k" ? "" : "bold ") + Math.round(w * size) + "px sans-serif"
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        ctx.fillText(txt, w * 0.5, h * 0.6)
        ctx.restore()
    }

    Timer { id: think; interval: 400; onTriggered: sg.tabletMove() }
    Component.onCompleted: {
        try {
            var o = JSON.parse(sys.readData("shogi") || "null")
            if (o && o.st && o.st.b && o.st.b.length === 81) {
                st = o.st; hist = o.hist && o.hist.length ? o.hist : [S.key(st)]; last = o.last
                mode = o.mode || "tablet"; level = o.level || 0; flipped = !!o.flipped; kanji = !!o.kanji
                rec = o.rec || [0, 0, 0]
            }
        } catch (e) {}
        endCheck(false)
        if (outcome === "" && mode === "tablet" && st.turn === "w") { thinking = true; think.start() }
    }
    Component.onDestruction: think.stop()

    AppHeader {
        id: hd; title: root.t("Shogi")
        note: sg.mode === "two" ? root.t("2 PLAYERS") : root.t("W %1 · L %2", sg.rec[0], sg.rec[1])
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(28); color: "#777"
        text: root.t("Take the enemy king, or leave it with no move")
    }

    // Pieces the other side has taken (they can drop them back on the board).
    Row {
        id: topHand; x: 20; y: 190; spacing: 1
        Repeater {
            model: S.HAND_ORDER
            Item {
                readonly property string letter: modelData
                readonly property string side: sg.topSide
                readonly property int n: sg.st.h[side][letter] || 0
                width: 116; height: 84
                opacity: n > 0 ? 1 : 0.25
                Canvas {
                    anchors.fill: parent; anchors.margins: 6
                    property var piece: ({ t: parent.letter, s: parent.side, p: false })
                    property string look: sg.kanji ? "k" : "l"
                    onPieceChanged: requestPaint()
                    onLookChanged: requestPaint()
                    onPaint: sg.paintPiece(getContext("2d"), width, height, piece, look)
                }
                Text { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.rightMargin: 4
                       text: "×" + parent.n; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold }
                Rectangle { anchors.fill: parent; color: "transparent"; border.width: 5; border.color: root.accent
                            visible: sg.dropSel === parent.letter && parent.side === sg.st.turn }
                MouseArea { anchors.fill: parent; onClicked: sg.tapHand(parent.side, parent.letter) }
            }
        }
    }

    Item {
        id: board
        x: 1; y: 290; width: 855; height: 855
        Repeater {
            model: 81
            Rectangle {
                id: cellBox
                readonly property int vr: Math.floor(index / 9)
                readonly property int vc: index % 9
                readonly property int bi: sg.flipped ? 80 - index : index
                readonly property var pc: sg.st.b[bi]
                readonly property bool isLast: sg.last !== null && (sg.last.from === bi || sg.last.to === bi)
                readonly property bool isSel: sg.sel === bi
                readonly property bool isTarget: sg.targets.some(function (m) { return m.to === bi })
                x: vc * sg.cell; y: vr * sg.cell; width: sg.cell; height: sg.cell
                color: isLast ? "#dcdcdc" : "white"
                border.width: isSel ? 6 : 1
                border.color: isSel ? root.accent : "#777"
                Canvas {
                    id: cv
                    anchors.fill: parent; anchors.margins: 4
                    property var piece: cellBox.pc
                    property string look: sg.kanji ? "k" : "l"
                    onPieceChanged: requestPaint()
                    onLookChanged: requestPaint()
                    onPaint: sg.paintPiece(getContext("2d"), width, height, piece, look)
                }
                Rectangle { visible: cellBox.isTarget && !cellBox.pc; anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: root.green }
                Rectangle { visible: cellBox.isTarget && !!cellBox.pc; anchors.fill: parent; anchors.margins: 6
                            color: "transparent"; border.width: 5; border.color: root.accent; radius: 6 }
                MouseArea { anchors.fill: parent; onClicked: sg.tap(cellBox.bi) }
            }
        }
    }

    Item {
        id: bottomHand
        x: 20; y: 1160; width: 818; height: 84
        Row {
            spacing: 1
            Repeater {
                model: S.HAND_ORDER
                Item {
                    readonly property string letter: modelData
                    readonly property string side: sg.bottomSide
                    readonly property int n: sg.st.h[side][letter] || 0
                    width: 116; height: 84
                    opacity: n > 0 ? 1 : 0.25
                    Canvas {
                        anchors.fill: parent; anchors.margins: 6
                        property var piece: ({ t: parent.letter, s: parent.side, p: false })
                        property string look: sg.kanji ? "k" : "l"
                        onPieceChanged: requestPaint()
                        onLookChanged: requestPaint()
                        onPaint: sg.paintPiece(getContext("2d"), width, height, piece, look)
                    }
                    Text { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.rightMargin: 4
                           text: "×" + parent.n; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold }
                    Rectangle { anchors.fill: parent; color: "transparent"; border.width: 5; border.color: root.accent
                                visible: sg.dropSel === parent.letter && parent.side === sg.st.turn }
                    MouseArea { anchors.fill: parent; onClicked: sg.tapHand(parent.side, parent.letter) }
                }
            }
        }
    }

    Serif {
        id: stl; anchors.top: bottomHand.bottom; anchors.topMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap; font.pixelSize: root.fs(38); font.weight: Font.DemiBold
        color: sg.outcome === "You win!" ? root.green : sg.outcome !== "" ? root.accent : "black"
        // outcome stays English (it is compared and saved):
        // t: "Draw by repetition"
        // t: "You win!"
        // t: "Tablet wins"
        // t: "Sente wins"
        // t: "Gote wins"
        text: sg.outcome !== "" ? root.t(sg.outcome)
              : sg.thinking ? root.t("Tablet is thinking…")
              : (sg.inCheckNow ? root.t("Check!") + " " : "")
                + (sg.mode === "tablet" ? (sg.st.turn === "b" ? root.t("Your move") : root.t("Tablet's move"))
                                        : (sg.st.turn === "b" ? root.t("Sente to move") : root.t("Gote to move")))
    }
    Serif {
        anchors.top: stl.bottom; anchors.topMargin: 4; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(26); color: "#777"
        text: sg.promo ? root.t("Promote this piece to the promoted side?")
              : sg.dropSel !== "" ? root.t("Tap an empty point to drop it")
              : sg.sel >= 0 ? root.t("Tap a green dot to move there, or a red ring to capture")
              : sg.myTurn ? root.t("Tap one of your pieces, or a piece in your hand")
              : root.t("The tablet is playing its move")
    }

    // Buttons. The promotion choice replaces the first row while it is open.
    Row {
        anchors.bottom: row2.top; anchors.bottomMargin: 20; width: 858; spacing: 9
        visible: sg.promo === null
        Btn { width: 280; label: root.t("‹ Undo"); dim: sg.stack.length === 0 || sg.thinking; onClicked: sg.undo() }
        Btn { width: 280; label: root.t("Flip board"); onClicked: { sg.flipped = !sg.flipped; sg.save() } }
        Btn { width: 280; size: 28; label: sg.kanji ? root.t("Letters") : root.t("Kanji"); onClicked: { sg.kanji = !sg.kanji; sg.save() } }
    }
    Row {
        anchors.bottom: row2.top; anchors.bottomMargin: 20; width: 858; spacing: 9
        visible: sg.promo !== null
        Btn { width: 423; label: root.t("Promote"); filled: true; onClicked: sg.choosePromo(true) }
        Btn { width: 423; label: root.t("Don't promote"); onClicked: sg.choosePromo(false) }
    }
    Row {
        id: row2
        anchors.bottom: parent.bottom; anchors.bottomMargin: 40; width: 858; spacing: 9
        Btn { width: 280; label: root.t("New game"); filled: sg.outcome !== ""; onClicked: sg.reset() }
        Btn { width: 280; size: 28; label: sg.mode === "two" ? root.t("2 players") : root.t("vs Tablet")
              onClicked: sg.setMode(sg.mode === "two" ? "tablet" : "two") }
        Btn { width: 280; size: 28; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][sg.level]); dim: sg.mode === "two"
              onClicked: { if (sg.mode === "tablet") { sg.level = (sg.level + 1) % 3; sg.save() } } }
    }
}
