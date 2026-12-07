import QtQuick
import "Cards.js" as C
import "Accordion.js" as A
Item {
    id: ac
    property var deck: []
    property int dealt: 0
    property var piles: []                   // each pile is an array of cards, top card last
    property int sel: -1
    property bool over: false
    property int wins: 0
    property int best: 0                     // fewest piles left at the end of a finished game (1 = won)
    property string hint: ""
    readonly property bool stuck: piles.length > 0 && A.status(piles, dealt) === "stuck"
    function save() { sys.writeData("accordion", JSON.stringify({ deck: deck, dealt: dealt, piles: piles, over: over, wins: wins, best: best })) }
    function newGame() { deck = C.deck(1); dealt = 0; piles = []; sel = -1; over = false; save() }
    function say(t) { hint = t; hintT.restart() }
    function check() {
        if (A.status(piles, dealt) !== "play") {
            over = true
            if (piles.length === 1) wins++
            if (!best || piles.length < best) best = piles.length
        }
    }
    function dealOne() {
        if (dealt >= 52 || over) return
        var n = piles.slice()
        n.push([deck[dealt]])
        piles = n; dealt++; sel = -1
        check(); save()
    }
    function tapPile(i) {
        if (over) return
        if (sel < 0) { sel = i; return }
        if (sel === i) { sel = -1; return }
        var n = A.move(piles, sel, i)
        if (n) { piles = n; sel = -1; check(); save(); return }
        sel = i
        say("Move a pile onto the pile one or three places to its left")
    }
    Timer { id: hintT; interval: 3500; onTriggered: ac.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("accordion") || "null"); if (o && o.piles) { deck = o.deck; dealt = o.dealt; piles = o.piles; over = o.over; wins = o.wins || 0; best = o.best || 0 } else newGame() } catch (e) { newGame() } }
    AppHeader { id: hd; title: "Accordion"; note: ac.over ? (ac.piles.length === 1 ? "WON" : "NO MOVES LEFT · " + ac.piles.length + " PILES") + " · BEST " + ac.best : ac.dealt + "/52 DEALT · " + ac.piles.length + " PILES" }
    // piles run left to right, then on to the next row
    Item { id: row; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 1200
        Repeater { model: ac.piles.length
            Item { x: (index % 7) * 122 + 2; y: Math.floor(index / 7) * 150; width: 110; height: 140
                readonly property var pl: ac.piles[index] || []
                Card { visible: pl.length > 0; rank: visible ? pl[pl.length - 1].r : 1; suit: visible ? pl[pl.length - 1].s : 0; s: 0.8; picked: ac.sel === index }
                Text { visible: pl.length > 1; anchors.right: parent.right; anchors.bottom: parent.bottom
                       text: "×" + pl.length; font.family: "Noto Sans"; font.pixelSize: 22; font.weight: Font.Bold; color: root.blue }
                MouseArea { anchors.fill: parent; onClicked: ac.tapPile(index) } } } }
    Serif { visible: ac.dealt === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 400; width: 700; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: 40; color: "#777"; text: "Tap Deal next card to turn over the first card. Cards pile onto a neighbour of the same suit or rank." }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter
           text: ac.hint !== "" ? ac.hint.toUpperCase() : ac.over ? (ac.piles.length === 1 ? "Every card is in one pile" : "No moves left. Start again.") : ac.sel >= 0 ? "Tap a pile one or three places to the left" : "Deal, then tap a pile to select it"
           color: ac.hint !== "" || ac.stuck ? root.accent : "#555"; font.pixelSize: 18 }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 480; label: "Deal next card"; filled: !ac.over && ac.dealt < 52; dim: ac.over || ac.dealt >= 52; onClicked: ac.dealOne() }
        NewBtn { width: 360; caption: "New game"; filledWhen: ac.over; busy: ac.dealt > 0 && !ac.over; onConfirmed: ac.newGame() } }
}
