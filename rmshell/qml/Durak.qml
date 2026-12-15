import QtQuick
import "Durak.js" as D
import "GameSave.js" as GS
Item {
    id: dk
    property var g: D.newGame(cfgNow(), Math.random)
    property var rec: ({ w: 0, l: 0, d: 0 })   // games won / lost (you were the durak) / drawn
    property int sel: -1                       // your selected card (to beat with, or to pass on)
    property string flash: ""                  // a short remark after a wrong tap
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int level: { var i = ["easy", "normal", "hard"].indexOf(root.setting("games.durak.level", "normal")); return i < 0 ? 1 : i }
    readonly property bool autoSort: root.setting("games.durak.autoSort", true) !== false
    readonly property bool autoEnd: root.setting("games.durak.autoEnd", true) !== false
    readonly property bool autoTake: root.setting("games.durak.autoTake", false) === true
    readonly property bool highlight: root.setting("games.durak.highlight", true) !== false
    readonly property int pauseMs: root.setting("games.durak.speed", 600)     // 0 = the computer plays instantly
    readonly property var suitNames: ["♠", "♥", "♦", "♣"]
    readonly property var rankNames: ["", "", "", "", "", "", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
    function nm(id) { return rankNames[D.rank(id)] + suitNames[D.suit(id)] }
    function who(p) { return p === 0 ? root.t("You") : g.cfg.opp === 1 ? root.t("Tablet") : [root.t("Ada"), root.t("Bram"), root.t("Cees")][p - 1] }
    function whoCaps(p) { return g.cfg.opp === 1 ? root.t("TABLET") : ["ADA", "BRAM", "CEES"][p - 1] }
    function cfgNow() { return { opp: root.setting("games.durak.opp", 1), variant: root.setting("games.durak.variant", "throw") } }
    // card component rank: 1 = ace, 11-13 = J Q K
    function cardRank(id) { return D.rank(id) === 14 ? 1 : D.rank(id) }

    readonly property bool mine: g.phase !== "over" && g.turn === 0
    readonly property var openSlots: g.table.map(function(x, i) { return x.d < 0 ? i : -1 }).filter(function(i) { return i >= 0 })
    readonly property var passOn: mine && g.phase === "defend" ? D.transfers(g) : []
    readonly property var hand: autoSort ? D.sorted(g, g.hands[0]) : g.hands[0]
    // the cards you may use right now
    readonly property var usable: {
        if (!mine) return []
        if (g.phase !== "defend") return D.adds(g, 0)
        var u = passOn.slice()
        openSlots.forEach(function(i) { D.beaters(g, i).forEach(function(c) { if (u.indexOf(c) < 0) u.push(c) }) })
        return u
    }
    readonly property var targets: sel >= 0 && g.phase === "defend" ? openSlots.filter(function(i) { return D.beaters(g, i).indexOf(sel) >= 0 }) : []
    property int hintCard: -1
    property int hintSlot: -1
    property string hintBtn: ""                // "take" | "done" | "pass"
    property string hintText: ""

    // ── saving ──────────────────────────────────────────────────────────────
    function save() { sys.writeData("durak_game", JSON.stringify({ rec: rec, game: g.phase === "over" ? null : g })) }
    Component.onCompleted: {
        var o = GS.parse(sys.readData("durak_game"), function(o) {
            return o.rec && typeof o.rec.w === "number" && typeof o.rec.l === "number" && typeof o.rec.d === "number" && (o.game === null || D.valid(o.game)) })
        if (o) { rec = { w: o.rec.w, l: o.rec.l, d: o.rec.d }; if (o.game) g = o.game }
        if (root.page.indexOf("#hint") > 0) hintDemo.start()
        run()
    }
    // screenshot hook: show the hint once the game is up
    Timer { id: hintDemo; interval: 1500; onTriggered: dk.showHint() }

    function newGame() { tick.stop(); clearHint(); sel = -1; flash = ""; g = D.newGame(cfgNow(), Math.random); save(); run() }
    // Every change of the game goes through here: the game is copied, changed, stored and saved.
    function act(action) {
        var n = D.clone(g), was = n.phase
        D.apply(n, action, autoEnd)
        g = n; sel = -1; flash = ""; clearHint()
        if (was !== "over" && n.phase === "over") rec = { w: rec.w + (n.loser > 0 ? 1 : 0), l: rec.l + (n.loser === 0 ? 1 : 0), d: rec.d + (n.loser < 0 ? 1 : 0) }
        save()
    }

    // ── the computer and the automatic moves ────────────────────────────────
    // what happens next without you: "bot" (a computer move), "take" (nothing of yours beats) or "" (wait for you)
    function pending() {
        if (g.phase === "over") return ""
        if (g.turn !== 0) return "bot"
        return autoTake && g.phase === "defend" && !usable.length ? "take" : ""
    }
    function stepAuto() {
        var k = pending()
        if (k === "bot") act(D.aiAction(g, level, Math.random, { rounds: 12, ms: 700 }))
        else if (k === "take") act({ t: "take" })
        return k !== ""
    }
    // With a pause the next step waits on the timer (so you can follow it); otherwise all of them happen now.
    function run() {
        if (opts.shown || pending() === "") return
        if (pauseMs > 0) tick.restart()
        else { var guard = 0; while (guard++ < 500 && stepAuto()) { } }
    }
    Timer { id: tick; interval: Math.max(dk.pauseMs, 1); onTriggered: { if (opts.shown) return; dk.stepAuto(); dk.run() } }

    // ── your moves ──────────────────────────────────────────────────────────
    function tapCard(id) {
        if (tick.running || !mine) return
        if (g.phase !== "defend") {
            if (usable.indexOf(id) >= 0) { act({ t: "add", p: 0, id: id }); run() }
            else flash = g.phase === "lead" ? "" : root.t("The %1 doesn't match a rank on the table.", nm(id))
            return
        }
        var to = openSlots.filter(function(i) { return D.beaters(g, i).indexOf(id) >= 0 })
        var pass = passOn.indexOf(id) >= 0
        if (!to.length && !pass) { flash = root.t("The %1 can't beat a card on the table.", nm(id)); sel = -1; return }
        if (to.length === 1 && !pass) { act({ t: "beat", id: id, i: to[0] }); run(); return }
        sel = sel === id ? -1 : id; flash = ""
    }
    function tapSlot(i) {
        if (tick.running || !mine || g.phase !== "defend" || sel < 0) return
        if (targets.indexOf(i) < 0) { flash = root.t("The %1 can't beat that card.", nm(sel)); return }
        act({ t: "beat", id: sel, i: i }); run()
    }
    function take() { if (!tick.running && mine && g.phase === "defend") { act({ t: "take" }); run() } }
    function passAttack() { if (!tick.running && mine && sel >= 0 && passOn.indexOf(sel) >= 0) { act({ t: "transfer", id: sel }); run() } }
    function done() { if (!tick.running && mine && (g.phase === "attack" || g.phase === "pickup")) { act({ t: "pass", p: 0 }); run() } }

    // ── hint ────────────────────────────────────────────────────────────────
    function clearHint() { hintCard = -1; hintSlot = -1; hintBtn = ""; hintText = ""; hintT.stop() }
    function showHint() {
        if (!mine) return
        var h = D.hint(g), a = h.act
        clearHint()
        if (a.t === "add" || a.t === "beat" || a.t === "transfer") hintCard = a.id
        if (a.t === "beat") hintSlot = a.i
        hintBtn = a.t === "take" ? "take" : a.t === "pass" ? "done" : a.t === "transfer" ? "pass" : ""
        hintText = h.why === "lead" ? root.t("Lead the %1: it is your cheapest card.", nm(a.id))
                 : h.why === "add" ? root.t("Add the %1: it matches a rank on the table and costs you little.", nm(a.id))
                 : h.why === "pass" ? root.t("Nothing worth adding: press Done.")
                 : h.why === "beat" ? root.t("Beat it with the %1: the cheapest card that does.", nm(a.id))
                 : h.why === "trump" ? root.t("Beat it with the %1: only a trump does.", nm(a.id))
                 : h.why === "transfer" ? root.t("Pass the attack on with the %1.", nm(a.id))
                 : usable.length ? root.t("Take the cards: beating them would cost you too much.") : root.t("Nothing beats it: take the cards.")
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: dk.clearHint() }

    // ── text ────────────────────────────────────────────────────────────────
    readonly property string logText: {
        var l = g.last
        if (!l) return ""
        var me = l.p === 0
        if (l.t === "add") return me ? root.t("You play the %1.", nm(l.id)) : root.t("%1 plays the %2.", who(l.p), nm(l.id))
        if (l.t === "beat") return me ? root.t("You beat it with the %1.", nm(l.id)) : root.t("%1 beats it with the %2.", who(l.p), nm(l.id))
        if (l.t === "transfer") return me ? root.t("You pass the attack on with the %1.", nm(l.id)) : root.t("%1 passes the attack on with the %2.", who(l.p), nm(l.id))
        if (l.t === "take") return me ? root.t("You take the cards.") : root.t("%1 takes the cards.", who(l.p))
        if (l.t === "pass") return me ? root.t("You are done adding.") : root.t("%1 is done adding.", who(l.p))
        if (l.took) return me ? root.t("You took the cards.") : root.t("%1 took the cards.", who(l.p))
        return me ? root.t("You beat everything: the cards are out of the game.") : root.t("%1 beat everything: the cards are out of the game.", who(l.p))
    }
    readonly property string promptText: {
        if (flash !== "") return flash
        if (g.phase === "over") return ""
        if (g.turn !== 0) return root.t("%1 is playing…", who(g.turn))
        if (g.phase === "lead") return root.t("Your attack: lead any card.")
        if (g.phase === "attack") return root.t("All beaten. Add a card of a rank on the table, or press Done.")
        if (g.phase === "pickup") return root.t("%1 takes the cards. You may add matching cards, then press Done.", who(g.def))
        if (!usable.length) return root.t("Nothing beats it: take the cards.")
        if (sel >= 0 && targets.length > 1) return root.t("Now tap the card to beat.")
        return passOn.length ? root.t("Beat each card, take them, or pass the attack on.") : root.t("Beat each card, or take them.")
    }
    function roleText(p) { return g.phase === "over" ? "" : p === g.def ? root.t("DEFENDS") : p === g.att ? root.t("ATTACKS") : "" }
    function overTitle() {
        return g.loser === 0 ? root.t("You are the durak.") : g.loser < 0 ? root.t("A draw: nobody is the durak.") : root.t("%1 is the durak: you win!", who(g.loser))
    }

    AppHeader { id: hd; title: root.t("Durak"); note: root.t("W %1 · L %2 · D %3", dk.rec.w, dk.rec.l, dk.rec.d) }

    // the computer players
    Repeater { model: dk.g.cfg.opp
        Rectangle { readonly property int botNo: index + 1
            readonly property bool active: dk.g.phase !== "over" && dk.g.turn === botNo
            readonly property real bw: (858 - 12 * (dk.g.cfg.opp - 1)) / dk.g.cfg.opp
            x: index * (bw + 12); y: 134; width: bw; height: 98; radius: 10
            color: "white"; border.color: active ? "black" : "#bbb"; border.width: active ? 5 : 3
            Caps { x: 12; y: 8; font.pixelSize: root.fs(18); color: "#777"; text: dk.whoCaps(parent.botNo) }
            Serif { x: 12; y: 30; font.pixelSize: root.fs(28); text: root.t("Cards: %1", dk.g.hands[parent.botNo].length) }
            Caps { x: 12; y: 68; width: parent.width - 24; elide: Text.ElideRight; font.pixelSize: root.fs(18); color: root.blue; text: dk.roleText(parent.botNo) } } }

    // trump card and stock
    Item { x: 24; y: 244; width: 150; height: 100
        Card { x: 0; y: 0; s: 0.5; visible: dk.g.stock.length > 0; rank: dk.g.stock.length ? dk.cardRank(dk.g.stock[0]) : 1; suit: dk.g.trump }
        Rectangle { x: 0; y: 0; width: 60; height: 84; radius: 6; visible: dk.g.stock.length === 0; color: "white"; border.width: 3; border.color: "#bbb"
            Serif { anchors.centerIn: parent; font.pixelSize: root.fs(44); color: dk.g.trump === 1 || dk.g.trump === 2 ? root.accent : "black"; font.family: "DejaVu Sans"; text: dk.suitNames[dk.g.trump] } }
        Card { x: 96; y: 0; s: 0.5; up: false; visible: dk.g.stock.length > 1 }
        Caps { x: 0; y: 86; font.pixelSize: root.fs(16); color: "#777"; text: root.t("TRUMP") }
        Caps { x: 96; y: 86; font.pixelSize: root.fs(16); color: "#777"; text: root.t("STOCK %1", Math.max(0, dk.g.stock.length - 1)) } }
    Serif { x: 220; y: 242; width: 614; height: 34; elide: Text.ElideRight; font.pixelSize: root.fs(25); color: "#555"; text: dk.logText }
    Serif { x: 220; y: 278; width: 614; height: 66; wrapMode: Text.WordWrap; elide: Text.ElideRight; font.pixelSize: root.fs(28); font.weight: Font.DemiBold
            color: dk.hintText !== "" || dk.flash !== "" ? root.accent : "black"; text: dk.hintText !== "" ? dk.hintText : dk.promptText }

    // the table: up to 6 attack cards, each with the card that beats it on top
    Repeater { model: 6
        Item { readonly property var pair: index < dk.g.table.length ? dk.g.table[index] : null
            x: index * 143; y: 358; width: 143; height: 134
            Rectangle { visible: parent.pair === null; x: 0; y: 0; width: 74; height: 104; radius: 8; color: "transparent"; border.width: 2; border.color: "#ddd" }
            Rectangle { visible: dk.targets.indexOf(index) >= 0 || dk.hintSlot === index; x: -6; y: -6; width: 112; height: 136; radius: 12; color: "transparent"
                        border.width: dk.hintSlot === index ? 6 : 4; border.color: dk.hintSlot === index ? "black" : root.green }
            Card { visible: parent.pair !== null; x: 0; y: 0; s: 0.62; rank: parent.pair ? dk.cardRank(parent.pair.a) : 1; suit: parent.pair ? D.suit(parent.pair.a) : 0
                   Rectangle { visible: parent.parent.pair !== null && D.suit(parent.parent.pair.a) === dk.g.trump; x: 8 * parent.s; y: parent.height - 14 * parent.s; width: parent.width - 16 * parent.s; height: 8 * parent.s; color: root.amber } }
            Card { visible: parent.pair !== null && parent.pair.d >= 0; x: 28; y: 28; s: 0.62; rank: parent.pair && parent.pair.d >= 0 ? dk.cardRank(parent.pair.d) : 1; suit: parent.pair && parent.pair.d >= 0 ? D.suit(parent.pair.d) : 0
                   Rectangle { visible: parent.parent.pair !== null && parent.parent.pair.d >= 0 && D.suit(parent.parent.pair.d) === dk.g.trump; x: 8 * parent.s; y: parent.height - 14 * parent.s; width: parent.width - 16 * parent.s; height: 8 * parent.s; color: root.amber } }
            MouseArea { anchors.fill: parent; enabled: parent.pair !== null && parent.pair.d < 0; onClicked: dk.tapSlot(index) } } }

    // actions
    Row { x: 24; y: 506; spacing: 12; visible: dk.mine && dk.g.phase !== "lead"
        Btn { width: 399; visible: dk.g.phase === "defend"; filled: dk.g.phase === "defend" && !dk.usable.length; label: root.t("Take the cards"); onClicked: dk.take()
              Rectangle { visible: dk.hintBtn === "take"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: 399; visible: dk.g.cfg.variant === "transfer" && dk.g.phase === "defend"; dim: dk.sel < 0 || dk.passOn.indexOf(dk.sel) < 0; label: root.t("Pass it on"); onClicked: dk.passAttack()
              Rectangle { visible: dk.hintBtn === "pass"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: 810; visible: dk.g.phase === "attack" || dk.g.phase === "pickup"; filled: true; label: root.t("Done"); onClicked: dk.done()
              Rectangle { visible: dk.hintBtn === "done"; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } } }

    // your hand (trump cards have an amber stripe)
    Caps { visible: dk.g.phase !== "over"; x: 24; y: 624; font.pixelSize: root.fs(18); color: "#777"
           text: dk.roleText(0) !== "" ? root.t("YOUR HAND (%1) · %2", dk.g.hands[0].length, dk.roleText(0)) : root.t("YOUR HAND (%1)", dk.g.hands[0].length) }
    Repeater { model: dk.g.phase === "over" ? 0 : dk.hand.length
        Item { readonly property int cid: dk.hand[index]
            readonly property bool ok: dk.usable.indexOf(cid) >= 0
            x: 24 + (index % 9) * 92; y: 656 + Math.floor(index / 9) * 140; width: 89; height: 125
            Card { rank: dk.cardRank(parent.cid); suit: D.suit(parent.cid); s: 0.74; picked: dk.sel === parent.cid
                   Rectangle { visible: D.suit(parent.parent.cid) === dk.g.trump; x: 8 * parent.s; y: parent.height - 14 * parent.s; width: parent.width - 16 * parent.s; height: 8 * parent.s; color: root.amber }
                   Rectangle { visible: dk.highlight && parent.parent.ok && dk.sel !== parent.parent.cid; anchors.fill: parent; radius: 10; color: "transparent"; border.width: 6; border.color: root.green }
                   Rectangle { visible: dk.hintCard === parent.parent.cid; anchors.fill: parent; anchors.margins: -6; radius: 14; color: "transparent"; border.width: 6; border.color: "black" } }
            MouseArea { anchors.fill: parent; onClicked: dk.tapCard(parent.cid) } } }

    // game over
    Rectangle { x: 0; y: 240; width: 858; height: 170; radius: 14; visible: dk.g.phase === "over"; color: "white"; border.width: 3; border.color: "black"
        Column { x: 24; y: 18; width: 810; spacing: 12
            Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; color: dk.g.loser === 0 ? root.accent : root.green; text: dk.overTitle() }
            Serif { width: parent.width; font.pixelSize: root.fs(28); color: "#555"; text: root.t("Games: %1 won, %2 lost, %3 drawn", dk.rec.w, dk.rec.l, dk.rec.d) } } }
    Btn { x: 24; y: 440; width: 810; visible: dk.g.phase === "over"; label: root.t("New game"); filled: true; onClicked: dk.newGame() }

    Row { x: 24; y: Math.max(900, 656 + Math.ceil(dk.hand.length / 9) * 140 + 24); spacing: 12
        Btn { width: 262; label: root.t("Options"); onClicked: { tick.stop(); opts.show() } }
        Btn { width: 262; visible: dk.hintsOn; label: root.t("Hint"); dim: !dk.mine; onClicked: dk.showHint() }
        NewBtn { width: dk.hintsOn ? 262 : 537; busy: dk.g.phase !== "over" && (dk.g.out.length > 0 || dk.g.table.length > 0); filledWhen: dk.g.phase === "over"; onConfirmed: dk.newGame() } }
    Serif { x: 24; y: Math.max(900, 656 + Math.ceil(dk.hand.length / 9) * 140 + 24) + 120; width: 810; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#555"
            text: dk.g.cfg.variant === "transfer" ? root.t("Perevodnoy: you may pass an attack on.") : root.t("Throw-in: everybody may add cards.") }

    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: dk.run()
        SetChoice { label: root.t("COMPUTER PLAYERS"); path: "games.durak.opp"; dflt: 1; note: root.t("From the next game.")
            options: [[1, "1"], [2, "2"], [3, "3"]] }
        SetChoice { label: root.t("VARIANT"); path: "games.durak.variant"; dflt: "throw"; note: root.t("From the next game.")
            options: [["throw", root.t("Throw-in")], ["transfer", root.t("Perevodnoy")]] }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.durak.level"; dflt: "normal"
            options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.durak.speed"; dflt: 600
            options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]] }
        SetToggle { label: root.t("SORT MY HAND (TRUMPS LAST)"); path: "games.durak.autoSort"; dflt: true }
        SetToggle { label: root.t("END MY ATTACK WHEN I HAVE NOTHING TO ADD"); path: "games.durak.autoEnd"; dflt: true }
        SetToggle { label: root.t("TAKE THE CARDS WHEN I CAN'T BEAT THEM"); path: "games.durak.autoTake"; dflt: false }
        SetToggle { label: root.t("HIGHLIGHT THE CARDS I CAN PLAY"); path: "games.durak.highlight"; dflt: true }
    }
}
