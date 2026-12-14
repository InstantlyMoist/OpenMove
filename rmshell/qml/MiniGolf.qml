import QtQuick
import "MiniGolf.js" as M
import "MiniGolfHoles.js" as HD
import "GameSave.js" as GS
Item {
    id: mg
    readonly property var holes: HD.HOLES
    property var g: null               // the round in progress (MiniGolf.js newRound)
    property var rec: ({ best: {}, rounds: 0 })
    property var trail: []             // dots of this player's shots on this hole
    property var pull: null            // the drag in progress: { ang, power, end, dots }
    property var hintShot: null        // { power, dots }
    property string msg: ""
    property bool showCard: false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool previewOn: root.setting("games.minigolf.preview", true) !== false
    readonly property bool trailOn: root.setting("games.minigolf.trail", true) !== false
    readonly property int maxStrokes: root.setting("games.minigolf.maxStrokes", 8)
    readonly property bool autoNext: root.setting("games.minigolf.autoNext", true) !== false
    readonly property var cur: g ? holes[g.list[g.hi]] : holes[0]
    readonly property bool aiming: g !== null && !g.fin && !g.over && !showCard && !opts.shown

    function save() {
        sys.writeData("minigolf", JSON.stringify(rec))
        sys.writeData("minigolf_game", g && !g.over ? JSON.stringify(g) : "")
    }
    function newRound() {
        autoT.stop()
        var np = root.setting("games.minigolf.players", 1)
        g = M.newRound(holes, M.holeList(root.setting("games.minigolf.holes", "all")), Math.max(1, Math.min(M.MAX_PLAYERS, np)))
        trail = []; pull = null; hintShot = null; showCard = false
        msg = turnText(); save()
    }
    function turnText() {
        if (g.np > 1) return root.t("Player %1: pull back from the ball and let go", g.cur + 1)
        return root.t("Pull back from the ball and let go: the ball flies the other way")
    }
    function resultName(n, par) {
        var d = n - par
        return d <= -2 ? root.t("Eagle") : d === -1 ? root.t("Birdie") : d === 0 ? root.t("Par") : d === 1 ? root.t("Bogey") : root.t("%1 over par", d)
    }
    function shoot(ang, power) {
        var res = M.simulate(cur, g.ball, ang, power)
        var t = M.takeShot(g, res, maxStrokes)
        trail = trailOn ? trail.concat([res.pts]) : []
        g = t.g; pull = null; hintShot = null
        var n = g.n
        if (t.ev === "sunk" && n === 1) msg = g.np > 1 ? root.t("Player %1: hole in one!", g.cur + 1) : root.t("Hole in one!")
        else if (t.ev === "sunk") msg = g.np > 1 ? root.t("Player %1: %2 (%3 strokes)", g.cur + 1, resultName(n, cur.par), n) : root.t("%1 (%2 strokes)", resultName(n, cur.par), n)
        else if (t.ev === "pickup") msg = root.t("Out of strokes: the ball is picked up and scores %1", n)
        else if (t.ev === "water") msg = root.t("Splash! One extra stroke; the ball goes back to where it was hit from")
        else msg = turnText()
        save()
        resumeAuto()
    }
    // the pause before the next hole starts by itself (also after a restore and when the options close)
    function resumeAuto() {
        if (g && g.fin && autoNext && !opts.shown && M.lastPlayerDone(g) && g.hi + 1 < g.list.length) autoT.restart(); else autoT.stop()
    }
    function next() {
        autoT.stop()
        g = M.advance(g, holes); trail = []; pull = null; hintShot = null
        if (g.over) { rec = M.recordRound(rec, g); showCard = true; msg = root.t("Round finished") }
        else msg = turnText()
        save()
    }
    Timer { id: autoT; interval: 2500; onTriggered: mg.next() }

    function aimTo(x, y) {
        var s = M.pullShot(g.ball, [x, y])
        if (!s) { pull = null; return }
        var len = Math.min(M.PULL_MAX, Math.sqrt(Math.pow(g.ball[0] - x, 2) + Math.pow(g.ball[1] - y, 2)))
        s.end = [g.ball[0] - Math.cos(s.ang) * len, g.ball[1] - Math.sin(s.ang) * len]
        s.dots = previewOn ? M.preview(cur, g.ball, s.ang, s.power) : []
        pull = s
    }
    function letGo() { if (pull) shoot(pull.ang, pull.power); else pull = null }

    function showHint() {
        if (!aiming || g.hinted) return
        msg = root.t("Looking for a shot…")
        hintT.start()
    }
    Timer { id: hintT; interval: 60
        onTriggered: {
            var b = M.bestShot(mg.cur, mg.g.ball), o = mg.g
            o = JSON.parse(JSON.stringify(o)); o.hinted = true; o.hints = (o.hints || 0) + 1; mg.g = o
            mg.hintShot = { power: b.power, dots: M.simulate(mg.cur, mg.g.ball, b.ang, b.power, 2).pts }
            mg.msg = root.t("Hint: the blue dots show a good shot. Pull back the other way, about %1% of full power", Math.round(b.power * 100))
            mg.save()
        } }

    Component.onCompleted: {
        try { var r = JSON.parse(sys.readData("minigolf") || "{}"); if (M.validRecord(r)) rec = r } catch (e) {}
        var s = GS.parse(sys.readData("minigolf_game"), function (o) { return M.validRound(o, holes) })
        if (s) { g = s; msg = g.fin ? root.t("Hole finished") : turnText(); resumeAuto() } else newRound()
        var m = /#hole(\d+)/.exec(startPage)                  // screenshot hook: "app:MiniGolf#hole7"
        if (m && g.list.indexOf(m[1] - 1) >= 0) { var o = JSON.parse(JSON.stringify(g)); o.hi = o.list.indexOf(m[1] - 1); o.ball = holes[m[1] - 1].tee.slice(); o.fin = false; o.n = 0; g = o }
        if (startPage.indexOf("#card") >= 0) showCard = true
        if (startPage.indexOf("#opts") >= 0) opts.show()
    }

    // The drag may leave the course while you pull back, so this covers the whole page (under the buttons).
    MouseArea {
        anchors.fill: parent; enabled: mg.aiming
        property bool drag: false
        // a drag has to start near the ball (80 px: easy for a finger)
        onPressed: (m) => { drag = Math.pow(m.x - mg.g.ball[0], 2) + Math.pow(m.y - course.y - mg.g.ball[1], 2) <= 6400
            if (drag) mg.aimTo(m.x, m.y - course.y); else mg.msg = root.t("Start the drag at the ball") }
        onPositionChanged: (m) => { if (drag) mg.aimTo(m.x, m.y - course.y) }
        onReleased: { if (drag) mg.letGo(); drag = false }
        onCanceled: { drag = false; mg.pull = null }
    }

    AppHeader { id: hd; title: root.t("Mini Golf"); note: g && g.hints > 0 ? root.t("WITH HINTS") : rec.best[M.modeOf(g ? g.list : [])] > 0 ? root.t("BEST %1", rec.best[M.modeOf(g ? g.list : [])]) : "" }
    Row { id: info; y: hd.y + hd.height + 6; width: 858; height: 56
        Serif { width: 429; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
                text: g ? root.t("Hole %1 · Par %2", g.list[g.hi] + 1, cur.par) : "" }
        Serif { width: 429; horizontalAlignment: Text.AlignRight; font.pixelSize: root.fs(34)
                text: !g ? "" : g.fin ? root.t("Holed in %1", g.n) : g.np > 1 ? root.t("Player %1 · stroke %2", g.cur + 1, g.n + 1) : root.t("Stroke %1", g.n + 1) } }

    // ---- the course ----
    Item {
        id: course; y: info.y + info.height + 8; width: 858; height: 1000
        Canvas {
            id: bg; anchors.fill: parent; renderTarget: Canvas.Image
            property var hole: mg.cur
            onHoleChanged: requestPaint()
            function fillPoly(c, p) { c.beginPath(); for (var i = 0; i < p.length; i += 2) { if (i) c.lineTo(p[i], p[i + 1]); else c.moveTo(p[i], p[i + 1]) } c.closePath() }
            // draws pat(c, x, y) on a grid inside the polygons p (clipped to them)
            function pattern(c, polys, step, pat) {
                c.save(); c.beginPath()
                for (var k = 0; k < polys.length; k++) { var p = polys[k]; for (var i = 0; i < p.length; i += 2) { if (i) c.lineTo(p[i], p[i + 1]); else c.moveTo(p[i], p[i + 1]) } c.closePath() }
                c.clip()
                for (var y = 0; y < M.H; y += step) for (var x = 0; x < M.W; x += step) pat(c, x + (Math.floor(y / step) % 2) * step / 2, y)
                c.restore()
            }
            onPaint: {
                var c = getContext("2d"), h = hole, i, k
                c.reset()
                c.fillStyle = "#e4f2dc"; fillPoly(c, h.wall[0]); c.fill()
                if (h.sand) { c.fillStyle = "#fbe8bf"; for (i = 0; i < h.sand.length; i++) { fillPoly(c, h.sand[i]); c.fill() }
                    c.fillStyle = "#8a7440"; pattern(c, h.sand, 16, function (cc, x, y) { cc.fillRect(x, y, 3, 3) }) }
                if (h.water) { c.fillStyle = "#cfe3f5"; for (i = 0; i < h.water.length; i++) { fillPoly(c, h.water[i]); c.fill() }
                    c.strokeStyle = root.blue; c.lineWidth = 2
                    pattern(c, h.water, 26, function (cc, x, y) { cc.beginPath(); cc.moveTo(x, y + 10); cc.quadraticCurveTo(x + 6, y + 2, x + 13, y + 10); cc.quadraticCurveTo(x + 20, y + 18, x + 26, y + 10); cc.stroke() }) }
                if (h.slope) for (k = 0; k < h.slope.length; k++) {
                    var ax = h.slope[k][1], ay = h.slope[k][2], al = Math.sqrt(ax * ax + ay * ay), ux = ax / al, uy = ay / al
                    c.fillStyle = "#e9e9e9"; fillPoly(c, h.slope[k][0]); c.fill()
                    c.strokeStyle = "#555"; c.lineWidth = 3
                    pattern(c, [h.slope[k][0]], 60, function (cc, x, y) {
                        cc.beginPath(); cc.moveTo(x - ux * 14 - uy * 12, y - uy * 14 + ux * 12); cc.lineTo(x + ux * 14, y + uy * 14); cc.lineTo(x - ux * 14 + uy * 12, y - uy * 14 - ux * 12); cc.stroke() }) }
                c.lineJoin = "round"; c.strokeStyle = "black"; c.lineWidth = 7
                for (i = 1; i < h.wall.length; i++) { c.fillStyle = "#c9c3b4"; fillPoly(c, h.wall[i]); c.fill(); c.stroke() }
                fillPoly(c, h.wall[0]); c.stroke()
                if (h.bump) for (i = 0; i < h.bump.length; i++) {
                    c.fillStyle = "black"; c.beginPath(); c.arc(h.bump[i][0], h.bump[i][1], h.bump[i][2], 0, 2 * Math.PI); c.fill()
                    c.strokeStyle = "white"; c.lineWidth = 4; c.beginPath(); c.arc(h.bump[i][0], h.bump[i][1], h.bump[i][2] - 9, 0, 2 * Math.PI); c.stroke() }
                c.strokeStyle = "#666"; c.lineWidth = 3; c.beginPath(); c.arc(h.tee[0], h.tee[1], 20, 0, 2 * Math.PI); c.stroke()
                c.fillStyle = "black"; c.beginPath(); c.arc(h.cup[0], h.cup[1], M.CUP, 0, 2 * Math.PI); c.fill()
                c.strokeStyle = "black"; c.lineWidth = 4; c.beginPath(); c.moveTo(h.cup[0], h.cup[1]); c.lineTo(h.cup[0], h.cup[1] - 54); c.stroke()
                c.fillStyle = root.accent; c.beginPath(); c.moveTo(h.cup[0], h.cup[1] - 54); c.lineTo(h.cup[0] + 30, h.cup[1] - 43); c.lineTo(h.cup[0], h.cup[1] - 32); c.closePath(); c.fill()
            }
        }
        Canvas {
            // reaches past the course so the pulled-back end of the aim band is not cut off
            id: fg; x: -200; y: -200; width: 1258; height: 1400; renderTarget: Canvas.Image
            property var st: [mg.g, mg.trail, mg.pull, mg.hintShot]
            onStChanged: requestPaint()
            function dots(c, pts, r) { for (var i = 0; i < pts.length; i++) { c.beginPath(); c.arc(pts[i][0], pts[i][1], r, 0, 2 * Math.PI); c.fill() } }
            onPaint: {
                var c = getContext("2d"), i
                c.reset()
                c.translate(200, 200)
                if (!mg.g) return
                var b = mg.g.ball, inCup = mg.g.fin && mg.g.last === "sunk"
                c.fillStyle = "#777"; for (i = 0; i < mg.trail.length; i++) dots(c, mg.trail[i], 3)
                if (mg.hintShot) { c.fillStyle = root.blue; dots(c, mg.hintShot.dots, 5) }
                if (mg.pull) {
                    c.fillStyle = "black"; dots(c, mg.pull.dots, 4)
                    c.strokeStyle = root.accent; c.lineWidth = 6; c.beginPath(); c.moveTo(b[0], b[1]); c.lineTo(mg.pull.end[0], mg.pull.end[1]); c.stroke()
                    c.fillStyle = root.accent; c.beginPath(); c.arc(mg.pull.end[0], mg.pull.end[1], 14, 0, 2 * Math.PI); c.fill()
                    c.fillStyle = "black"; c.font = "bold 30px sans-serif"; c.textAlign = "center"
                    c.fillText(Math.round(mg.pull.power * 100) + "%", mg.pull.end[0], mg.pull.end[1] + (mg.pull.end[1] > b[1] ? 46 : -26))
                }
                var bx = inCup ? mg.cur.cup[0] : b[0], by = inCup ? mg.cur.cup[1] : b[1]
                c.fillStyle = "white"; c.strokeStyle = "black"; c.lineWidth = 3
                c.beginPath(); c.arc(bx, by, inCup ? 9 : 12, 0, 2 * Math.PI); c.fill(); c.stroke()
            }
        }
    }

    Serif { id: ms; y: 1200; width: 858; height: 84; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(30); color: g && g.fin && g.last === "sunk" ? root.green : "black"; text: mg.msg }
    Row { id: pl; y: 1296; spacing: 10; anchors.horizontalCenter: parent.horizontalCenter
        Repeater { model: g ? g.np : 0
            Rectangle { width: g.np === 1 ? 420 : 200; height: 70; radius: 12; border.width: g.cur === index && !g.over ? 5 : 2; border.color: "black"
                color: g.cur === index && !g.over ? "#f1f1f1" : "white"
                Serif { anchors.centerIn: parent; font.pixelSize: root.fs(28)
                        text: g.np === 1 ? root.t("Total %1 (%2)", M.total(g, 0), M.vsPar(M.total(g, 0), M.parSoFar(g, 0, mg.holes)))
                                         : root.t("P%1  %2 (%3)", index + 1, M.total(g, index), M.vsPar(M.total(g, index), M.parSoFar(g, index, mg.holes))) } } } }
    Btn { id: nx; visible: g !== null && g.fin; y: 1384; width: 858; label: !g ? "" : !M.lastPlayerDone(g) ? root.t("Next player") : g.hi + 1 < g.list.length ? root.t("Next hole") : root.t("Final scorecard"); filled: true; onClicked: mg.next() }

    Row { anchors.bottom: parent.bottom; spacing: 12; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: 205.5; visible: mg.hintOn; label: root.t("Hint"); dim: !mg.aiming || (g !== null && g.hinted); onClicked: mg.showHint() }
        Btn { width: mg.hintOn ? 205.5 : 278; label: root.t("Card"); onClicked: mg.showCard = true }
        Btn { width: mg.hintOn ? 205.5 : 278; label: root.t("Options"); onClicked: opts.show() }
        NewBtn { width: mg.hintOn ? 205.5 : 278; busy: g !== null && !g.over && (g.n > 0 || M.total(g, 0) > 0 || g.hi > 0); onConfirmed: mg.newRound() } }

    // ---- scorecard ----
    Rectangle {
        id: card; visible: mg.showCard; x: 0; y: hd.height; width: 858; height: mg.height - hd.height; color: "white"; z: 20
        MouseArea { anchors.fill: parent }
        Serif { id: ct; width: 858; y: 6; font.pixelSize: root.fs(46); font.weight: Font.DemiBold; text: g && g.over ? root.t("Final scorecard") : root.t("Scorecard") }
        Column { id: tables; y: 76; spacing: 26
            Repeater { model: g ? Math.ceil(g.list.length / 9) : 0
                Column { id: blk; readonly property int b0: index * 9; readonly property int cnt: Math.min(9, g.list.length - b0)
                    // header: hole numbers, then par, then one row per player
                    Row { Repeater { model: blk.cnt + 2
                            Rectangle { width: index === 0 ? 130 : index === blk.cnt + 1 ? 126 : 62; height: 52; color: "#eee"; border.width: 1; border.color: "#999"
                                Serif { anchors.centerIn: parent; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
                                        text: index === 0 ? root.t("Hole") : index === blk.cnt + 1 ? root.t("Sum") : g.list[blk.b0 + index - 1] + 1 } } } }
                    Row { Repeater { model: blk.cnt + 2
                            Rectangle { width: index === 0 ? 130 : index === blk.cnt + 1 ? 126 : 62; height: 52; border.width: 1; border.color: "#999"
                                Serif { anchors.centerIn: parent; font.pixelSize: root.fs(26); color: "#555"
                                        text: { if (index === 0) return root.t("Par"); var s = 0; for (var i = 0; i < blk.cnt; i++) s += mg.holes[g.list[blk.b0 + i]].par
                                                return index === blk.cnt + 1 ? s : mg.holes[g.list[blk.b0 + index - 1]].par } } } } }
                    Repeater { model: g.np
                        Row { readonly property int pi: index
                            Repeater { model: blk.cnt + 2
                                Rectangle { width: index === 0 ? 130 : index === blk.cnt + 1 ? 126 : 62; height: 56; border.width: 1; border.color: "#999"
                                    readonly property int v: index > 0 && index <= blk.cnt ? g.sc[pi][blk.b0 + index - 1] : 0
                                    readonly property int par: index > 0 && index <= blk.cnt ? mg.holes[g.list[blk.b0 + index - 1]].par : 0
                                    color: v > 0 && v < par ? "#d6eedc" : v > par ? "#fbe8bf" : "white"
                                    Serif { anchors.centerIn: parent; font.pixelSize: root.fs(28); font.weight: v > 0 && v !== par ? Font.DemiBold : Font.Normal
                                        text: { if (index === 0) return g.np === 1 ? root.t("You") : root.t("P%1", pi + 1)
                                                if (index === blk.cnt + 1) { var s = 0; for (var i = 0; i < blk.cnt; i++) if (g.sc[pi][blk.b0 + i] > 0) s += g.sc[pi][blk.b0 + i]; return s > 0 ? s : "" }
                                                return v > 0 ? v : "" } } } } } }
                }
            }
        }
        Column { y: tables.y + tables.height + 24; spacing: 6; width: 858
            Repeater { model: g ? g.np : 0
                Serif { font.pixelSize: root.fs(32); text: root.t("Player %1: %2 (%3)", index + 1, M.total(g, index), M.vsPar(M.total(g, index), M.parSoFar(g, index, mg.holes))) } }
            Serif { visible: g !== null && g.over && g.hints > 0; font.pixelSize: root.fs(28); color: "#555"
                    text: root.t("With hints: this round does not count as a best round.") }
            Serif { visible: g !== null && g.over && !(g.hints > 0) && rec.best[M.modeOf(g.list)] > 0; font.pixelSize: root.fs(28); color: "#555"
                    text: root.t("Best round: %1 strokes", rec.best[M.modeOf(g ? g.list : [])]) }
        }
        Row { anchors.bottom: parent.bottom; spacing: 12
            Btn { width: g && g.over ? 423 : 858; label: root.t("Close"); onClicked: mg.showCard = false }
            Btn { visible: g !== null && g.over; width: 423; label: root.t("New game"); filled: true; onClicked: mg.newRound() } }
    }

    // ---- options ----
    OptionsPanel {
        id: opts; y: hd.y + hd.height
        onShownChanged: { if (shown) { autoT.stop(); mg.pull = null } else { mg.resumeAuto(); fg.requestPaint() } }
        SetChoice { label: root.t("HOLES"); path: "games.minigolf.holes"; dflt: "all"; note: root.t("From the next game.")
                    options: [["front", root.t("Front 9")], ["back", root.t("Back 9")], ["all", root.t("All 18")]] }
        SetChoice { label: root.t("PLAYERS"); path: "games.minigolf.players"; dflt: 1; note: root.t("From the next game.")
                    options: [[1, "1"], [2, "2"], [3, "3"], [4, "4"]] }
        SetToggle { label: root.t("SHOW THE AIM LINE"); path: "games.minigolf.preview"; dflt: true; note: root.t("A short dotted line shows the first part of the shot while you pull back.") }
        SetToggle { label: root.t("SHOW THE BALL TRAIL"); path: "games.minigolf.trail"; dflt: true; note: root.t("Dots along the path of the shots you have played on this hole.") }
        SetChoice { label: root.t("MOST STROKES PER HOLE"); path: "games.minigolf.maxStrokes"; dflt: 8; note: root.t("Then the ball is picked up and the hole scores that many.")
                    options: [[6, "6"], [8, "8"], [10, "10"]] }
        SetToggle { label: root.t("NEXT HOLE BY ITSELF"); path: "games.minigolf.autoNext"; dflt: true; note: root.t("When everyone has finished a hole, go on to the next one after a moment.") }
    }
}
