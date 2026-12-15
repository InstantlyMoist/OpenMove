import QtQuick
import "PaperRace.js" as PR
import "GameSave.js" as GS
Item {
    id: pr
    readonly property real cell: 21                                   // small enough for the steering pad under the board
    readonly property real ox: (858 - PR.GW * cell) / 2               // the dots start this far in from the page edge
    readonly property real oy: 8                                      // and this far down from the top of the board
    readonly property var carCol: ["#111111", root.accent, root.blue, root.green]
    readonly property var trackNames: ({ oval: root.t("Oval"), bean: root.t("Bean"), wedge: root.t("Wedge"), slot: root.t("Slot"), waist: root.t("Waist"),
                                         kite: root.t("Kite"), drop: root.t("Drop"), elbow: root.t("Elbow"), r: root.t("Random track") })
    property var tk: null                // the track
    property var rc: null                // the race (cars, whose turn)
    property var rec: ({ w: 0, l: 0, best: ({}) })
    property var events: []              // what happened this round (at most two lines)
    property var plans: ({})             // car -> the line the computer expects to drive next
    property var hintMv: null
    property var hintPlan: []
    property string hintText: ""
    property var pendCrash: null         // a crashing dot tapped once, waiting for the second tap
    property var autoMv: null            // a move about to be played automatically
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property int level: { var v = root.setting("games.paperrace.level", "normal"); return v === "easy" ? 0 : v === "hard" ? 2 : 1 }
    readonly property bool autoOn: root.setting("games.paperrace.auto", true) === true
    readonly property bool warnOn: root.setting("games.paperrace.warn", true) === true
    readonly property bool dotsOn: root.setting("games.paperrace.dots", true) === true
    readonly property bool planOn: root.setting("games.paperrace.plan", false) === true
    readonly property int speedMs: root.setting("games.paperrace.speed", 600)
    readonly property bool hot: rc !== null && rc.cars.filter(function (c) { return c.human }).length > 1
    readonly property var car: rc ? rc.cars[rc.cur] : null
    readonly property bool myTurn: rc !== null && !rc.over && car.human && autoMv === null
    readonly property var cs: rc !== null && !rc.over && car.human ? PR.cands(tk, rc) : []
    readonly property var order: rc !== null && rc.over ? PR.ranking(tk, rc) : []

    function nm(i) { return hot ? root.t("Player %1", i + 1) : i === 0 ? root.t("You") : rc.cars.length === 2 ? root.t("Tablet") : [root.t("Ada"), root.t("Bram"), root.t("Cees")][i - 1] }
    function lapText(c) { return c.fin >= 0 ? root.t("Finished") : root.t("Lap %1/%2 · turn %3", Math.min(rc.laps, c.maxLaps + 1), rc.laps, c.turns + 1) }
    function save() { sys.writeData("paperrace_game", JSON.stringify({ rec: rec, game: rc && !rc.over ? rc : null })) }

    function newRace() {
        aiT.stop(); autoT.stop()
        var mode = root.setting("games.paperrace.mode", "cpu"), n = mode === "cpu" ? 1 + root.setting("games.paperrace.opps", 2) : root.setting("games.paperrace.humans", 2), h = []
        for (var i = 0; i < n; i++) h.push(mode === "cpu" ? i === 0 : true)
        tk = PR.buildTrack(root.setting("games.paperrace.track", "oval"), Math.floor(Math.random() * 100000))
        rc = PR.newRace(tk, { laps: root.setting("games.paperrace.laps", 2), humans: h, crash: root.setting("games.paperrace.crash", "restart"),
                              penalty: root.setting("games.paperrace.penalty", 2) })
        events = []; plans = {}; clearHint(); pendCrash = null; autoMv = null
        save(); next()
    }
    function say(text) { if (text) events = events.concat([text]).slice(-2) }
    function eventText(ev, before) {
        var who = nm(ev.who)
        if (ev.crash) return ev.out ? root.t("%1 crashed out of the race.", who) : root.t("%1 crashed! Back to the last point, turns lost: %2", who, before.penalty)
        if (ev.fin) return root.t("%1 crosses the line: the race is run.", who)
        return ev.lap ? root.t("%1 finished a lap in %2 turns.", who, ev.lap) : ""
    }
    // plays the dot (x, y) for the car whose turn it is
    function doMove(x, y, plan) {
        var before = rc, r = PR.play(tk, rc, x, y)
        if (!r) return
        if (before.cars[before.cur].human) events = []
        var p = JSON.parse(JSON.stringify(plans)); p[before.cur] = plan || []
        plans = p; rc = r.S; pendCrash = null; clearHint()
        say(eventText(r.ev, before))
        if (r.ev.lap && before.cars[before.cur].human && !hot && tk.id !== PR.RANDOM && (!rec.best[tk.id] || r.ev.lap < rec.best[tk.id])) {
            var b = JSON.parse(JSON.stringify(rec)); b.best[tk.id] = r.ev.lap; rec = b
            say(root.t("New lap record: %1 turns!", r.ev.lap))
        }
        if (rc.over) finish(); else { save(); next() }
    }
    function finish() {
        var w = order[0], r = JSON.parse(JSON.stringify(rec))
        if (!hot) { if (w === 0) r.w++; else r.l++ }
        rec = r
        say(!hot && w === 0 ? root.t("You win the race!") : root.t("%1 wins the race!", nm(w)))
        save()
    }
    // what happens next: the computer thinks, or a lone safe move is played for you
    function next() {
        if (rc.over) return
        if (!car.human) { aiT.restart(); return }
        if (!autoOn) return
        var ok = cs.filter(function (m) { return m.st === "ok" })
        if (ok.length === 1) { autoMv = ok[0]; autoT.restart() }
        else if (!ok.length) { autoMv = PR.crashMove(tk, rc); autoT.restart() }
    }
    function aiMove() {
        if (rc.over || car.human) return
        var m = PR.search(tk, rc, level, 0, Math.random)
        if (m) doMove(m.x, m.y, m.plan)
        else { var c = PR.crashMove(tk, rc); doMove(c.x, c.y, []) }
    }
    function tap(mx, my) {
        if (!myTurn) return
        var gx = (mx - ox) / cell, gy = (my - oy) / cell, best = null, bd = 0.6
        for (var i = 0; i < cs.length; i++) { var d = Math.sqrt(Math.pow(cs[i].x - gx, 2) + Math.pow(cs[i].y - gy, 2)); if (d < bd) { bd = d; best = cs[i] } }
        if (best) choose(best)
    }
    // plays or arms a chosen dot: from a tap on the board or a button of the steering pad
    function choose(best) {
        if (!myTurn) return
        clearHint()
        if (best.st === "taken") { pendCrash = null; return }
        if (best.st === "crash" && warnOn && !(pendCrash && pendCrash.x === best.x && pendCrash.y === best.y)) { pendCrash = best; return }
        doMove(best.x, best.y, null)
    }
    function clearHint() { hintMv = null; hintPlan = []; hintText = ""; hintT.stop(); cv.requestPaint() }
    function showHint() {
        if (!myTurn) return
        var m = PR.search(tk, rc, 2, 700, Math.random)
        hintMv = m ? { x: m.x, y: m.y } : null
        hintPlan = m ? m.plan.slice(0, 8) : []
        hintText = m ? root.t("Hint: the ringed dot is a fast, safe move. The dotted line shows where it leads.") : root.t("Hint: every move crashes now.")
        hintT.restart(); cv.requestPaint()
    }
    Timer { id: hintT; interval: 8000; onTriggered: pr.clearHint() }
    Timer { id: aiT; interval: Math.max(30, pr.speedMs); onTriggered: pr.aiMove() }
    Timer { id: autoT; interval: 450; onTriggered: { var m = pr.autoMv; pr.autoMv = null; if (m) pr.doMove(m.x, m.y, null) } }
    onRcChanged: cv.requestPaint()
    onPlansChanged: cv.requestPaint()
    onPlanOnChanged: cv.requestPaint()

    Component.onCompleted: {
        var o = GS.parse(sys.readData("paperrace_game"), function (o) { return PR.validRec(o.rec) && (o.game === null || PR.validRace(o.game)) })
        if (o) rec = o.rec
        if (o && o.game) { rc = o.game; tk = PR.buildTrack(rc.track, rc.seed); next() } else newRace()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
    }

    AppHeader { id: hd; title: root.t("Paper Racing"); note: pr.rc ? root.t("LAP %1/%2 · TURN %3", Math.min(pr.rc.laps, pr.car.maxLaps + 1), pr.rc.laps, pr.car.turns + 1) : "" }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 4; x: 24; width: 810; height: 80; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter
            font.pixelSize: root.fs(26); font.weight: Font.DemiBold
            color: pr.rc && pr.rc.over && !pr.hot && pr.order[0] === 0 ? root.green : "black"
            text: pr.hintText ? pr.hintText : (pr.events.join("\n") + (pr.rc && pr.rc.over ? "" : (pr.events.length ? "\n" : "") + pr.prompt)) }
    readonly property string prompt: rc === null || rc.over ? "" : autoMv !== null ? (autoMv.st === "ok" ? root.t("Only one safe move: playing it for you") : root.t("Every move crashes"))
        : pendCrash ? root.t("That move leaves the track! Tap it again to crash.")
        : !car.human ? root.t("%1 is thinking…", nm(rc.cur)) : hot ? root.t("%1: tap a dot", nm(rc.cur)) : root.t("Your move: tap a dot")

    Row { id: strip; anchors.top: st.bottom; anchors.topMargin: 6; x: 1
        Repeater { model: pr.rc ? pr.rc.cars.length : 0
            Rectangle { readonly property var c: pr.rc.cars[index]
                width: 214; height: 68; color: "white"; border.width: pr.rc.cur === index && !pr.rc.over ? 5 : 2; border.color: pr.carCol[index]
                Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: 17; color: pr.carCol[index]; opacity: c.out ? 0.35 : 1
                    Text { anchors.centerIn: parent; text: index + 1; color: "white"; font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold } }
                Column { x: 52; anchors.verticalCenter: parent.verticalCenter; width: 156; spacing: 2
                    Serif { width: 156; elide: Text.ElideRight; font.pixelSize: root.fs(24); font.weight: Font.DemiBold
                            text: pr.rc.over ? root.t("#%1 · %2", pr.order.indexOf(index) + 1, pr.nm(index)) : pr.nm(index) }
                    Serif { width: 156; elide: Text.ElideRight; font.pixelSize: root.fs(19); color: "#555"
                            text: c.out ? root.t("Out of the race") : pr.lapText(c) } } } } }

    Item {
        id: board; anchors.top: strip.bottom; anchors.topMargin: 8; width: 858; height: PR.GH * pr.cell + 2 * pr.oy
        Canvas {
            id: cv; anchors.fill: parent; renderTarget: Canvas.Image
            onPaint: {
                var c = getContext("2d"), k = pr.cell, o = pr.ox, oy = pr.oy, t = pr.tk, i, j, p
                c.reset()
                c.fillStyle = "#ebebe6"; c.fillRect(0, 0, width, height)
                if (!t) return
                function path(pts) { c.beginPath(); for (var q = 0; q < pts.length; q++) { if (q === 0) c.moveTo(o + pts[q][0] * k, oy + pts[q][1] * k); else c.lineTo(o + pts[q][0] * k, oy + pts[q][1] * k) } }
                c.lineJoin = "round"; c.lineCap = "round"
                path(t.cl); c.closePath(); c.strokeStyle = "#111"; c.lineWidth = t.w * k + 4; c.stroke()
                c.strokeStyle = "white"; c.lineWidth = t.w * k - 2; c.stroke()
                c.strokeStyle = "#c3ccd8"; c.lineWidth = 1
                c.beginPath()
                for (i = 0; i <= PR.GW; i++) { c.moveTo(o + i * k, 0); c.lineTo(o + i * k, height) }
                for (j = 0; j <= PR.GH; j++) { c.moveTo(0, oy + j * k); c.lineTo(width, oy + j * k) }
                c.stroke()
                // the chequered finish line across the track at x = X0
                var row = 0
                for (var sy = t.Y0 - Math.ceil(t.hw); sy < t.Y0 + Math.ceil(t.hw); sy += 0.5, row++) {
                    if (Math.abs(sy + 0.25 - t.Y0) > t.hw) continue
                    for (i = 0; i < 2; i++) {
                        c.fillStyle = (i + row) % 2 === 0 ? "#111" : "white"
                        c.fillRect(o + (t.X0 - 0.5 + i / 2) * k, oy + sy * k, k / 2, k / 2)
                    }
                }
                if (!pr.rc) return
                c.lineWidth = 3
                for (i = 0; i < pr.rc.cars.length; i++) {
                    var cr = pr.rc.cars[i], col = pr.carCol[i]
                    c.strokeStyle = col; c.fillStyle = col
                    path(cr.trail); c.stroke()
                    for (p = 0; p < cr.trail.length; p++) { c.beginPath(); c.arc(o + cr.trail[p][0] * k, oy + cr.trail[p][1] * k, 3.5, 0, 2 * Math.PI); c.fill() }
                    c.strokeStyle = root.accent; c.lineWidth = 4
                    for (p = 0; p < cr.crashes.length; p++) {
                        var cx = o + cr.crashes[p][0] * k, cy = oy + cr.crashes[p][1] * k
                        c.beginPath(); c.moveTo(cx - 7, cy - 7); c.lineTo(cx + 7, cy + 7); c.moveTo(cx + 7, cy - 7); c.lineTo(cx - 7, cy + 7); c.stroke()
                    }
                    c.lineWidth = 3
                }
                function dashed(from, line, col2) {
                    c.setLineDash([5, 7]); c.strokeStyle = col2; c.lineWidth = 3
                    path([from].concat(line)); c.stroke(); c.setLineDash([])
                }
                if (pr.planOn) for (i = 0; i < pr.rc.cars.length; i++) {
                    var pl = pr.plans[i]
                    if (pl && pl.length && !pr.rc.cars[i].out && pr.rc.cars[i].fin < 0) dashed([pr.rc.cars[i].x, pr.rc.cars[i].y], pl, pr.carCol[i])
                }
                if (pr.hintMv) dashed([pr.car.x, pr.car.y], [[pr.hintMv.x, pr.hintMv.y]].concat(pr.hintPlan), root.amber)
            }
        }
        // the momentum point and the nine dots round it
        Rectangle { visible: pr.myTurn; x: pr.car ? pr.ox + (pr.car.x + pr.car.vx - 1.5) * pr.cell : 0; y: pr.car ? pr.oy + (pr.car.y + pr.car.vy - 1.5) * pr.cell : 0
                    width: 3 * pr.cell; height: 3 * pr.cell; color: "transparent"; border.width: 2; border.color: "#888" }
        Repeater { model: pr.myTurn && pr.dotsOn ? pr.cs : []
            Item { readonly property bool ok: modelData.st === "ok"
                x: pr.ox + modelData.x * pr.cell - 14; y: pr.oy + modelData.y * pr.cell - 14; width: 28; height: 28
                Rectangle { anchors.centerIn: parent; width: parent.ok ? 18 : 8; height: width; radius: width / 2
                            color: parent.ok ? pr.carCol[pr.rc.cur] : "white"; border.width: parent.ok ? 3 : 2; border.color: parent.ok ? "white" : "#aaa"
                            opacity: modelData.st === "taken" ? 0.4 : 1 }
                Rectangle { visible: pr.hintMv !== null && pr.hintMv.x === modelData.x && pr.hintMv.y === modelData.y
                            anchors.centerIn: parent; width: 34; height: 34; radius: 17; color: "transparent"; border.width: 4; border.color: root.amber }
                Rectangle { visible: pr.pendCrash !== null && pr.pendCrash.x === modelData.x && pr.pendCrash.y === modelData.y
                            anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: "transparent"; border.width: 4; border.color: root.accent } } }
        Repeater { model: pr.rc ? pr.rc.cars : []
            Rectangle { visible: !modelData.out; x: pr.ox + modelData.x * pr.cell - 12; y: pr.oy + modelData.y * pr.cell - 12; width: 24; height: 24; radius: 12
                color: pr.carCol[index]; border.width: pr.rc.cur === index && !pr.rc.over ? 4 : 2; border.color: pr.rc.cur === index && !pr.rc.over ? "#fff6c2" : "white"
                Text { anchors.centerIn: parent; text: index + 1; color: "white"; font.family: root.sans; font.pixelSize: root.fs(17); font.weight: Font.Bold } } }
        MouseArea { anchors.fill: parent; onClicked: (m) => pr.tap(m.x, m.y) }
    }
    Serif { id: recLine; anchors.top: board.bottom; anchors.topMargin: 6; x: 24; width: 810; font.pixelSize: root.fs(22); color: "#555"
            text: pr.tk ? (pr.tk.id === PR.RANDOM ? root.t("%1 · record: won %2, lost %3", pr.trackNames[pr.tk.id], pr.rec.w, pr.rec.l)
                          : pr.rec.best[pr.tk.id] ? root.t("%1 · best lap %2 turns · won %3, lost %4", pr.trackNames[pr.tk.id], pr.rec.best[pr.tk.id], pr.rec.w, pr.rec.l)
                          : root.t("%1 · no lap record yet · won %2, lost %3", pr.trackNames[pr.tk.id], pr.rec.w, pr.rec.l)) : "" }
    // the steering pad: the nine dots as nine big buttons, laid out like the dots (top row = up the page). Arrows are the change in speed.
    Grid { id: pad; anchors.top: recLine.bottom; anchors.topMargin: 6; columns: 3; spacing: 6
        Repeater { model: 9
            Rectangle { id: pb
                readonly property var m: pr.myTurn && pr.cs.length === 9 ? pr.cs[index] : null
                readonly property bool crash: m !== null && m.st === "crash"
                readonly property bool taken: m !== null && m.st === "taken"
                width: 282; height: 90; radius: 12; color: m !== null && m.st === "ok" ? "white" : "#f4f4f4"
                border.width: pr.hintMv !== null && m !== null && pr.hintMv.x === m.x && pr.hintMv.y === m.y ? 8 : pr.pendCrash !== null && m !== null && pr.pendCrash.x === m.x && pr.pendCrash.y === m.y ? 6 : 3
                border.color: border.width === 8 ? root.amber : border.width === 6 ? root.accent : m === null || taken ? "#bbb" : crash ? "#999" : "black"
                opacity: m === null || taken ? 0.4 : crash ? 0.65 : 1
                Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(index === 4 ? 56 : 48); color: pb.crash ? "#888" : "black"
                       text: ["\u2196", "\u2191", "\u2197", "\u2190", "\u00b7", "\u2192", "\u2199", "\u2193", "\u2198"][index] }
                MouseArea { anchors.fill: parent; enabled: pb.m !== null; onClicked: pr.choose(pb.m) } } } }
    Row { anchors.bottom: parent.bottom; spacing: 24; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: pr.hintOn ? 270 : 417; label: root.t("Options"); onClicked: { aiT.stop(); autoT.stop(); pr.autoMv = null; opts.show() } }
        Btn { width: 270; visible: pr.hintOn; label: root.t("Hint"); dim: !pr.myTurn; onClicked: pr.showHint() }
        NewBtn { width: pr.hintOn ? 270 : 417; busy: pr.rc !== null && !pr.rc.over && pr.rc.round > 0; filledWhen: pr.rc !== null && pr.rc.over; onConfirmed: pr.newRace() } }

    OptionsPanel {
        id: opts; y: hd.y + hd.height
        onClosed: if (pr.rc && !pr.rc.over) pr.next()         // the computer goes on, or a lone safe move is played now that the aid may be on
        SetChoice { label: root.t("TRACK"); path: "games.paperrace.track"; dflt: "oval"
            options: [["oval", root.t("Oval")], ["bean", root.t("Bean")], ["wedge", root.t("Wedge")], ["slot", root.t("Slot")], ["waist", root.t("Waist")]] }
        SetChoice { label: root.t("MORE TRACKS"); path: "games.paperrace.track"; dflt: "oval"; note: root.t("From the next game.")
            options: [["kite", root.t("Kite")], ["drop", root.t("Drop")], ["elbow", root.t("Elbow")], ["r", root.t("Random track")]] }
        SetChoice { label: root.t("OPPONENTS"); path: "games.paperrace.mode"; dflt: "cpu"; note: root.t("From the next game.")
            options: [["cpu", root.t("Computer cars")], ["hot", root.t("People, pass and play")]] }
        SetChoice { label: root.t("COMPUTER CARS"); path: "games.paperrace.opps"; dflt: 2; note: root.t("From the next game.")
            options: [[1, "1"], [2, "2"], [3, "3"]] }
        SetChoice { label: root.t("PEOPLE"); path: "games.paperrace.humans"; dflt: 2; note: root.t("From the next game.")
            options: [[2, "2"], [3, "3"], [4, "4"]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.paperrace.level"; dflt: "normal"
            options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.paperrace.speed"; dflt: 600
            options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetChoice { label: root.t("LAPS"); path: "games.paperrace.laps"; dflt: 2; note: root.t("From the next game.")
            options: [[1, "1"], [2, "2"], [3, "3"]] }
        SetChoice { label: root.t("WHEN A CAR CRASHES"); path: "games.paperrace.crash"; dflt: "restart"; note: root.t("From the next game.")
            options: [["restart", root.t("Restart, lose turns")], ["out", root.t("Out of the race")]] }
        SetChoice { label: root.t("TURNS LOST AFTER A CRASH"); path: "games.paperrace.penalty"; dflt: 2; note: root.t("From the next game.")
            options: [[1, "1"], [2, "2"], [3, "3"]] }
        SetToggle { label: root.t("PLAY MY ONLY SAFE MOVE AUTOMATICALLY"); path: "games.paperrace.auto"; dflt: true
                    note: root.t("Also crashes for you when every move crashes.") }
        SetToggle { label: root.t("WARN BEFORE A CRASHING MOVE"); path: "games.paperrace.warn"; dflt: true
                    note: root.t("A crashing dot needs a second tap.") }
        SetToggle { label: root.t("SHOW THE NINE TARGET DOTS"); path: "games.paperrace.dots"; dflt: true
                    note: root.t("Safe dots are bright, crashing ones are dim. Off: only the 3×3 square shows.") }
        SetToggle { label: root.t("SHOW THE COMPUTER'S PLANNED LINE"); path: "games.paperrace.plan"; dflt: false }
    }
}
