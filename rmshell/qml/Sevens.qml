import QtQuick
import "Sevens.js" as S
import "GameSave.js" as GS
Item {
    id: sv
    property var g: S.newMatch(cfgNow(), Math.random)
    property var rec: ({ w: 0, l: 0 })         // matches won / lost
    property string flash: ""                  // a short remark after a wrong tap
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int level: { var i = ["easy", "normal", "hard"].indexOf(root.setting("games.sevens.level", "normal")); return i < 0 ? 1 : i }
    readonly property bool autoPlay: root.setting("games.sevens.autoPlay", true) !== false
    readonly property bool autoPass: root.setting("games.sevens.autoPass", true) !== false
    readonly property bool highlight: root.setting("games.sevens.highlight", true) !== false
    readonly property int pauseMs: root.setting("games.sevens.speed", 600)    // 0 = the computer plays instantly
    readonly property var myLegal: g.phase === "play" && g.turn === 0 ? S.legal(g, 0) : []
    readonly property var winners: g.phase === "over" ? S.matchWinners(g) : []
    property int hintCard: -1
    property string hintText: ""
    readonly property var rankNames: ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
    function nm(id) { return rankNames[S.rank(id)] + ["♠", "♥", "♦", "♣"][S.suit(id)] }
    function who(p) { return p === 0 ? root.t("You") : [root.t("Ada"), root.t("Bram"), root.t("Cees"), root.t("Dirk")][p - 1] }
    function cfgNow() {
        return { opp: root.setting("games.sevens.opp", 3), rounds: root.setting("games.sevens.rounds", 3), start: root.setting("games.sevens.start", "d"),
                 penalty: root.setting("games.sevens.penalty", 0), scoring: root.setting("games.sevens.scoring", "cards") }
    }

    // ── saving ──────────────────────────────────────────────────────────────
    function save() { sys.writeData("sevens_game", JSON.stringify({ rec: rec, game: g.phase === "over" ? null : g })) }
    Component.onCompleted: {
        var o = GS.parse(sys.readData("sevens_game"), function(o) {
            return o.rec && typeof o.rec.w === "number" && typeof o.rec.l === "number" && (o.game === null || S.valid(o.game)) })
        if (o) { rec = { w: o.rec.w, l: o.rec.l }; if (o.game) g = o.game }
        if (root.page.indexOf("#hint") > 0) hintDemo.start()
        run()
    }
    // screenshot hook: show the hint once the game is up
    Timer { id: hintDemo; interval: 1500; onTriggered: sv.showHint() }

    function newMatch() { tick.stop(); clearHint(); flash = ""; g = S.newMatch(cfgNow(), Math.random); save(); run() }
    function nextRound() { act(function(n) { S.nextRound(n) }); run() }
    // Every change of the game goes through here: the game is copied, changed, stored and saved.
    function act(change) {
        var n = S.clone(g), was = n.phase
        change(n)
        g = n; flash = ""; clearHint()
        if (was === "play" && n.phase === "over") { var me = S.matchWinners(n).indexOf(0) >= 0; rec = { w: rec.w + (me ? 1 : 0), l: rec.l + (me ? 0 : 1) } }
        save()
    }
    function playCard(p, id) { act(function(n) { S.play(n, p, id) }) }
    function passTurn(p) { act(function(n) { S.pass(n, p) }) }

    // ── the computer and the automatic moves ────────────────────────────────
    // what happens next without you: "bot" (a computer move), "pass", "play" (your only card) or "" (wait for you)
    function pending() {
        if (g.phase !== "play") return ""
        if (g.turn !== 0) return "bot"
        if (!myLegal.length) return autoPass ? "pass" : ""
        return myLegal.length === 1 && autoPlay ? "play" : ""
    }
    function stepAuto() {
        var k = pending(), p = g.turn
        if (k === "bot") { if (S.legal(g, p).length) playCard(p, S.choose(g, p, level)); else passTurn(p) }
        else if (k === "pass") passTurn(0)
        else if (k === "play") playCard(0, myLegal[0])
        return k !== ""
    }
    // With a pause the next step waits on the timer (so you can follow it); otherwise all of them happen now.
    function run() {
        if (opts.shown || pending() === "") return
        if (pauseMs > 0) tick.restart()
        else { var guard = 0; while (guard++ < 500 && stepAuto()) { } }
    }
    Timer { id: tick; interval: Math.max(sv.pauseMs, 1); onTriggered: { if (opts.shown) return; sv.stepAuto(); sv.run() } }

    // ── hint ────────────────────────────────────────────────────────────────
    function clearHint() { hintCard = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (g.phase !== "play" || g.turn !== 0) return
        var r = S.hint(g, 0)
        hintCard = r.id
        hintText = r.why === "pass" ? root.t("You have no playable card: pass.")
                 : r.why === "start" ? root.t("Play the %1 to open the game.", nm(r.id))
                 : r.why === "only" ? root.t("Play the %1: it is your only move.", nm(r.id))
                 : r.why === "chain" ? root.t("Play the %1: it frees your next card in that suit.", nm(r.id))
                 : root.t("Play the %1: it frees the fewest cards for the others.", nm(r.id))
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: sv.clearHint() }

    // ── text ────────────────────────────────────────────────────────────────
    readonly property string logText: {
        var l = g.last
        if (!l) return ""
        if (l.id < 0) return l.p === 0 ? (g.cfg.penalty > 0 ? root.t("You passed and paid into the pot.") : root.t("You passed.")) : (g.cfg.penalty > 0 ? root.t("%1 passed and paid into the pot.", who(l.p)) : root.t("%1 passed.", who(l.p)))
        return l.p === 0 ? root.t("You played the %1.", nm(l.id)) : root.t("%1 played the %2.", who(l.p), nm(l.id))
    }
    readonly property string promptText: {
        if (flash !== "") return flash
        if (g.phase !== "play") return ""
        if (g.turn !== 0) return root.t("%1 is playing…", who(g.turn))
        if (g.first) return root.t("You hold the %1: play it to start.", nm(S.startId(g.cfg)))
        return myLegal.length ? root.t("Your turn: play a card.") : root.t("You can't play: pass.")
    }
    function roundTitle() {
        var w = g.res ? g.res.winner : 0
        return w === 0 ? root.t("You went out first!") : root.t("%1 went out first.", who(w))
    }
    function matchTitle() {
        if (winners.indexOf(0) >= 0) return winners.length > 1 ? root.t("You share the win.") : root.t("You win the match!")
        return root.t("%1 wins the match.", who(winners[0]))
    }
    function scoreLine(p) {
        var left = g.res.left[p]
        return g.cfg.scoring === "chips" ? root.t("%1: %2 left · chips %3", who(p), left, g.chips[p]) : root.t("%1: %2 left · total %3", who(p), left, g.pts[p])
    }

    AppHeader { id: hd; title: root.t("Sevens"); note: root.t("W %1 · L %2", sv.rec.w, sv.rec.l) }

    // the computer players
    Repeater { model: sv.g.cfg.opp
        Rectangle { readonly property int botNo: index + 1
            readonly property real bw: (858 - 12 * (sv.g.cfg.opp - 1)) / sv.g.cfg.opp
            x: index * (bw + 12); y: 134; width: bw; height: 98; radius: 10
            color: "white"; border.color: sv.g.phase === "play" && sv.g.turn === botNo ? "black" : "#bbb"; border.width: sv.g.phase === "play" && sv.g.turn === botNo ? 5 : 3
            Caps { x: 12; y: 8; font.pixelSize: root.fs(18); color: "#777"; text: ["ADA", "BRAM", "CEES", "DIRK"][parent.botNo - 1] }
            Serif { x: 12; y: 30; font.pixelSize: root.fs(28); text: root.t("Cards: %1", sv.g.hands[parent.botNo].length) }
            Serif { x: 12; y: 64; width: parent.width - 24; elide: Text.ElideRight; font.pixelSize: root.fs(20); color: "#666"
                    text: sv.g.cfg.scoring === "chips" || sv.g.cfg.penalty > 0 ? root.t("Points %1 · chips %2", sv.g.pts[parent.botNo], sv.g.chips[parent.botNo]) : root.t("Points %1", sv.g.pts[parent.botNo]) } } }

    Serif { x: 24; y: 244; width: 810; height: 36; elide: Text.ElideRight; font.pixelSize: root.fs(26); color: "#555"; text: sv.logText }
    Serif { x: 24; y: 282; width: 810; height: 40; elide: Text.ElideRight; font.pixelSize: root.fs(30); font.weight: Font.DemiBold
            color: sv.hintText !== "" || sv.flash !== "" ? root.accent : "black"; text: sv.hintText !== "" ? sv.hintText : sv.promptText }

    // the table: one row per suit, A on the left to K on the right, built outwards from the 7s
    Repeater { model: 4
        Item { readonly property int suitNo: index
            y: 336 + index * 92; width: 858; height: 84
            Repeater { model: 13
                Item { readonly property int rk: index + 1
                    readonly property var row: sv.g.rows[parent.suitNo]
                    readonly property bool placed: row !== null && rk >= row[0] && rk <= row[1]
                    x: index * 65.8; width: 60; height: 84
                    Rectangle { visible: !parent.placed; anchors.fill: parent; radius: 7; color: "transparent"; border.width: 2; border.color: "#ccc"
                        Serif { anchors.centerIn: parent; font.pixelSize: root.fs(22); color: "#bbb"; text: sv.rankNames[parent.parent.rk] } }
                    Card { visible: parent.placed; rank: parent.rk; suit: parent.parent.suitNo; s: 0.5 } } } } }

    // end of a round or of the match
    Rectangle { x: 0; y: 240; width: 858; height: 470; radius: 14; visible: sv.g.phase !== "play"; color: "white"; border.width: 3; border.color: "black"
        Column { x: 24; y: 18; width: 762; spacing: 8
            Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                    color: sv.g.phase === "over" ? (sv.winners.indexOf(0) >= 0 ? root.green : root.accent) : (sv.g.res && sv.g.res.winner === 0 ? root.green : "black")
                    text: sv.g.phase === "over" ? sv.matchTitle() : sv.roundTitle() }
            Serif { width: parent.width; font.pixelSize: root.fs(26); color: "#555"; text: root.t("Round %1 of %2", sv.g.round, sv.g.cfg.rounds) }
            Repeater { model: sv.g.phase !== "play" && sv.g.res ? sv.g.hands.length : 0
                Serif { width: 762; font.pixelSize: root.fs(28); text: sv.scoreLine(index) } }
            Serif { visible: sv.g.phase !== "play" && sv.g.res !== null && sv.g.res.pot > 0; width: parent.width; font.pixelSize: root.fs(26); color: root.blue
                    text: sv.g.res && sv.g.res.winner === 0 ? root.t("You take the pot (%1).", sv.g.res.pot) : root.t("%1 takes the pot (%2).", sv.who(sv.g.res ? sv.g.res.winner : 0), sv.g.res ? sv.g.res.pot : 0) } } }

    // your hand
    Caps { x: 24; y: 724; font.pixelSize: root.fs(18); color: "#777"; text: root.t("YOUR HAND (%1)", sv.g.hands[0].length) }
    Repeater { model: sv.g.hands[0].length
        Item { readonly property int cid: sv.g.hands[0][index]
            readonly property bool ok: sv.myLegal.indexOf(cid) >= 0
            x: 24 + (index % 9) * 92; y: 756 + Math.floor(index / 9) * 140; width: 89; height: 125
            Card { rank: S.rank(parent.cid); suit: S.suit(parent.cid); s: 0.74
                   Rectangle { visible: sv.highlight && parent.parent.ok; anchors.fill: parent; radius: 10; color: "transparent"; border.width: 6; border.color: root.green }
                   Rectangle { visible: sv.hintCard === parent.parent.cid; anchors.fill: parent; anchors.margins: -6; radius: 14; color: "transparent"; border.width: 6; border.color: "black" } }
            MouseArea { anchors.fill: parent
                        onClicked: { if (tick.running || sv.g.phase !== "play" || sv.g.turn !== 0) return
                                     if (parent.ok) { sv.playCard(0, parent.cid); sv.run() }
                                     else sv.flash = sv.g.first ? root.t("You must open with the %1.", sv.nm(S.startId(sv.g.cfg))) : root.t("The %1 can't be played yet.", sv.nm(parent.cid)) } } } }

    // buttons
    Btn { x: 24; y: 1060; width: 810; filled: sv.g.phase === "play" && sv.g.turn === 0 && sv.myLegal.length === 0
          visible: sv.g.phase === "play"; dim: sv.g.turn !== 0 || sv.myLegal.length > 0
          label: sv.g.cfg.penalty > 0 ? root.t("Pass (pay a chip)") : root.t("Pass")
          onClicked: { if (!tick.running && sv.g.turn === 0 && sv.myLegal.length === 0) { sv.passTurn(0); sv.run() } } }
    Btn { x: 24; y: 1060; width: 810; visible: sv.g.phase === "round"; label: root.t("Next round"); filled: true; onClicked: sv.nextRound() }
    Btn { x: 24; y: 1060; width: 810; visible: sv.g.phase === "over"; label: root.t("New match"); filled: true; onClicked: sv.newMatch() }
    Row { x: 24; y: 1180; spacing: 12
        Btn { width: 262; label: root.t("Options"); onClicked: { tick.stop(); opts.show() } }
        Btn { width: 262; visible: sv.hintsOn; label: root.t("Hint"); dim: sv.g.phase !== "play" || sv.g.turn !== 0; onClicked: sv.showHint() }
        NewBtn { width: sv.hintsOn ? 262 : 537; caption: root.t("New match"); busy: sv.g.phase !== "over" && (sv.g.round > 1 || sv.g.last !== null); filledWhen: sv.g.phase === "over"; onConfirmed: sv.newMatch() } }
    Column { x: 24; y: 1296; width: 810
        Serif { width: 810; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#555"
                text: sv.g.cfg.penalty > 0 ? root.t("Round %1 of %2 · pot %3", sv.g.round, sv.g.cfg.rounds, sv.g.pot) : root.t("Round %1 of %2", sv.g.round, sv.g.cfg.rounds) }
        Serif { width: 810; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#555"; text: root.t("Matches: %1 won, %2 lost", sv.rec.w, sv.rec.l) } }

    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: sv.run()
        SetChoice { label: root.t("COMPUTER PLAYERS"); path: "games.sevens.opp"; dflt: 3; note: root.t("From the next game.")
            options: [[2, "2"], [3, "3"], [4, "4"]] }
        SetChoice { label: root.t("ROUNDS"); path: "games.sevens.rounds"; dflt: 3; note: root.t("From the next game.")
            options: [[1, "1"], [3, "3"], [5, "5"], [10, "10"]] }
        SetChoice { label: root.t("STARTING SEVEN"); path: "games.sevens.start"; dflt: "d"; note: root.t("From the next game.")
            options: [["d", root.t("7 of ♦")], ["h", root.t("7 of ♥")]] }
        SetChoice { label: root.t("PASS PENALTY"); path: "games.sevens.penalty"; dflt: 0; note: root.t("From the next game.")
            options: [[0, root.t("None")], [1, root.t("1 chip to the pot")]] }
        SetChoice { label: root.t("SCORING"); path: "games.sevens.scoring"; dflt: "cards"; note: root.t("From the next game.")
            options: [["cards", root.t("Cards left")], ["chips", root.t("Chips")]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.sevens.level"; dflt: "normal"
            options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.sevens.speed"; dflt: 600
            options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetToggle { label: root.t("PLAY MY ONLY LEGAL CARD AUTOMATICALLY"); path: "games.sevens.autoPlay"; dflt: true }
        SetToggle { label: root.t("PASS AUTOMATICALLY WHEN I CAN'T PLAY"); path: "games.sevens.autoPass"; dflt: true }
        SetToggle { label: root.t("HIGHLIGHT THE CARDS I CAN PLAY"); path: "games.sevens.highlight"; dflt: true }
    }
}
