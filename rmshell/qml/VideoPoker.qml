import QtQuick
import "Cards.js" as C
Item {
    id: vp
    Bank { id: bank }
    property var deck: []
    property var hand: []
    property var hold: [false, false, false, false, false]
    property int bet: 5
    property int phase: 0              // 0 ready, 1 holding, 2 shown
    property int lastCat: -1
    property int lastWin: 0
    // Jacks or Better, 9/6 full pay
    readonly property var pays: [["Royal flush", 9, 250], ["Straight flush", 8, 50], ["Four of a kind", 7, 25], ["Full house", 6, 9], ["Flush", 5, 6],
                                 ["Straight", 4, 4], ["Three of a kind", 3, 3], ["Two pair", 2, 2], ["Jacks or better", 1, 1]]
    function payCat(cards) {
        var sc = C.eval5(cards), cat = C.category(sc)
        if (cat === 1) { var v = cards.map(function(c) { return c.r === 1 ? 14 : c.r }); var pr = 0
            for (var i = 0; i < 5; i++) for (var j = i + 1; j < 5; j++) if (v[i] === v[j]) pr = v[i]
            return pr >= 11 ? 1 : 0 }
        return cat
    }
    function deal() {
        if (bank.chips < bet) return
        bank.add(-bet); var d = C.deck(1); hand = d.splice(0, 5); deck = d; hold = [false, false, false, false, false]; phase = 1; lastCat = payCat(hand); lastWin = 0
    }
    function drawCards() {
        var d = deck.slice(), h = hand.slice()
        for (var i = 0; i < 5; i++) if (!hold[i]) h[i] = d.pop()
        hand = h; deck = d; phase = 2
        lastCat = payCat(h)
        var row = pays.filter(function(p) { return p[1] === lastCat })[0]
        lastWin = row ? (lastCat === 9 && bet === 5 ? 4000 : row[2] * bet) : 0
        if (lastWin) bank.add(lastWin)
    }
    AppHeader { id: hd; title: "Video Poker"; note: bank.chips + " CHIPS" }
    Column {
        id: table; anchors.top: hd.bottom; anchors.topMargin: 10
        Repeater {
            model: vp.pays
            Item { id: payRow; width: 858; height: 50
                   readonly property var row: modelData
                   readonly property bool hit: vp.phase > 0 && vp.lastCat === modelData[1]
                   Rectangle { anchors.fill: parent; color: parent.hit ? "black" : "transparent" }
                   Rectangle { width: parent.width; height: 1; color: "#ddd"; anchors.bottom: parent.bottom }
                   Serif { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; font.pixelSize: 30; color: parent.hit ? "white" : "black" }
                   Row { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                         Repeater { model: 5
                            Text { width: 100; horizontalAlignment: Text.AlignRight; font.family: "Noto Sans"; font.pixelSize: 24
                                   font.weight: index + 1 === vp.bet ? Font.Bold : Font.Normal
                                   color: payRow.hit ? "white" : index + 1 === vp.bet ? root.accent : "#777"
                                   text: payRow.row[1] === 9 && index === 4 ? 4000 : payRow.row[2] * (index + 1) } } } }
        }
    }
    Text { id: result; anchors.top: table.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
           font.family: "EB Garamond"; font.pixelSize: 60; font.weight: Font.DemiBold; color: vp.lastWin ? "#178a3c" : "black"
           text: vp.phase === 0 ? "Jacks or Better" : vp.phase === 1 ? "Tap the cards to hold" : vp.lastWin ? "Win " + vp.lastWin : "No win" }
    Row {
        id: cards; anchors.top: result.bottom; anchors.topMargin: 30; spacing: 14
        Repeater {
            model: vp.hand.length ? vp.hand : [null, null, null, null, null]
            Column { spacing: 10
                Card { rank: modelData ? modelData.r : 1; suit: modelData ? modelData.s : 0; up: modelData !== null; s: 1.33; picked: vp.hold[index]
                       MouseArea { anchors.fill: parent; onClicked: if (vp.phase === 1) { var h = vp.hold.slice(); h[index] = !h[index]; vp.hold = h } } }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: vp.hold[index] ? "HELD" : " "; color: root.accent } }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 200; label: "Bet " + vp.bet; dim: vp.phase === 1; onClicked: if (vp.phase !== 1) vp.bet = vp.bet % 5 + 1 }
        Btn { visible: bank.chips >= vp.bet || vp.phase === 1; width: 640; filled: true; size: 36; label: vp.phase === 1 ? "Draw" : "Deal"; onClicked: vp.phase === 1 ? vp.drawCards() : vp.deal() }
        Btn { visible: bank.chips < vp.bet && vp.phase !== 1; width: 640; size: 30; label: "Refill 1000 chips"; onClicked: bank.add(1000 - bank.chips) }
    }
}
