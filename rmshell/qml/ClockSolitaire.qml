import QtQuick
import "Cards.js" as C
import "ClockSolitaire.js" as K
Item {
    id: ck
    property var piles: []
    property int cur: 13
    property int turned: 0
    property string status: "play"           // play | won | lost
    property int wins: 0
    property int best: 0                     // most cards turned in any game
    readonly property var rankNames: ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
    function save() { sys.writeData("clocksolitaire", JSON.stringify({ piles: piles, cur: cur, turned: turned, status: status, wins: wins, best: best })) }
    function newGame() { var g = K.newGame(C.deck(1)); piles = g.piles; cur = g.cur; turned = 0; status = "play"; save() }
    function turnCard() {
        if (status !== "play") return
        var g = K.turn({ piles: piles, cur: cur, turned: turned, status: status })
        piles = g.piles; cur = g.cur; turned = g.turned; status = g.status
        if (status === "won") wins++
        if (status !== "play" && turned > best) best = turned
        save()
    }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("clocksolitaire") || "null"); if (o && o.piles) { piles = o.piles; cur = o.cur; turned = o.turned; status = o.status; wins = o.wins || 0; best = o.best || 0 } else newGame() } catch (e) { newGame() } }
    AppHeader { id: hd; title: root.t("Clock Solitaire"); note: ck.status === "won" ? root.t("WON") : ck.status === "lost" ? root.t("STUCK") : ck.turned + "/52" }
    // the thirteen piles laid out like a clock, with the Kings in the centre
    Item { id: face; anchors.top: hd.bottom; width: 858; height: 1130
        Repeater { model: 13
            Item { id: pl
                readonly property int rk: index + 1
                readonly property real ang: -Math.PI / 2 + (rk % 12) / 12 * 2 * Math.PI
                readonly property var pd: ck.piles[index] || { down: [], up: [] }
                readonly property bool here: ck.cur === rk && ck.status === "play"
                x: 429 + (rk === 13 ? 0 : Math.cos(ang) * 330) - 75
                y: 565 + (rk === 13 ? 0 : Math.sin(ang) * 470) - 60
                width: 150; height: 130
                Rectangle { anchors.fill: parent; radius: 12; color: pl.here ? "#fbe8bf" : "transparent"; border.color: pl.here ? root.accent : "transparent"; border.width: 4 }
                Card { visible: pl.pd.down.length > 0; up: false; s: 0.55; x: 8; y: 8 }
                Card { visible: pl.pd.up.length > 0; x: 82; y: 8; s: 0.55
                       rank: visible ? pl.pd.up[pl.pd.up.length - 1].r : 1; suit: visible ? pl.pd.up[pl.pd.up.length - 1].s : 0 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 2
                       text: ck.rankNames[pl.rk - 1] + "  ·  " + root.t("%1 hidden", pl.pd.down.length); font.family: root.sans; font.pixelSize: root.fs(18)
                       font.weight: Font.DemiBold; color: pl.pd.down.length ? "black" : "#666" } } } }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter
           text: ck.status === "won" ? root.t("All 52 cards turned: you win") : ck.status === "lost" ? root.t("No moves left: the 4th king is out. Start again.") : root.t("Turn the next card  ·  BEST %1", ck.best)
           color: ck.status === "won" ? root.green : ck.status === "lost" ? root.accent : "#555"; font.pixelSize: root.fs(18) }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 480; label: root.t("Turn card"); filled: ck.status === "play"; dim: ck.status !== "play"; onClicked: ck.turnCard() }
        NewBtn { width: 360; caption: root.t("New game"); filledWhen: ck.status !== "play"; busy: ck.turned > 0 && ck.status === "play"; onConfirmed: ck.newGame() } }
}
