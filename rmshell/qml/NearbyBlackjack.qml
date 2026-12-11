import QtQuick
// Blackjack: one tablet is the dealer (the host). Everyone else bets and plays their own hand against the dealer.
Item {
    id: bj
    property var v: null                    // view from NearbyLib.js (bj)
    signal act(var a)
    width: 858; height: 1330
    property int bet: 50
    readonly property var mine: v ? v.mine : null

    // messages from NearbyLib.js (blackjack view), translated where shown:
    // t: "Waiting for bets. Deal when everyone is ready."
    // t: "Waiting for %1…"
    // t: "Dealing done."
    // t: "Bet %1. Waiting for the dealer."
    // t: "Place your bet (%1 to %2)."
    // t: "Your turn. Hit, stand or double."
    // t: "You're sitting this round out."
    // t: "Round %1 is over. Place your bets for the next round."
    // t: "%1 left the table."
    // t: "Bust. Lost %1"
    // t: "Both blackjack. Push"
    // t: "Blackjack! Won %1"
    // t: "Dealer blackjack. Lost %1"
    // t: "Dealer busts. Won %1"
    // t: "Won %1"
    // t: "Lost %1"
    // t: "Push"
    // t: "Bust. Lost %1. Fresh stack"
    // t: "Dealer blackjack. Lost %1. Fresh stack"
    // t: "Lost %1. Fresh stack"
    Serif {
        id: head; x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(40); font.weight: Font.DemiBold
        text: v ? root.t(v.msg) : root.t("Waiting for the table…")
    }
    // dealer
    Serif { id: dl; anchors.top: head.bottom; anchors.topMargin: 22; x: 0; font.pixelSize: root.fs(34)
            text: root.t("Dealer") + (v && v.dealer.total ? "   " + (v.dealer.hidden ? "" : v.dealer.total) : "") }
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
                        text: index + 1 === bj.v.you ? root.t("%1 (you)", modelData.name) : modelData.name }
                Text { x: 20; y: 60; width: 420; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
                       text: modelData.away ? root.t("left the table") : modelData.bet ? root.t("bet %1   ·   chips %2", modelData.bet, modelData.stack) : root.t("sitting out this round   ·   chips %1", modelData.stack) }
                Text { x: 20; y: 100; width: 820; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
                       text: modelData.result ? root.t(modelData.result) : (modelData.cards.length ? (modelData.status === "bust" ? root.t("Hand %1 (bust)", modelData.total) : modelData.status === "stand" ? root.t("Hand %1 (stands)", modelData.total) : root.t("Hand %1", modelData.total)) : "") }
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
                Serif { anchors.centerIn: parent; font.pixelSize: root.fs(40); text: root.t("Bet %1", bj.bet) } }
            Btn { width: 150; height: 100; size: 40; label: "+"; onClicked: bj.bet = Math.min(500, bj.bet + 10) }
            Btn { width: 290; height: 100; size: 34; filled: true; label: root.t("Place bet"); onClicked: bj.act({ type: "bet", amount: bj.bet }) }
        }
        Row {
            spacing: 18; visible: !!bj.v && bj.v.yourTurn
            Btn { width: 260; height: 110; size: 36; filled: true; label: root.t("Hit##blackjack"); onClicked: bj.act({ type: "hit" }) }
            Btn { width: 260; height: 110; size: 36; label: root.t("Stand##blackjack"); onClicked: bj.act({ type: "stand" }) }
            Btn { width: 260; height: 110; size: 36; label: root.t("Double##blackjack"); onClicked: bj.act({ type: "double" }) }
        }
        Btn {
            width: 858; height: 110; size: 38; filled: true; label: root.t("Deal")
            visible: !!bj.v && bj.v.canDeal
            onClicked: bj.act({ type: "deal" })
        }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               horizontalAlignment: Text.AlignHCenter; text: bj.v ? root.t(bj.v.notice) : "" }
    }
}
