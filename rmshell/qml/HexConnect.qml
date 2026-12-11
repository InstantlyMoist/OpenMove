import QtQuick
import "HexConnect.js" as H
Item {
    id: hx
    readonly property real cw: 50
    readonly property real hh: cw * 1.1547
    readonly property real rp: hh * 0.75
    readonly property real ox: 24
    readonly property real oy: 26
    property var b: H.newBoard()
    property int turn: 1                 // 1 red moves first
    property int me: 1
    property bool swapRule: true
    property int moveNo: 0
    property int winner: 0
    property int last: -1
    property int first: -1
    property bool swapped: false
    property var chain: []
    property var hist: []
    property var rec: ({ w: 0, l: 0 })
    property string msg: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintCell: -1
    property string hintText: ""
    function clearHint() { hintCell = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (winner || turn !== me) return
        var cell = -1, t
        if (canSwap && H.shouldSwap(first)) t = root.t("Hint: press Swap. The opening stone is strong, so take it over.")
        else if (moveNo === 0 && swapRule) { cell = 5 * 11 + 1; t = root.t("Hint: open with a modest stone near the edge, so the tablet is less keen to swap it.") }
        else if (moveNo === 0) { cell = 60; t = root.t("Hint: the centre is the strongest opening.") }
        else { var r = H.hint(b, me, 500, Math.random); if (!r) return; cell = r.cell; t = root.t("Hint: play on the ringed cell. %1", root.t(r.why)) }
        if (hintText === "") hints++
        hintCell = cell; hintText = t; hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: hx.clearHint() }
    onHintCellChanged: cv.requestPaint()
    readonly property int needMe: b ? H.dist(b, me) : 0
    readonly property int needAi: b ? H.dist(b, 3 - me) : 0
    readonly property bool canSwap: swapRule && !swapped && moveNo === 1 && me === 2 && turn === 2 && winner === 0
    function colName(c) { return c === 1 ? root.t("Red") : root.t("Blue") }
    function save() { sys.writeData("hexconnect", JSON.stringify({ b: b, turn: turn, me: me, swapRule: swapRule, moveNo: moveNo, winner: winner, last: last, first: first, chain: chain, rec: rec, swapped: swapped })) }
    function snap() { var h = hist.slice(); h.push({ b: b, turn: turn, me: me, moveNo: moveNo, last: last, first: first, swapped: swapped, rec: rec }); hist = h }
    function reset(side) {
        me = side; b = H.newBoard(); turn = 1; moveNo = 0; winner = 0; last = -1; first = -1; swapped = false; chain = []; hist = []; msg = ""; hints = 0; clearHint()
        save(); if (turn !== me) ai.start()
    }
    function place(i) {
        snap()
        var t = b.slice(); t[i] = turn; b = t; last = i; moveNo++
        if (moveNo === 1) first = i
        if (H.won(t, turn)) {
            winner = turn; chain = H.chain(t, turn) || []
            var iWin = winner === me; rec = { w: rec.w + (iWin ? 1 : 0), l: rec.l + (iWin ? 0 : 1) }
        } else turn = 3 - turn
        msg = ""; save()
    }
    function tap(i) {
        if (winner || turn !== me || b[i] !== 0) return
        place(i)
        if (!winner) ai.start()
    }
    function doSwap() {
        if (!canSwap) return
        clearHint(); snap(); me = 1; swapped = true; msg = root.t("You swapped: you are now Red, with the first stone."); save(); ai.start()
    }
    function undo() {
        if (!hist.length) return
        var h = hist.slice(), s
        while (h.length) { s = h.pop(); if (s.turn === s.me) break }
        b = s.b; turn = s.turn; me = s.me; moveNo = s.moveNo; last = s.last; first = s.first; swapped = s.swapped; rec = s.rec || rec
        hist = h; winner = 0; chain = []; msg = ""; save()
        if (turn !== me) ai.start()
    }
    function aiTurn() {
        if (winner || turn === me) return
        if (moveNo === 0) { place(swapRule ? H.balancedOpening(Math.random) : H.randomOpening(Math.random)); return }
        if (moveNo === 1 && swapRule && !swapped && me === 1 && H.shouldSwap(first)) {
            snap(); me = 2; swapped = true; msg = root.t("Tablet swapped: it now owns the first stone (Red). You are Blue."); turn = 2; save(); return
        }
        place(H.genMove(b.slice(), turn, 700, Math.random))
    }
    Timer { id: ai; interval: 450; onTriggered: hx.aiTurn() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("hexconnect") || "null")
            if (o && o.b && o.b.length === 121) {
                b = o.b; turn = o.turn; me = o.me; swapRule = o.swapRule !== false; moveNo = o.moveNo; winner = o.winner; last = o.last; first = o.first; swapped = !!o.swapped; chain = o.chain || []; rec = o.rec || rec
                if (!winner && turn !== me) ai.start()
            }
        } catch (e) {}
    }
    onBChanged: { clearHint(); cv.requestPaint() }
    onChainChanged: cv.requestPaint()

    AppHeader { id: hd; title: root.t("Hex"); note: root.t("WON %1 · LOST %2", hx.rec.w, hx.rec.l) + (hx.hints > 0 && hx.winner === hx.me ? " · " + (hx.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hx.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(32); color: "#777"
            text: hx.me === 1 ? root.t("You are %1 · connect top to bottom", hx.colName(hx.me)) : root.t("You are %1 · connect left to right", hx.colName(hx.me)) }
    Canvas {
        id: cv; anchors.top: sub.bottom; anchors.topMargin: 10; width: 858; height: Math.ceil(hx.oy * 2 + hx.rp * 10 + hx.hh)
        function verts(cx, cy, R) { var v = []; for (var k = 0; k < 6; k++) { var a = (-90 + 60 * k) * Math.PI / 180; v.push([cx + R * Math.cos(a), cy + R * Math.sin(a)]) } return v }
        function centre(i) { var r = Math.floor(i / 11), c = i % 11; return [hx.ox + (c + r / 2) * hx.cw + hx.cw / 2, hx.oy + r * hx.rp + hx.hh / 2] }
        function seg(ctx, v, a, c2) { ctx.beginPath(); ctx.moveTo(v[a][0], v[a][1]); ctx.lineTo(v[c2][0], v[c2][1]); ctx.stroke() }
        onPaint: {
            var ctx = getContext("2d"), R = hx.hh / 2, i, v, k
            ctx.clearRect(0, 0, width, height)
            ctx.lineJoin = "round"; ctx.lineCap = "round"
            for (i = 0; i < 121; i++) {
                var ce = centre(i); v = verts(ce[0], ce[1], R - 1)
                ctx.beginPath(); ctx.moveTo(v[0][0], v[0][1]); for (k = 1; k < 6; k++) ctx.lineTo(v[k][0], v[k][1]); ctx.closePath()
                var s = hx.b[i]
                ctx.fillStyle = s === 1 ? root.accent : s === 2 ? root.blue : "#ffffff"; ctx.fill()
                ctx.strokeStyle = "#555"; ctx.lineWidth = 2; ctx.stroke()
            }
            if (hx.chain.length) {
                ctx.lineWidth = 6; ctx.strokeStyle = "#111"
                for (k = 0; k < hx.chain.length; k++) { var cc = centre(hx.chain[k]); v = verts(cc[0], cc[1], R - 6)
                    ctx.beginPath(); ctx.moveTo(v[0][0], v[0][1]); for (var m = 1; m < 6; m++) ctx.lineTo(v[m][0], v[m][1]); ctx.closePath(); ctx.stroke() }
            }
            ctx.lineWidth = 10
            for (i = 0; i < 11; i++) {
                ctx.strokeStyle = root.accent
                v = verts(centre(i)[0], centre(i)[1], R + 2); seg(ctx, v, 5, 0); seg(ctx, v, 0, 1)
                v = verts(centre(110 + i)[0], centre(110 + i)[1], R + 2); seg(ctx, v, 2, 3); seg(ctx, v, 3, 4)
                ctx.strokeStyle = root.blue
                v = verts(centre(i * 11)[0], centre(i * 11)[1], R + 2); seg(ctx, v, 4, 5)
                v = verts(centre(i * 11 + 10)[0], centre(i * 11 + 10)[1], R + 2); seg(ctx, v, 1, 2)
            }
            if (hx.hintCell >= 0) { var hc = centre(hx.hintCell); v = verts(hc[0], hc[1], R - 4)
                ctx.lineWidth = 9; ctx.strokeStyle = "#111"
                ctx.beginPath(); ctx.moveTo(v[0][0], v[0][1]); for (k = 1; k < 6; k++) ctx.lineTo(v[k][0], v[k][1]); ctx.closePath(); ctx.stroke()
                ctx.fillStyle = "#f2c200"; ctx.beginPath(); ctx.arc(hc[0], hc[1], 9, 0, 2 * Math.PI); ctx.fill() }
            if (hx.last >= 0) { var lc = centre(hx.last); ctx.fillStyle = "white"; ctx.beginPath(); ctx.arc(lc[0], lc[1], 8, 0, 2 * Math.PI); ctx.fill() }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: function (m) {
                var best = -1, bd = 1e9, R = hx.hh / 2
                for (var i = 0; i < 121; i++) { var c = cv.centre(i), d = Math.hypot(c[0] - m.x, c[1] - m.y); if (d < bd) { bd = d; best = i } }
                if (bd < R + 4) hx.tap(best)
            }
        }
    }
    Column {
        anchors.top: cv.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14; width: 780
        Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(54); font.weight: Font.DemiBold
                color: hx.winner ? (hx.winner === hx.me ? root.green : root.accent) : "black"
                text: hx.winner ? (hx.winner === hx.me ? root.t("You win!") : root.t("Tablet wins")) : hx.turn === hx.me ? root.t("Your move") : root.t("Tablet is thinking…") }
        Serif { width: 780; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: hx.msg ? root.accent : "#555"
                text: hx.msg ? hx.msg : hx.hintText ? hx.hintText : hx.moveNo === 0 && hx.me === 1 && hx.swapRule ? root.t("Swap rule on: the tablet may take over your first stone, so open with a modest move.") : "" }
        Rectangle { width: 780; height: 2; color: "#ccc" }
        Row { spacing: 20; anchors.horizontalCenter: parent.horizontalCenter
            Rectangle { width: 380; height: 120; radius: 12; border.width: 3; border.color: hx.me === 1 ? root.accent : root.blue; color: hx.me === 1 ? "#f7d0d2" : "#cfe0f7"
                Column { anchors.centerIn: parent; spacing: 4
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("YOU · %1", hx.colName(hx.me).toUpperCase()) }
                    Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(44); text: hx.needMe >= 999 ? root.t("blocked") : root.t("%1 stones to go", hx.needMe) } } }
            Rectangle { width: 380; height: 120; radius: 12; border.width: 3; border.color: hx.me === 1 ? root.blue : root.accent; color: hx.me === 1 ? "#cfe0f7" : "#f7d0d2"
                Column { anchors.centerIn: parent; spacing: 4
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("TABLET · %1", hx.colName(3 - hx.me).toUpperCase()) }
                    Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(44); text: hx.needAi >= 999 ? root.t("blocked") : root.t("%1 stones to go", hx.needAi) } } }
        }
        Serif { width: 780; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(28); color: "#777"; text: root.t("Shortest chain still needed, counting empty cells only.") }
    }
    Column {
        anchors.bottom: parent.bottom; spacing: 14
        Row { spacing: 18
            Btn { width: 274; label: root.t("Swap"); dim: !hx.canSwap; onClicked: hx.doSwap() }
            Btn { width: 274; label: root.t("Undo"); dim: hx.hist.length === 0; onClicked: hx.undo() }
            Btn { width: 274; label: hx.swapRule ? root.t("Swap rule: on") : root.t("Swap rule: off"); size: 28; onClicked: { hx.swapRule = !hx.swapRule; hx.save() } } }
        Row { spacing: 18
            Btn { width: hx.hintOn ? 274 : 420; label: hx.hintOn ? root.t("New: Red") : root.t("New: Red (first)"); onClicked: hx.reset(1) }
            Btn { width: hx.hintOn ? 274 : 420; label: hx.hintOn ? root.t("New: Blue") : root.t("New: Blue (second)"); filled: hx.winner !== 0; onClicked: hx.reset(2) }
            Btn { width: 274; visible: hx.hintOn; label: root.t("Hint"); dim: hx.winner !== 0 || hx.turn !== hx.me; onClicked: hx.showHint() } }
    }
}
