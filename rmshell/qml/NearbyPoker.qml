import QtQuick
// Texas Hold'em for 2 to 6 tablets. Chips carry over between hands; the table ends when one player has them all.
Item {
    id: pk
    property var v: null                    // view from NearbyLib.js (poker)
    signal act(var a)
    width: 858; height: 1330
    readonly property int step: 20          // the raise stepper moves one big blind
    property int raiseBy: 0                 // "raise to" amount chosen with the stepper
    readonly property int minTo: v ? v.curBet + v.minRaise : 0
    readonly property int maxTo: v ? v.maxTo : 0
    readonly property int raiseTo: Math.max(minTo, Math.min(maxTo, raiseBy))
    onVChanged: raiseBy = v ? v.curBet + v.minRaise : 0
    readonly property var me: v && v.you >= 0 ? v.seats[v.you] : null

    Serif {
        id: head; x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(40); font.weight: Font.DemiBold
        text: v ? root.t(v.msg) : root.t("Waiting for the table…")
    }
    // board
    Row {
        id: boardRow; anchors.top: head.bottom; anchors.topMargin: 16; x: 0; spacing: 12
        Repeater {
            model: 5
            Rectangle {
                width: 100; height: 140; radius: 10; border.width: 2; border.color: "#777"
                color: pk.v && index < pk.v.board.length ? "white" : "#f1f1f1"
                Card { visible: !!pk.v && index < pk.v.board.length; anchors.centerIn: parent; s: 0.58
                       rank: visible ? pk.v.board[index].r : 1; suit: visible ? pk.v.board[index].s : 0 }
            }
        }
    }
    Serif { id: potText; anchors.top: boardRow.bottom; anchors.topMargin: 12; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(38); text: pk.v ? root.t("Pot %1", pk.v.pot) : "" }

    // seats
    Column {
        id: seatList; anchors.top: potText.bottom; anchors.topMargin: 14; x: 0; width: 858; spacing: 8
        Repeater {
            model: pk.v ? pk.v.seats : []
            Rectangle {
                width: 858; height: 82; radius: 12; border.width: modelData.toAct ? 6 : 2
                border.color: modelData.toAct ? root.accent : "#777"
                color: modelData.folded || modelData.away || modelData.out ? "#f1f1f1" : "white"
                Serif { x: 22; anchors.verticalCenter: parent.verticalCenter; width: 300; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; elide: Text.ElideRight
                        color: modelData.folded || modelData.out ? "#999" : "black"
                        text: index === pk.v.you ? root.t("%1 (you)", modelData.name) : modelData.name }
                Text { x: 330; anchors.verticalCenter: parent.verticalCenter; width: 200; font.family: root.sans; font.pixelSize: root.fs(28)
                       text: modelData.away ? root.t("left") : modelData.out ? root.t("out") : root.t("chips %1", modelData.stack) }
                Text { x: 540; anchors.verticalCenter: parent.verticalCenter; width: 300; font.family: root.sans; font.pixelSize: root.fs(28); color: "#444"
                       horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                       text: { var what = modelData.last ? root.t(modelData.last) : (modelData.bet ? root.t("bet %1", modelData.bet) : "")
                               return modelData.dealer ? (what ? root.t("Dealer · %1", what) : root.t("Dealer")) : what } }
            }
        }
    }

    // your cards
    Row {
        id: myCards; anchors.top: seatList.bottom; anchors.topMargin: 22; x: 0; spacing: 20
        visible: !!pk.v && pk.v.you >= 0
        Repeater {
            model: pk.v && pk.v.holes[pk.v.you] ? pk.v.holes[pk.v.you] : []
            Card { rank: modelData.r; suit: modelData.s; s: 0.8 }
        }
        Serif { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(30); color: "#444"
                visible: !!pk.v && !pk.v.holes[pk.v.you]
                text: pk.v && pk.v.seats[pk.v.you].folded ? root.t("You folded.") : "" }
    }

    // betting controls
    Column {
        id: controls; anchors.top: myCards.bottom; anchors.topMargin: 22; x: 0; width: 858; spacing: 16
        Text {
            width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(28); color: "#444"
            text: pk.v ? root.t(pk.v.notice) : ""
        }
        Row {
            spacing: 18; visible: !!pk.v && pk.v.yourTurn
            Btn { width: 260; height: 110; size: 34; label: root.t("Fold##poker"); onClicked: pk.act({ type: "fold" }) }
            Btn { width: 300; height: 110; size: 34; filled: true; label: pk.v && pk.v.toCall > 0 ? root.t("Call %1##poker", pk.v.toCall) : root.t("Check##poker")
                  onClicked: pk.act({ type: "call" }) }
        }
        Row {
            spacing: 14; visible: !!pk.v && pk.v.yourTurn && pk.maxTo > pk.minTo
            Btn { width: 120; height: 110; size: 44; label: "−"; onClicked: pk.raiseBy = Math.max(pk.minTo, pk.raiseTo - pk.step) }
            Rectangle { width: 230; height: 110; border.width: 2; border.color: "#777"; radius: 12
                Serif { anchors.centerIn: parent; font.pixelSize: root.fs(40); text: root.t("Raise to %1", pk.raiseTo) } }
            Btn { width: 120; height: 110; size: 44; label: "+"; onClicked: pk.raiseBy = Math.min(pk.maxTo, pk.raiseTo + pk.step) }
            Btn { width: 230; height: 110; size: 32; filled: true; label: root.t("Raise##poker"); onClicked: pk.act({ type: "raise", to: pk.raiseTo }) }
        }
        Btn {
            width: 858; height: 110; size: 38; filled: true; label: root.t("Deal the next hand")
            visible: !!pk.v && !pk.v.over && pk.v.phase === "wait"
            onClicked: pk.act({ type: "deal" })
        }
    }
}
