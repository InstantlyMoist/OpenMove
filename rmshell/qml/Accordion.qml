import QtQuick
import "Cards.js" as C
import "Accordion.js" as A
import "CardHints.js" as HI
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
    property var hm: null                    // hinted step (see CardHints.js), marked on the board
    property string hmText: ""
    property int hints: 0
    readonly property string hintNote: hints > 0 ? " \u00b7 " + (hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", hints)) : ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    // hint texts from CardHints.js accordion():
    // t: "Move the %1 onto the %2: same rank"
    // t: "Move the %1 onto the %2: same suit"
    // t: "Deal the next card: no pile can move yet"
    // t: "No hint: no pile can move. Start again."
    Timer { id: hmT; interval: 8000; onTriggered: ac.clearHm() }
    function clearHm() { hm = null; hmText = "" }
    onPilesChanged: clearHm()
    onSelChanged: clearHm()
    function showHint() {
        if (over) return
        var h = HI.accordion(piles, dealt), ok = h.from !== undefined || h.deal === true
        if (ok && !hmText) hints++
        hm = ok ? h : null; hmText = h.text; hmT.restart()
    }
    readonly property bool stuck: piles.length > 0 && A.status(piles, dealt) === "stuck"
    function save() { sys.writeData("accordion", JSON.stringify({ deck: deck, dealt: dealt, piles: piles, over: over, wins: wins, best: best })) }
    function newGame() { hints = 0; deck = C.deck(1); dealt = 0; piles = []; sel = -1; over = false; save() }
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
        say(root.t("Move a pile onto the pile one or three places to its left"))
    }
    Timer { id: hintT; interval: 3500; onTriggered: ac.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("accordion") || "null"); if (o && o.piles) { deck = o.deck; dealt = o.dealt; piles = o.piles; over = o.over; wins = o.wins || 0; best = o.best || 0 } else newGame() } catch (e) { newGame() }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    AppHeader { id: hd; title: root.t("Accordion"); note: ac.over ? (ac.piles.length === 1 ? root.t("WON") : root.t("NO MOVES LEFT · %1 PILES", ac.piles.length)) + root.t(" · BEST %1", ac.best) + ac.hintNote : root.t("%1/52 DEALT · %2 PILES", ac.dealt, ac.piles.length) }
    // piles run left to right, then on to the next row
    Item { id: row; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 1200
        Repeater { model: ac.piles.length
            Item { x: (index % 7) * 122 + 2; y: Math.floor(index / 7) * 150; width: 110; height: 140
                readonly property var pl: ac.piles[index] || []
                Rectangle { visible: ac.hm !== null && (ac.hm.from === index || ac.hm.to === index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                Card { visible: pl.length > 0; rank: visible ? pl[pl.length - 1].r : 1; suit: visible ? pl[pl.length - 1].s : 0; s: 0.8; picked: ac.sel === index }
                Text { visible: pl.length > 1; anchors.right: parent.right; anchors.bottom: parent.bottom
                       text: "×" + pl.length; font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; color: root.blue }
                MouseArea { anchors.fill: parent; onClicked: ac.tapPile(index) } } } }
    Serif { visible: ac.dealt === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 400; width: 700; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(40); color: "#777"; text: root.t("Tap Deal next card to turn over the first card. Cards pile onto a neighbour of the same suit or rank.") }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter
           text: ac.hmText !== "" ? root.t(ac.hmText).toUpperCase() : ac.hint !== "" ? ac.hint.toUpperCase() : ac.over ? (ac.piles.length === 1 ? root.t("Every card is in one pile") : root.t("No moves left. Start again.")) : ac.sel >= 0 ? root.t("Tap a pile one or three places to the left") : root.t("Deal, then tap a pile to select it")
           color: ac.hmText !== "" || ac.hint !== "" || ac.stuck ? root.accent : "#555"; font.pixelSize: root.fs(18) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: ac.hintOn ? 310 : 480; label: root.t("Deal next card"); filled: !ac.over && ac.dealt < 52; dim: ac.over || ac.dealt >= 52; onClicked: ac.dealOne()
              Rectangle { visible: ac.hm !== null && ac.hm.deal === true; anchors.fill: parent; anchors.margins: -6; radius: 18; color: "transparent"; border.width: 5; border.color: root.accent } }
        Btn { visible: ac.hintOn; width: 170; label: root.t("Hint"); dim: ac.over; onClicked: ac.showHint() }
        NewBtn { width: ac.hintOn ? 330 : 360; caption: root.t("New game"); filledWhen: ac.over; busy: ac.dealt > 0 && !ac.over; onConfirmed: ac.newGame() } }
}
