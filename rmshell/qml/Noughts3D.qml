import QtQuick
import "Noughts3D.js" as N
Item {
    id: n3
    property var b: new Array(64).fill("")
    property string turn: "you"         // "you" plays O, "tablet" plays X
    property var last: null
    property var win: null              // the winning line, once a player has four in a row
    property int level: 1               // 0 easy, 1 medium, 2 hard
    property var rec: [0, 0, 0]         // wins, losses, draws
    property bool thinking: false
    property string result: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintCell: -1
    property string hintText: ""
    function clearHint() { hintCell = -1; hintText = ""; hintT.stop() }
    function showHint() {
        if (thinking || result !== "" || turn !== "you") return
        var r = N.hint(b); if (!r) return
        if (hintCell < 0) hints++
        hintCell = r.cell; hintText = root.t("Hint: %1", root.t(r.why)); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: n3.clearHint() }
    onBChanged: clearHint()

    function save() {
        sys.writeData("noughts3d", JSON.stringify({ b: b, turn: turn, last: last, win: win, level: level, rec: rec, result: result }))
    }
    // result strings are stored and shown through root.t:
    // t: "You win!"  // t: "Tablet wins"  // t: "Draw"
    function finish(text, idx) {
        result = text; thinking = false
        var r = rec.slice(); r[idx]++; rec = r
        save()
    }
    function place(i, mark) {
        var nb = b.slice(); nb[i] = mark; b = nb; last = i
        var w = N.winLineThrough(nb, i)
        if (w) { win = w; return finish(mark === "O" ? "You win!" : "Tablet wins", mark === "O" ? 0 : 1) }
        if (N.full(nb)) { win = null; return finish("Draw", 2) }
        turn = mark === "O" ? "tablet" : "you"
        if (turn === "tablet") { thinking = true; ai.start() }
        save()
    }
    function tap(i) {
        if (thinking || result !== "" || turn !== "you" || b[i] !== "") return
        place(i, "O")
    }
    function aiMove() {
        thinking = false
        var noise = [25, 4, 0][level]
        var i = N.choose(b, "X", "O", noise)
        if (i < 0) return
        place(i, "X")
    }
    function reset() {
        ai.stop(); b = new Array(64).fill(""); turn = "you"; last = null; win = null; result = ""; thinking = false; hints = 0; clearHint()
        save()
    }
    Timer { id: ai; interval: 500; onTriggered: n3.aiMove() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("noughts3d") || "null")
            if (o && o.b && o.b.length === 64) {
                b = o.b; turn = o.turn; last = o.last; win = o.win; level = o.level; rec = o.rec || [0, 0, 0]; result = o.result || ""
                if (result === "" && turn === "tablet") { thinking = true; ai.start() }
            }
        } catch (e) {}
    }
    Component.onDestruction: ai.stop()

    AppHeader { id: hd; title: root.t("Noughts 3D"); note: root.t("W %1 · L %2 · D %3", n3.rec[0], n3.rec[1], n3.rec[2]) + (n3.hints > 0 && n3.result === "You win!" ? " · " + (n3.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", n3.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#777"; text: root.t("Four layers · four in a row in any direction, even through layers") }
    Item {
        id: board
        y: hd.y + hd.height + 60; width: 858; height: 944
        Repeater {
            model: 4
            Caps { readonly property int lay: index
                   x: (lay % 2) * 429 + 4; y: Math.floor(lay / 2) * 480; width: 420
                   text: lay === 0 ? root.t("LAYER %1 · FRONT", lay + 1) : lay === 3 ? root.t("LAYER %1 · BACK", lay + 1) : root.t("LAYER %1", lay + 1)
                   color: "#777" }
        }
        Repeater {
            model: 64
            Rectangle {
                id: cell
                readonly property int lay: Math.floor(index / 16)
                readonly property int p: index % 16
                readonly property int cx: p % 4
                readonly property int cy: Math.floor(p / 4)
                readonly property string mark: n3.b[index] || ""
                readonly property bool inWin: n3.win !== null && n3.win.indexOf(index) >= 0
                readonly property bool onLast: n3.last === index
                x: (lay % 2) * 429 + 4 + cx * 105; y: Math.floor(lay / 2) * 480 + 44 + cy * 105
                width: 105; height: 105
                color: inWin ? "#d6eedc" : onLast ? "#fbe8bf" : "white"
                border.width: 2; border.color: "#444"
                Rectangle { visible: cell.mark === "O"; anchors.centerIn: parent; width: 66; height: 66; radius: 33
                            color: "transparent"; border.width: 9; border.color: "black" }
                Text { visible: cell.mark === "X"; anchors.centerIn: parent; text: "×"; font.family: root.sans; font.pixelSize: root.fs(96)
                       font.weight: Font.Bold; color: root.accent }
                Rectangle { visible: n3.hintCell === index; anchors.fill: parent; anchors.margins: 4; color: "transparent"; border.width: 8; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: n3.tap(index) }
            }
        }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(n3.hintText && n3.result === "" ? 36 : 46); font.weight: Font.DemiBold; wrapMode: Text.WordWrap
            color: n3.result === "You win!" ? root.green : n3.result !== "" && n3.result !== "Draw" ? root.accent : "black"
            text: n3.result !== "" ? root.t(n3.result) : n3.thinking ? root.t("Tablet is thinking…") : n3.hintText ? n3.hintText : root.t("Your move: tap an empty cell (O)") }
    Row {
        anchors.bottom: parent.bottom; width: 858
        Btn { width: n3.hintOn ? 286 : 429; label: root.t("New game"); filled: n3.result !== ""; onClicked: n3.reset() }
        Btn { width: 286; visible: n3.hintOn; label: root.t("Hint"); dim: n3.thinking || n3.result !== "" || n3.turn !== "you"; onClicked: n3.showHint() }
        Btn { width: n3.hintOn ? 286 : 429; size: n3.hintOn ? 28 : 32; label: [root.t("Level: Easy"), root.t("Level: Medium"), root.t("Level: Hard")][n3.level]
              onClicked: { n3.level = (n3.level + 1) % 3; n3.save() } }
    }
}
