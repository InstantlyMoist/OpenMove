import QtQuick
import "Cards.js" as C
Item {
    id: ce
    readonly property var names: ["You", "Ada", "Bram"]
    property var hands: [[], [], []]
    property var stock: []
    property var pile: []
    property int suit: 0                      // suit in force (after an 8)
    property int turn: 0
    property bool choosing: false
    property var wins: [0, 0, 0]
    property string msg: ""
    property bool over: false
    readonly property var topCard: pile.length ? pile[pile.length - 1] : null
    function sortH(h) { return h.slice().sort(function(a, b) { return a.s - b.s || a.r - b.r }) }
    function deal() { var d = C.deck(1), h = [[], [], []]; for (var i = 0; i < 21; i++) h[i % 3].push(d.pop()); var t = d.pop(); while (t.r === 8) { d.unshift(t); t = d.pop() }
                      hands = h.map(sortH); stock = d; pile = [t]; suit = t.s; turn = 0; over = false; choosing = false; msg = "Match the suit or rank · 8s are wild" }
    function ok(c) { return c.r === 8 || c.s === suit || (topCard && c.r === topCard.r) }
    function draw(p) {
        var s = stock.slice(), pl = pile.slice()
        if (!s.length) { if (pl.length <= 1) return false; var t = pl.pop(); s = C.deck(0).concat(pl); for (var i = s.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var x = s[i]; s[i] = s[j]; s[j] = x } pl = [t] }
        var h = hands.map(function(x) { return x.slice() }); h[p].push(s.pop()); h[p] = p === 0 ? sortH(h[p]) : h[p]; hands = h; stock = s; pile = pl; return true
    }
    function play(p, c, newSuit) {
        var h = hands.map(function(x) { return x.slice() }); h[p] = h[p].filter(function(x) { return x !== c }); hands = h
        pile = pile.concat([c]); suit = c.r === 8 ? newSuit : c.s
        if (!h[p].length) { var w = wins.slice(); w[p]++; wins = w; over = true; msg = p === 0 ? "You win!" : names[p] + " wins"; return }
        msg = p ? names[p] + " played" + (c.r === 8 ? " an 8 · " + ["♠", "♥", "♦", "♣"][newSuit] : "") : ""
        next()
    }
    function next() { turn = (turn + 1) % 3; if (turn) bot.restart() }
    function botMove() {
        var p = turn, guard = 0
        while (!hands[p].some(ok) && guard++ < 60) if (!draw(p)) { msg = names[p] + " passes"; next(); return }
        var opts = hands[p].filter(ok), non8 = opts.filter(function(c) { return c.r !== 8 })
        var c = non8.length ? non8[Math.floor(Math.random() * non8.length)] : opts[0]
        var cnt = [0, 0, 0, 0]; hands[p].forEach(function(x) { if (x !== c) cnt[x.s]++ })
        play(p, c, cnt.indexOf(Math.max.apply(null, cnt)))
    }
    Timer { id: bot; interval: 800; onTriggered: if (ce.turn > 0 && !ce.over) ce.botMove() }
    Component.onCompleted: deal()
    property var pending: null
    AppHeader { id: hd; title: "Crazy Eights"; note: ce.wins.join(" · ") }
    Row { id: bots; anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 18
        Repeater { model: [1, 2]
            Rectangle { readonly property int bot: modelData; width: 420; height: 230; radius: 18; border.width: ce.turn === modelData ? 7 : 3; border.color: ce.turn === modelData ? root.accent : "black"
                Serif { x: 20; y: 12; text: ce.names[modelData]; font.pixelSize: 40; font.weight: Font.DemiBold }
                Caps { anchors.right: parent.right; anchors.rightMargin: 20; y: 26; text: (ce.hands[modelData] || []).length + " CARDS"; color: "#777" }
                Row { x: 20; y: 80; spacing: -90
                    Repeater { model: Math.min(12, (ce.hands[bot] || []).length); Card { up: false; s: 0.75 } } } } } }
    Rectangle {
        id: felt; anchors.top: bots.bottom; anchors.topMargin: 20; width: 858; height: 520; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Item { x: 150; y: 90; width: 160; height: 230
            Card { up: false; s: 1.35; visible: ce.stock.length > 0 }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 14; text: ce.stock.length + " LEFT · TAP TO DRAW"; color: "#0f5c2a"; font.pixelSize: 15 }
            MouseArea { anchors.fill: parent; onClicked: if (ce.turn === 0 && !ce.over && !ce.choosing && !ce.hands[0].some(ce.ok)) { if (!ce.draw(0)) { ce.msg = "You pass"; ce.next() } } } }
        Card { x: 470; y: 90; visible: ce.topCard !== null; rank: ce.topCard ? ce.topCard.r : 1; suit: ce.topCard ? ce.topCard.s : 0; s: 1.35 }
        Text { x: 700; y: 150; text: ["♠", "♥", "♦", "♣"][ce.suit]; font.family: "DejaVu Sans"; font.pixelSize: 110; color: ce.suit === 1 || ce.suit === 2 ? root.accent : "black" }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 30; text: ce.msg; font.pixelSize: 40; font.weight: Font.DemiBold }
    }
    Item {
        id: handBox; anchors.top: felt.bottom; anchors.topMargin: 24; width: 858; height: 260
        Repeater { model: ce.hands[0]
            Card { x: index * Math.min(124, (858 - 140) / Math.max(1, ce.hands[0].length - 1)); y: 20; rank: modelData.r; suit: modelData.s; s: 1.15
                   opacity: ce.turn === 0 && !ce.over && !ce.ok(modelData) ? 0.4 : 1
                   MouseArea { anchors.fill: parent; onClicked: if (ce.turn === 0 && !ce.over && !ce.choosing && ce.ok(modelData)) {
                                   if (modelData.r === 8) { ce.pending = ce.hands[0][index]; ce.choosing = true } else ce.play(0, ce.hands[0][index], 0) } } } }
    }
    Row { anchors.bottom: parent.bottom; spacing: 14; visible: ce.choosing
        Repeater { model: 4
            Btn { width: 204; height: 120; label: ["♠", "♥", "♦", "♣"][index]; size: 64; onClicked: { ce.choosing = false; ce.play(0, ce.pending, index) } } } }
    Btn { anchors.bottom: parent.bottom; width: 858; visible: ce.over; filled: true; label: "Deal again"; onClicked: ce.deal() }
    Caps { anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; visible: !ce.over && !ce.choosing && ce.turn === 0 && !ce.hands[0].some(ce.ok)
           text: "NO MOVE · TAP THE DECK TO DRAW"; color: root.accent; font.pixelSize: 20 }
}
