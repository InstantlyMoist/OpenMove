import QtQuick
import "Euchre.js" as E
Item {
    id: eu
    width: 858; height: 1600
    // seats: 0 you (bottom), 1 Ada (left), 2 Bram (across, your partner), 3 Cees (right)
    // phases: 0 order up, 1 name a suit, 2 dealer throws a card away, 3 playing, 4 hand over, 5 game over
    readonly property var names: ["You", "Ada", "Bram", "Cees"]
    readonly property var suitNames: ["Spades", "Hearts", "Diamonds", "Clubs"]
    property var hands: [[], [], [], []]
    property var upcard: null
    property int trump: -1
    property int maker: -1                    // seat that called trump
    property bool alone: false
    property int sitOut: -1                   // seat sitting out when the maker goes alone
    property int dealer: 0
    property int handNo: 0
    property int phase: 0
    property int bidSeat: 0
    property int asked: 0                     // seats already asked in this bidding round
    property bool myAlone: false
    property var trick: []                    // [{p, c}]
    property int leader: 0
    property int turn: 0                      // -1 while a trick is collected
    property var tricks: [0, 0]               // tricks this hand, by team (0 = you and Bram)
    property var scores: [0, 0]
    property int wins: 0
    property int losses: 0
    property string msg: ""
    readonly property var ok: phase === 3 && turn === 0 ? E.legalPlays(hands[0], trick, trump) : []

    function glyph(s) { return ["♠", "♥", "♦", "♣"][s] || "" }
    function act(p, you, them) { return p === 0 ? you : names[p] + " " + them }
    function suitChoices() { return upcard ? [0, 1, 2, 3].filter(function(s) { return s !== upcard.s }) : [] }
    function cardName(c) { return ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][c.r] + glyph(c.s) }
    function cardX(i, n) { var step = Math.min(130, 738 / Math.max(1, n - 1)); return i * step + (738 - (n - 1) * step) / 2 }
    function seatLine(p) {
        return names[p].toUpperCase() + (p === dealer ? " · DEALER" : "") + (sitOut === p ? " · SITTING OUT" : "") + (maker === p && sitOut !== p ? " · CALLED" : "")
    }
    function save() { sys.writeData("euchre", JSON.stringify({ scores: scores, handNo: handNo, wins: wins, losses: losses })) }
    function deal() {
        var d = E.deck(), h = [[], [], [], []]
        for (var i = 0; i < 20; i++) h[i % 4].push(d[i])
        hands = h.map(function(x) { return x.slice().sort(function(a, b) { return a.s - b.s || E.value(b) - E.value(a) }) })
        upcard = d[20]; trump = -1; maker = -1; alone = false; sitOut = -1; myAlone = false
        collect.stop(); bot.stop()
        trick = []; tricks = [0, 0]; phase = 0; asked = 0; bidSeat = (dealer + 1) % 4
        msg = "Turned up: " + cardName(upcard) + ". " + (bidSeat === 0 ? "Order it up to make " + suitNames[upcard.s].toLowerCase() + " trump, or pass." : names[bidSeat] + " is deciding…")
        if (bidSeat !== 0) botT.restart()
    }
    function nextHand() { handNo++; dealer = handNo % 4; deal(); save() }
    function newGame() { scores = [0, 0]; handNo = 0; dealer = 0; deal(); save() }
    function passBid(p) {
        asked++
        var said = act(p, "You pass.", "passes.")
        if (phase === 0) {
            if (asked >= 4) { phase = 1; asked = 0; bidSeat = (dealer + 1) % 4; said += " Nobody ordered it up. Name a trump suit or pass." }
            else bidSeat = (p + 1) % 4
        } else {
            if (asked >= 4) { nextHand(); return }       // everyone passed (cannot happen while the dealer must name a suit)
            bidSeat = (p + 1) % 4
        }
        msg = said + (bidSeat === 0 ? (phase === 1 && dealer === 0 && asked === 3 ? " Your turn. You are the dealer, so you must name a suit." : " Your turn.") : " " + names[bidSeat] + " is deciding…")
        if (bidSeat !== 0) botT.restart()
    }
    function orderUp(p, goAlone) {
        trump = upcard.s; maker = p; alone = goAlone
        var h = hands.slice()
        h[dealer] = h[dealer].concat([upcard])          // the dealer always picks up the turned card
        hands = h
        msg = act(p, "You order it up.", "orders it up.") + " " + suitNames[trump] + " are trump." + (goAlone ? " " + act(p, "You go alone.", "goes alone.") : "")
        if (dealer === 0) { phase = 2; msg += " Tap a card to throw away." }
        else {
            var dc = E.botDiscard(hands[dealer], trump), h2 = hands.slice()
            h2[dealer] = h2[dealer].filter(function(x) { return x !== dc })
            hands = h2
            startPlay()
        }
    }
    function discard(c) {
        msg = "You threw away the " + cardName(c) + "."
        var h = hands.slice()
        h[0] = h[0].filter(function(x) { return x !== c })
        hands = h
        startPlay()
    }
    function callSuit(p, s, goAlone) {
        trump = s; maker = p; alone = goAlone
        msg = act(p, "You call", "calls") + " " + suitNames[s] + " as trump" + (goAlone ? " and " + act(p, "go alone.", "goes alone.") : ".")
        startPlay()
    }
    function startPlay() {
        sitOut = alone ? (maker + 2) % 4 : -1
        var lead = (dealer + 1) % 4
        if (lead === sitOut) lead = (lead + 1) % 4
        leader = lead; turn = lead; phase = 3; trick = []; tricks = [0, 0]
        msg = msg + (turn === 0 ? " Your lead." : " " + names[turn] + " leads.")
        if (turn !== 0) bot.restart()
    }
    function botBid() {
        var p = bidSeat
        if (phase === 0) {
            if (E.botOrderUp(hands[p], upcard, p === dealer)) orderUp(p, E.botGoAlone(hands[p], upcard.s))
            else passBid(p)
        } else {
            var forced = p === dealer && asked === 3
            var s = E.botCallSuit(hands[p], upcard.s, forced)
            if (s !== null) callSuit(p, s, E.botGoAlone(hands[p], s))
            else passBid(p)
        }
    }
    function play(p, c) {
        var h = hands.slice()
        h[p] = h[p].filter(function(x) { return x !== c })
        hands = h
        trick = trick.concat([{ p: p, c: c }])
        if (trick.length === (sitOut >= 0 ? 3 : 4)) { turn = -1; collect.restart() }
        else {
            var nx = (p + 1) % 4
            if (nx === sitOut) nx = (nx + 1) % 4
            turn = nx
            if (turn !== 0) bot.restart()
        }
    }
    function botPlay() {
        var p = turn
        var ctx = { makers: E.team(p) === E.team(maker), partnerWinning: trick.length > 0 && E.trickWinner(trick, trump).p === (p + 2) % 4 }
        play(p, E.botPlay(hands[p], trick, trump, ctx))
    }
    function endTrick() {
        var w = E.trickWinner(trick, trump).p
        var tk = tricks.slice(); tk[w % 2] += 1; tricks = tk
        trick = []; leader = w; turn = w
        if (tk[0] + tk[1] === 5) endHand()
        else if (turn !== 0) bot.restart()
    }
    function endHand() {
        var mt = maker % 2
        var r = E.scoreRound(mt, alone, tricks)
        var sc = scores.slice(); sc[r.team] += r.pts; scores = sc
        var makerName = mt === 0 ? "You and Bram" : "Ada and Cees"
        var line = r.euchre ? "Euchre! The defenders take " + r.pts + " points."
                            : makerName + " took " + tricks[mt] + " tricks and score " + r.pts + (alone && tricks[mt] === 5 ? " for going alone." : ".")
        var w = E.winner(sc)
        if (w >= 0) { phase = 5; if (w === 0) wins++; else losses++; msg = (w === 0 ? "You win the game! " : "Ada and Cees win the game. ") + line }
        else { phase = 4; msg = line }
        save()
    }

    Timer { id: botT; interval: 800; onTriggered: if (eu.phase <= 1 && eu.bidSeat !== 0) eu.botBid() }
    Timer { id: bot; interval: 650; onTriggered: if (eu.phase === 3 && eu.turn > 0) eu.botPlay() }
    Timer { id: collect; interval: 1300; onTriggered: eu.endTrick() }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("euchre") || "null")
            if (o) { wins = o.wins || 0; losses = o.losses || 0
                if (o.scores && Math.max(o.scores[0], o.scores[1]) < 10) { scores = o.scores; handNo = o.handNo || 0 } }
        } catch (e) {}
        dealer = handNo % 4
        deal()
    }

    AppHeader { id: hd; title: "Euchre"; note: "TO 10 · BOWERS" + (eu.wins + eu.losses > 0 ? " · " + eu.wins + "-" + eu.losses : "") }
    Row { id: board; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 0
        Repeater { model: 2
            Column { width: 429
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "YOU & BRAM" : "ADA & CEES"
                       color: eu.phase >= 3 && eu.maker >= 0 && eu.maker % 2 === index ? root.accent : "#777" }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: eu.scores[index]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: eu.phase >= 3 ? "TRICKS " + eu.tricks[index] : "GOAL 10"; color: "#555"; font.pixelSize: root.fs(18) } } } }

    Rectangle {
        id: felt; anchors.top: board.bottom; anchors.topMargin: 10; width: 858; height: 700; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Caps { x: 16; y: 16; width: 200; visible: eu.trump >= 0; text: "TRUMP " + eu.glyph(eu.trump); color: root.accent; font.pixelSize: root.fs(22) }
        Repeater { model: eu.trick
            Card { rank: modelData.c.r; suit: modelData.c.s; s: 1.3
                   x: [351, 30, 351, 672][modelData.p]; y: [380, 210, 60, 210][modelData.p] } }
        // the turned-up card while the trump is being decided
        Card { visible: eu.upcard !== null && eu.phase <= 1; x: 363; y: 250; s: 1.1; rank: eu.upcard ? eu.upcard.r : 1; suit: eu.upcard ? eu.upcard.s : 0 }
        Caps { visible: eu.upcard !== null && eu.phase <= 1; x: 229; y: 442; width: 400; horizontalAlignment: Text.AlignHCenter; text: "TURNED UP"; color: "#555" }
        Caps { x: 229; y: 14; width: 400; horizontalAlignment: Text.AlignHCenter; text: eu.seatLine(2); color: eu.turn === 2 && eu.phase === 3 ? root.accent : "#333" }
        Caps { x: 8; y: 452; width: 200; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: eu.seatLine(1); color: eu.turn === 1 && eu.phase === 3 ? root.accent : "#333" }
        Caps { x: 650; y: 452; width: 200; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: eu.seatLine(3); color: eu.turn === 3 && eu.phase === 3 ? root.accent : "#333" }
        Caps { x: 229; y: 668; width: 400; horizontalAlignment: Text.AlignHCenter; text: eu.seatLine(0); color: eu.turn === 0 && eu.phase === 3 ? root.accent : "#333" }
    }
    Serif { id: msgText; anchors.top: felt.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 800; height: 96
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; text: eu.msg; font.pixelSize: root.fs(26) }
    Item {
        id: handBox; anchors.top: msgText.bottom; anchors.topMargin: 8; width: 858; height: 180
        Repeater { model: eu.hands[0]
            Card { x: eu.cardX(index, eu.hands[0].length); y: 24
                   rank: modelData.r; suit: modelData.s; s: 1.0
                   opacity: eu.phase === 3 && eu.turn === 0 && eu.ok.indexOf(modelData) < 0 ? 0.4 : 1
                   MouseArea { anchors.fill: parent; onClicked: {
                       if (eu.phase === 2) eu.discard(modelData)
                       else if (eu.phase === 3 && eu.turn === 0 && eu.ok.indexOf(modelData) >= 0) eu.play(0, modelData) } } } }
    }
    // action bar
    Row { id: bar; anchors.top: handBox.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { visible: eu.phase === 0 && eu.bidSeat === 0; width: 320; filled: true; label: "Order it up"; onClicked: eu.orderUp(0, eu.myAlone) }
        Btn { visible: eu.phase === 0 && eu.bidSeat === 0; width: 220; label: "Pass"; onClicked: eu.passBid(0) }
        Repeater { model: eu.phase === 1 && eu.bidSeat === 0 ? eu.suitChoices() : []
            Btn { width: 170; size: 28; label: eu.suitNames[modelData]; onClicked: eu.callSuit(0, modelData, eu.myAlone) } }
        Btn { visible: eu.phase === 1 && eu.bidSeat === 0; width: 130; label: "Pass"; dim: eu.dealer === 0 && eu.asked === 3; onClicked: { if (!(eu.dealer === 0 && eu.asked === 3)) eu.passBid(0) } }
        Btn { visible: eu.phase <= 1 && eu.bidSeat === 0; width: 170; size: 28; label: "Go alone"; filled: eu.myAlone; onClicked: eu.myAlone = !eu.myAlone }
        Caps { visible: eu.phase === 2; width: 858; horizontalAlignment: Text.AlignHCenter; text: "TAP A CARD TO THROW IT AWAY"; color: "#555" }
        Btn { visible: eu.phase === 4; width: 400; filled: true; label: "Next hand"; onClicked: eu.nextHand() }
    }
    NewBtn { anchors.top: bar.bottom; anchors.topMargin: 40; anchors.left: parent.left; width: 300; caption: "New game"; busy: eu.handNo > 0 && eu.phase < 5; onConfirmed: eu.newGame() }
}
