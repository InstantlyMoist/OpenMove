import QtQuick
import "MancalaAI.js" as G
import "GameSave.js" as GS
Item {
    id: mc
    property var g: G.newGame(variantSetting())      // the game state, see MancalaAI.js
    property int last: -1                            // house the last seed landed in
    property string msg: startMsg()
    property var rec: ({ kalah: [0, 0, 0], oware: [0, 0, 0], toguz: [0, 0, 0] })     // wins, losses, draws per variant
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintPit: -1
    property string hintText: ""
    property int sel: -1                             // house picked for the sowing preview
    property var srch: null                          // the search being thought out in slices
    property string kind: ""                         // "move" or "hint"
    readonly property bool kalah: g.v === "kalah"
    readonly property int n: g.n
    readonly property int first1: G.first(g, 1)
    readonly property var pv: sel >= 0 ? G.play(g, sel) : null
    readonly property var dl: pv && !pv.over ? pv.st : g     // the board after the previewed move
    readonly property var legalNow: g.turn === 0 && !g.over ? G.legal(g) : []
    readonly property bool wonByYou: g.over && G.result(g) > 0

    function variantSetting() { var v = root.setting("games.mancala.variant", "kalah"); return G.VARIANTS.indexOf(v) >= 0 ? v : "kalah" }
    function vname(v) { return v === "oware" ? root.t("Oware") : v === "toguz" ? root.t("Toguz Kumalak") : root.t("Kalah") }
    function startMsg() { return root.t("Your move — tap one of your houses") }
    function level() { return root.setting("games.mancala.level", "normal") }
    function clearHint() { hintPit = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (g.over || g.turn !== 0 || srch) return
        if (hintPit >= 0) { hintT.restart(); return }
        start("hint")
    }
    Timer { id: hintT; interval: 8000; onTriggered: mc.clearHint() }
    onGChanged: { clearHint(); sel = -1 }
    function cancel() { srch = null; ai.stop(); auto.stop() }
    function start(k) { kind = k; srch = G.newSearch(g, k === "hint" ? G.HINT : G.LEVELS[G.LEVELS[level()] ? level() : "normal"]) }
    Timer { id: think; interval: 10; repeat: true; running: mc.srch !== null && !opts.shown
        onTriggered: if (G.stepSearch(mc.srch, 30)) mc.thought() }
    function thought() {
        var s = srch, k = kind; srch = null
        var pit = G.searchMove(s)
        if (k === "hint") {
            var h = G.hintFor(g, pit)
            hintPit = pit; hints++
            hintText = root.t("Hint: sow house %1. %2", pit + 1, root.t(h.why, h.n)); hintT.restart()
        } else if (!g.over && g.turn === 1) play(pit)
    }

    // the next thing that happens by itself: the tablet's move, or the only move you have
    function next() {
        if (g.over || opts.shown) return
        if (g.turn === 1) { ai.interval = Math.max(10, Number(root.setting("games.mancala.speed", 600))); ai.restart() }
        else if (root.setting("games.mancala.autoOnly", true) && G.legal(g).length === 1) auto.restart()
    }
    Timer { id: ai; onTriggered: if (!mc.g.over && mc.g.turn === 1 && !opts.shown) mc.start("move") }
    Timer { id: auto; interval: 400; onTriggered: { var m = G.legal(mc.g); if (!mc.g.over && mc.g.turn === 0 && !opts.shown && m.length === 1) mc.play(m[0]) } }
    function resume() {
        cancel()
        if (last < 0 && variantSetting() !== g.v) reset()      // nothing played yet: the new variant starts at once
        else next()
    }

    function save() {
        sys.writeData("mancala", JSON.stringify({ rec: rec }))
        sys.writeData("mancala_game", g.over ? "" : JSON.stringify({ v: g.v, b: g.b, sc: g.sc, tz: g.tz, turn: g.turn, quiet: g.quiet, hist: g.hist, last: last, hints: hints }))
    }
    function reset() {
        cancel(); g = G.newGame(variantSetting()); last = -1; hints = 0; clearHint()
        msg = startMsg(); save(); next()
    }
    function play(pit) {
        cancel()
        var who = g.turn, old = g, r = G.play(g, pit), h = pit - G.first(old, who) + 1, you = who === 0
        g = r.st; last = r.last
        if (g.over) {
            var m = G.score(g, 0), o = G.score(g, 1), z = { kalah: rec.kalah, oware: rec.oware, toguz: rec.toguz }, a = z[g.v].slice()
            a[m > o ? 0 : o > m ? 1 : 2]++
            z[g.v] = a; rec = z
            msg = m > o ? (g.why === "quiet" ? root.t("You win %1 – %2. The game ended after 100 moves in a row without a capture.", m, o)
                         : g.why === "repeat" ? root.t("You win %1 – %2. The game ended because the same position came up a third time.", m, o)
                         : root.t("You win %1 – %2", m, o))
                : o > m ? (g.why === "quiet" ? root.t("Tablet wins %1 – %2. The game ended after 100 moves in a row without a capture.", o, m)
                         : g.why === "repeat" ? root.t("Tablet wins %1 – %2. The game ended because the same position came up a third time.", o, m)
                         : root.t("Tablet wins %1 – %2", o, m))
                : (g.why === "quiet" ? root.t("Draw %1 – %2. The game ended after 100 moves in a row without a capture.", m, o)
                         : g.why === "repeat" ? root.t("Draw %1 – %2. The game ended because the same position came up a third time.", m, o)
                         : root.t("Draw %1 – %2", m, o))
        } else if (r.grand) msg = you ? root.t("You sowed house %1: a grand slam, so nothing was captured.", h) : root.t("Tablet sowed house %1: a grand slam, so nothing was captured.", h)
        else if (r.tuz) msg = you ? root.t("You sowed house %1 and made a tuzdyk.", h) : root.t("Tablet sowed house %1 and made a tuzdyk.", h)
        else if (r.extra) msg = you ? root.t("You sowed house %1 and go again.", h) : root.t("Tablet sowed house %1 and goes again.", h)
        else if (g.v === "oware" && !you && G.seeds(g, 1) === 0)
            msg = r.cap ? root.t("Tablet sowed house %1 and captured %2. You must give it seeds.", h, r.cap) : root.t("Tablet sowed house %1. You must give it seeds.", h)
        else if (r.cap) msg = you ? root.t("You sowed house %1 and captured %2.", h, r.cap) : root.t("Tablet sowed house %1 and captured %2.", h, r.cap)
        else msg = you ? root.t("You sowed house %1.", h) : root.t("Tablet sowed house %1.", h)
        save(); next()
    }
    function tap(p) {
        if (g.over || g.turn !== 0 || p >= G.first(g, 1) || !g.b[p]) return
        if (legalNow.indexOf(p) < 0) { sel = -1; msg = root.t("You must give the tablet seeds: pick a house that reaches its side"); return }
        if (root.setting("games.mancala.preview", true) && sel !== p) { sel = p; return }
        play(p)
    }
    readonly property string selText: {
        if (!pv) return ""
        var h = sel + 1
        if (pv.grand) return root.t("Sow house %1: a grand slam, so nothing is captured. Tap it again to play.", h)
        if (pv.tuz) return root.t("Sow house %1: makes a tuzdyk. Tap it again to play.", h)
        if (pv.cap) return root.t("Sow house %1: captures %2. Tap it again to play.", h, pv.cap)
        if (pv.extra) return root.t("Sow house %1: you go again. Tap it again to play.", h)
        return root.t("Sow house %1. Tap it again to play.", h)
    }
    readonly property string status: hintText ? hintText : srch && kind === "hint" ? root.t("Thinking…") : srch ? root.t("Tablet is thinking…") : selText ? selText : msg
    function noteText() {
        var r = rec[g.v]
        if (hints > 0 && wonByYou) return hints === 1 ? root.t("W %1 · L %2 · D %3 · 1 HINT", r[0], r[1], r[2]) : root.t("W %1 · L %2 · D %3 · %4 HINTS", r[0], r[1], r[2], hints)
        return root.t("W %1 · L %2 · D %3", r[0], r[1], r[2])
    }
    function recOk(r) { return r && GS.isArr(r, 3) && GS.isInt(r[0], 0, 1e9) && GS.isInt(r[1], 0, 1e9) && GS.isInt(r[2], 0, 1e9) }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        var d = GS.parse(sys.readData("mancala"), function (o) { return o.rec && typeof o.rec === "object" })
        if (d) {
            var z = { kalah: rec.kalah, oware: rec.oware, toguz: rec.toguz }
            if (recOk(d.rec)) z.kalah = d.rec                              // a record kept before the variants existed
            for (var i = 0; i < G.VARIANTS.length; i++) if (recOk(d.rec[G.VARIANTS[i]])) z[G.VARIANTS[i]] = d.rec[G.VARIANTS[i]]
            rec = z
        }
        var o = GS.parse(sys.readData("mancala_game"), G.valid)
        if (!o && d && d.game && typeof d.game === "object" && GS.isArr(d.game.b, 14))        // the Kalah game kept inside "mancala" before the variants
            o = GS.parse(JSON.stringify({ v: "kalah", b: d.game.b, turn: d.game.turn, last: d.game.last, hints: d.game.hints }), G.valid)
        if (d && GS.isInt(d.level, 0, 2) && root.setting("games.mancala.level", "") === "") root.setSetting("games.mancala.level", ["easy", "normal", "hard"][d.level])
        if (o) { g = G.restore(o); last = GS.isInt(o.last, -1, 17) ? o.last : -1; hints = GS.isInt(o.hints, 0, 1e6) ? o.hints : 0; msg = startMsg(); next() }
    }

    AppHeader { id: hd; title: root.t("Mancala"); note: mc.noteText() }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            height: 100; verticalAlignment: Text.AlignVCenter
            color: mc.g.over ? (G.result(mc.g) > 0 ? root.green : G.result(mc.g) < 0 ? root.accent : "black") : "black"; text: mc.status }
    Caps { id: c1; anchors.top: st.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; text: mc.g.v === "oware" ? root.t("OWARE · TABLET") : mc.g.v === "toguz" ? root.t("TOGUZ KUMALAK · TABLET") : root.t("KALAH · TABLET") }
    Item {
        id: board; anchors.top: c1.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 858; height: mc.kalah ? 520 : 560
        Rectangle { anchors.fill: parent; radius: 40; color: "#fbf3e2"; border.width: 3; border.color: "black" }
        // Kalah stores
        Repeater { model: mc.kalah ? 2 : 0
            Rectangle { readonly property int si: index    // 0 = yours (right), 1 = tablet (left)
                x: si === 0 ? 858 - 24 - 112 : 24; y: 24; width: 112; height: 472; radius: 56
                color: si === 0 ? "#cfe0f7" : "#f7d0d2"; border.width: 4; border.color: "black"
                Text { anchors.centerIn: parent; text: mc.g.b[si === 0 ? 6 : 13]; font.family: root.serif; font.pixelSize: root.fs(72); font.weight: Font.DemiBold; color: "black" }
                Text { visible: mc.pv && mc.dl.b[si === 0 ? 6 : 13] !== mc.g.b[si === 0 ? 6 : 13]; anchors.horizontalCenter: parent.horizontalCenter; y: 280
                       text: "+" + (mc.dl.b[si === 0 ? 6 : 13] - mc.g.b[si === 0 ? 6 : 13]); font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold; color: root.blue }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 360; text: si === 0 ? root.t("YOU") : root.t("TABLET"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" } } }
        // Oware and Toguz tallies, between the rows
        Repeater { model: mc.kalah ? 0 : 2
            Rectangle { readonly property int si: index    // 0 = yours (right), 1 = tablet (left)
                readonly property int gain: mc.dl.sc[si === 0 ? 0 : 1] - mc.g.sc[si === 0 ? 0 : 1]
                x: si === 0 ? 858 - 24 - 340 : 24; y: 245; width: 340; height: 70; radius: 35
                color: si === 0 ? "#cfe0f7" : "#f7d0d2"; border.width: 4; border.color: "black"
                Text { x: 28; anchors.verticalCenter: parent.verticalCenter; text: si === 0 ? root.t("YOU") : root.t("TABLET"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
                Text { anchors.centerIn: parent; text: mc.g.sc[si === 0 ? 0 : 1]; font.family: root.serif; font.pixelSize: root.fs(48); font.weight: Font.DemiBold; color: "black" }
                Text { visible: parent.gain > 0; anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter
                       text: "+" + parent.gain; font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Bold; color: root.blue } } }
        // houses: two rows
        Repeater { model: 2 * mc.n
            Rectangle {
                readonly property bool mine: index < mc.n
                readonly property int col: mine ? index : index - mc.n
                readonly property int pit: mine ? col : mc.first1 + mc.n - 1 - col     // top row, left-to-right = last..first of side 1
                readonly property int cnt: mc.g.b[pit] || 0
                readonly property int step: mc.kalah ? 90 : Math.floor(800 / mc.n)
                readonly property int tzOwner: mc.g.tz[0] === pit ? 0 : mc.g.tz[1] === pit ? 1 : -1
                readonly property int dlt: mc.dl.b[pit] - cnt
                readonly property bool ok: mine && mc.legalNow.indexOf(pit) >= 0
                x: Math.round((858 - mc.n * step + 6) / 2) + col * step; y: mc.kalah ? (mine ? 280 : 40) : (mine ? 330 : 30); width: step - 6; height: 200; radius: Math.min(42, width / 2)
                color: mc.sel === pit ? "#e3effc" : tzOwner === 0 ? "#cfe0f7" : tzOwner === 1 ? "#f7d0d2" : mc.last === pit ? "#fbe8bf" : "white"
                border.width: mc.hintPit === pit ? 12 : mc.sel === pit ? 12 : ok ? 6 : 3
                border.color: mc.hintPit === pit ? root.accent : mc.sel === pit ? root.blue : mine ? root.blue : "#999"
                Flow { visible: parent.tzOwner < 0; width: parent.width - 24; x: 12; y: 14; spacing: 6
                    Repeater { model: Math.min(parent.parent.cnt, 8)
                        Rectangle { width: 12; height: 12; radius: 6; color: "#555" } } }
                Text { anchors.centerIn: parent; text: parent.tzOwner >= 0 ? "★" : parent.cnt; font.family: root.serif; font.pixelSize: root.fs(mc.n > 6 ? 54 : 64); font.weight: Font.DemiBold
                       color: parent.tzOwner >= 0 ? "black" : parent.cnt ? "black" : "#bbb" }
                Text { visible: parent.dlt !== 0 && parent.tzOwner < 0; anchors.horizontalCenter: parent.horizontalCenter; y: 130
                       text: parent.dlt > 0 ? "+" + parent.dlt : "−" + (-parent.dlt); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; color: parent.dlt > 0 ? root.blue : root.accent }
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                       text: parent.pit - mc.first1 * (parent.mine ? 0 : 1) + 1; font.family: root.sans; font.pixelSize: root.fs(20); color: "#888" }
                MouseArea { anchors.fill: parent; onClicked: mc.tap(parent.pit) } } }
    }
    Caps { id: c2; anchors.top: board.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
           text: root.t("YOU — TAP A HOUSE") }
    Serif { anchors.top: c2.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(28); color: "#777"
            text: mc.g.v === "oware" && mc.g.quiet >= 80 && !mc.g.over ? root.t("%1 moves without a capture; at 100 the game ends.", mc.g.quiet)
                : mc.kalah ? root.t("Seeds run anticlockwise · your store is on the right")
                : mc.g.v === "oware" ? root.t("Seeds run anticlockwise · captures go to your tally")
                : root.t("Stones run anticlockwise · ★ is a tuzdyk: stones landing there go to its owner") }
    Row { anchors.bottom: parent.bottom; spacing: 24; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: mc.hintOn ? 270 : 417; label: root.t("Options"); onClicked: opts.show() }
        Btn { width: 270; visible: mc.hintOn; label: root.t("Hint"); dim: mc.g.over || mc.g.turn !== 0; onClicked: mc.showHint() }
        Btn { width: mc.hintOn ? 270 : 417; label: root.t("New game"); filled: mc.g.over; onClicked: mc.reset() } }

    OptionsPanel {
        id: opts; y: hd.y + hd.height; onClosed: mc.resume()
        SetChoice { label: root.t("GAME"); path: "games.mancala.variant"; dflt: "kalah"; note: root.t("From the next game.")
                    options: [["kalah", root.t("Kalah")], ["oware", root.t("Oware")], ["toguz", root.t("Toguz Kumalak")]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.mancala.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.mancala.speed"; dflt: 600; note: root.t("How long the tablet waits before it moves.")
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetToggle { label: root.t("AUTO-PLAY THE ONLY MOVE"); path: "games.mancala.autoOnly"; dflt: true; note: root.t("When just one house can be sown, it is sown for you.") }
        SetToggle { label: root.t("PREVIEW THE SOWING"); path: "games.mancala.preview"; dflt: true; note: root.t("The first tap on a house shows what sowing it does; tap it again to play.") }
    }
}
