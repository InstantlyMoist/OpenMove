import QtQuick
// A card of the 40-card Italian / Spanish deck, drawn here (no pictures): rank 1..7 as pips, 8 / 9 / 10 as Fante / Cavallo / Re
// (Sota / Caballo / Rey) in a frame with their value. suit 0 cups, 1 coins, 2 clubs, 3 swords; `french` draws ♥ ♦ ♣ ♠ with A, J, Q, K instead.
Rectangle {
    id: c
    property int rank: 1
    property int suit: 0
    property bool french: false
    property bool spanish: false                       // Sota / Caballo / Rey (S C R) instead of Fante / Cavallo / Re (F C R)
    property bool picked: false
    property real s: 1                                 // scale
    readonly property var inks: french ? [root.accent, root.accent, "#111111", "#111111"] : [root.accent, "#a86b00", root.green, root.blue]
    readonly property string letter: french ? ({ 1: "A", 8: "J", 9: "Q", 10: "K" })[rank] || rank
                                              : rank === 8 ? (spanish ? "S" : "F") : rank === 9 ? "C" : rank === 10 ? "R" : rank
    width: 120 * s; height: 168 * s; radius: 12 * s; color: "white"
    border.width: picked ? 7 * s : 3 * s; border.color: picked ? root.accent : "black"
    onRankChanged: face.requestPaint()
    onSuitChanged: face.requestPaint()
    onFrenchChanged: face.requestPaint()
    onSpanishChanged: face.requestPaint()
    onSChanged: face.requestPaint()

    // pip positions on the 120 x 168 card, right of the corner index
    readonly property var pips: ({
        1: [[76, 84]], 2: [[76, 40], [76, 128]], 3: [[76, 34], [76, 84], [76, 134]],
        4: [[58, 42], [94, 42], [58, 126], [94, 126]], 5: [[58, 42], [94, 42], [76, 84], [58, 126], [94, 126]],
        6: [[58, 34], [94, 34], [58, 84], [94, 84], [58, 134], [94, 134]],
        7: [[58, 34], [94, 34], [76, 59], [58, 84], [94, 84], [58, 134], [94, 134]] })

    Canvas {
        id: face
        anchors.fill: parent; renderTarget: Canvas.Image
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset(); ctx.scale(c.s, c.s)
            var ink = c.inks[c.suit]
            c.mark(ctx, c.suit, 24, 66, 22, ink)
            ctx.fillStyle = ink; ctx.textAlign = "center"; ctx.textBaseline = "middle"
            ctx.font = "bold " + (c.letter.length > 1 ? 28 : 34) + "px '" + root.sans + "'"
            ctx.fillText(c.letter, 24, 30)
            if (c.rank <= 7) {
                var big = c.rank === 1 ? 52 : c.rank <= 3 ? 38 : c.rank <= 5 ? 32 : 26
                c.pips[c.rank].forEach(function(p) { c.mark(ctx, c.suit, p[0], p[1], big, ink) })
            } else {
                ctx.lineWidth = 3; ctx.strokeStyle = ink; ctx.strokeRect(46, 14, 62, 140)
                c.mark(ctx, c.suit, 77, 38, 26, ink)
                c.mark(ctx, c.suit, 77, 130, 26, ink)
                ctx.fillStyle = ink; ctx.font = "bold 46px '" + root.serif + "'"; ctx.fillText(c.letter, 77, 76)
                ctx.font = "bold 20px '" + root.sans + "'"; ctx.fillText("= " + c.rank, 77, 106)
            }
        }
    }

    // One suit symbol of size sz (px) centred on x, y.
    function mark(ctx, kind, x, y, sz, ink) {
        ctx.save(); ctx.translate(x, y); ctx.scale(sz, sz)
        if (kind === 3 && !french) ctx.scale(1.2, 1.2)                // the sword is thin: draw it a little larger
        ctx.fillStyle = ink; ctx.strokeStyle = ink; ctx.lineWidth = 0.06
        if (french) {
            ctx.restore()
            ctx.fillStyle = ink; ctx.textAlign = "center"; ctx.textBaseline = "middle"
            ctx.font = Math.round(sz * 1.1) + "px 'DejaVu Sans'"
            ctx.fillText(["♥", "♦", "♣", "♠"][kind], x, y + sz * 0.05)
            return
        }
        ctx.beginPath()
        if (kind === 0) {                                          // cup: bowl, stem and foot
            ctx.moveTo(-0.5, -0.45); ctx.lineTo(0.5, -0.45)
            ctx.bezierCurveTo(0.5, 0.05, 0.22, 0.16, 0.07, 0.18)
            ctx.lineTo(0.07, 0.36); ctx.lineTo(0.32, 0.5); ctx.lineTo(-0.32, 0.5); ctx.lineTo(-0.07, 0.36); ctx.lineTo(-0.07, 0.18)
            ctx.bezierCurveTo(-0.22, 0.16, -0.5, 0.05, -0.5, -0.45)
            ctx.fill()
        } else if (kind === 1) {                                   // coin: a disc with a ring and a dot
            ctx.arc(0, 0, 0.5, 0, 6.2832); ctx.fill()
            ctx.strokeStyle = "white"; ctx.lineWidth = 0.07; ctx.beginPath(); ctx.arc(0, 0, 0.33, 0, 6.2832); ctx.stroke()
            ctx.fillStyle = "white"; ctx.beginPath(); ctx.arc(0, 0, 0.1, 0, 6.2832); ctx.fill()
        } else if (kind === 2) {                                   // club: a knotted stick on the diagonal
            ctx.lineCap = "round"; ctx.lineWidth = 0.26
            ctx.moveTo(-0.33, 0.4); ctx.lineTo(0.33, -0.4); ctx.stroke()
            ctx.beginPath(); ctx.arc(0.33, -0.4, 0.2, 0, 6.2832); ctx.fill()
            ctx.strokeStyle = "white"; ctx.lineWidth = 0.05; ctx.lineCap = "butt"
            ctx.beginPath(); ctx.moveTo(-0.2, 0.15); ctx.lineTo(-0.02, 0.3); ctx.moveTo(0.05, -0.12); ctx.lineTo(0.23, 0.03); ctx.stroke()
        } else {                                                   // sword: blade, guard, grip and pommel
            ctx.moveTo(0, -0.52); ctx.lineTo(0.11, -0.36); ctx.lineTo(0.11, 0.1); ctx.lineTo(-0.11, 0.1); ctx.lineTo(-0.11, -0.36)
            ctx.fill()
            ctx.fillRect(-0.32, 0.1, 0.64, 0.1)
            ctx.fillRect(-0.05, 0.2, 0.1, 0.18)
            ctx.beginPath(); ctx.arc(0, 0.43, 0.08, 0, 6.2832); ctx.fill()
        }
        ctx.restore()
    }
}
