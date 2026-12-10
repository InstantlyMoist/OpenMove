import QtQuick
// Blackjack: one tablet is the dealer (the host). Everyone else bets and plays their own hand against the dealer.
Item {
    id: bj
    property var v: null                    // view from NearbyLib.js (bj)
    signal act(var a)
    width: 858; height: 1330
    property int bet: 50
    readonly property var mine: v ? v.mine : null

    Serif {
        id: head; x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(40); font.weight: Font.DemiBold
        text: v ? v.msg : "Waiting for the table…"
    }
    // dealer
    Serif { id: dl; anchors.top: head.bottom; anchors.topMargin: 22; x: 0; font.pixelSize: root.fs(34)
            text: "Dealer" + (v && v.dealer.total ? "   " + (v.dealer.hidden ? "" : v.dealer.total) : "") }
    Row {
        id: dealerRow; anchors.top: dl.bottom; anchors.topMargin: 12; x: 0; spacing: 14; height: 150
        Repeater {
            model: bj.v ? bj.v.dealer.cards.length + (bj.v.dealer.hidden ? 1 : 0) : 0
            Card {
                readonly property bool hiddenOne: bj.v && bj.v.dealer.hidden && index === 1
                up: !hiddenOne
                rank: hiddenOne || !bj.v ? 1 : bj.v.dealer.cards[index].r
                suit: hiddenOne || !bj.v ? 0 : bj.v.dealer.cards[index].s
                s: 0.7
            }
        }
    }
    // players
    Column {
        id: players; anchors.top: dealerRow.bottom; anchors.topMargin: 22; x: 0; width: 858; spacing: 10
        Repeater {
            model: bj.v ? bj.v.players.slice(1) : []
            Rectangle {
                width: 858; height: 150; radius: 12; border.width: modelData.turn ? 6 : 2
                border.color: modelData.turn ? root.accent : "#777"; color: modelData.away ? "#f1f1f1" : "white"
                Serif { x: 20; y: 12; width: 420; font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                        text: modelData.name + (index + 1 === bj.v.you ? " (you)" : "") }
                Text { x: 20; y: 60; width: 420; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
                       text: modelData.away ? "left the table" : modelData.bet ? "bet " + modelData.bet + "   ·   chips " + modelData.stack : "sitting out this round   ·   chips " + modelData.stack }
                Text { x: 20; y: 100; width: 820; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
                       text: modelData.result ? modelData.result : (modelData.cards.length ? "Hand " + modelData.total + (modelData.status === "bust" ? " (bust)" : modelData.status === "stand" ? " (stands)" : "") : "") }
                Row {
                    x: 460; y: 8; spacing: 6
                    Repeater {
                        model: modelData.cards
                        Card { rank: modelData.r; suit: modelData.s; s: 0.42 }
                    }
                }
            }
        }
    }
    // your controls
    Column {
        id: controls; anchors.top: players.bottom; anchors.topMargin: 22; x: 0; width: 858; spacing: 16
        Row {
            spacing: 14; visible: !!bj.v && bj.v.you > 0 && bj.v.phase === "bet"
            Btn { width: 150; height: 100; size: 40; label: "−"; onClicked: bj.bet = Math.max(10, bj.bet - 10) }
            Rectangle { width: 240; height: 100; radius: 12; border.width: 2; border.color: "#777"
                Serif { anchors.centerIn: parent; font.pixelSize: root.fs(40); text: "Bet " + bj.bet } }
            Btn { width: 150; height: 100; size: 40; label: "+"; onClicked: bj.bet = Math.min(500, bj.bet + 10) }
            Btn { width: 290; height: 100; size: 34; filled: true; label: "Place bet"; onClicked: bj.act({ type: "bet", amount: bj.bet }) }
        }
        Row {
            spacing: 18; visible: !!bj.v && bj.v.yourTurn
            Btn { width: 260; height: 110; size: 36; filled: true; label: "Hit"; onClicked: bj.act({ type: "hit" }) }
            Btn { width: 260; height: 110; size: 36; label: "Stand"; onClicked: bj.act({ type: "stand" }) }
            Btn { width: 260; height: 110; size: 36; label: "Double"; onClicked: bj.act({ type: "double" }) }
        }
        Btn {
            width: 858; height: 110; size: 38; filled: true; label: "Deal"
            visible: !!bj.v && bj.v.canDeal
            onClicked: bj.act({ type: "deal" })
        }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               horizontalAlignment: Text.AlignHCenter; text: bj.v ? bj.v.notice : "" }
    }
}
