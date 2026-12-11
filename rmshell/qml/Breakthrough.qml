import QtQuick
import "Breakthrough.js" as B
Item {
    id: bt
    property var b: B.start()
    property string turn: "w"           // "w" = you (moving up), "b" = tablet (moving down)
    property int sel: -1
    property var last: null
    property int level: 1               // 0 easy, 1 medium, 2 hard
    property var rec: [0, 0]            // wins, losses
    property bool thinking: false
    property string result: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: bt.clearHint() }
    function showHint() {
        if (thinking || result !== "" || turn !== "w") return
        var r = B.hint(b); if (!r) return
        if (!hintMv) hints++
        hintMv = r.m; hintText = root.t("Hint: move the dark-ringed pawn to the red-ringed square. %1", root.t(r.why)); hintT.restart()
    }
    onBChanged: clearHint()
    onSelChanged: clearHint()
    readonly property var legal: result === "" && turn === "w" ? B.legal(b, "w") : []
    readonly property var targets: sel < 0 ? [] : legal.filter(function(m) { return m.from === sel })

    function save() {
        sys.writeData("breakthrough", JSON.stringify({ b: b, turn: turn, level: level, last: last, rec: rec, result: result }))
    }
    function finish(text, idx) {
        result = text; sel = -1; thinking = false
        var r = rec.slice(); r[idx]++; rec = r
        save()
    }
    function afterMove(side, m) {
        b = B.apply(b, m); last = m; sel = -1
        if (B.reachesGoal(m, side)) return side === "w" ? finish("You win!", 0) : finish("Tablet wins", 1)
        var nxt = B.other(side)
        if (!B.legal(b, nxt).length) return side === "w" ? finish("You win!", 0) : finish("Tablet wins", 1)
        turn = nxt
        if (turn === "b") { thinking = true; ai.start() }
        save()
    }
    function play(m) { afterMove("w", m) }
    function aiMove() {
        var m = B.choose(b, "b", [2, 3, 4][level], level === 0 ? 60 : 0)
        thinking = false
        if (!m) return finish("You win!", 0)
        afterMove("b", m)
    }
    function tap(i) {
        if (thinking || result !== "" || turn !== "w") return
        var hit = targets.filter(function(m) { return m.to === i })
        if (sel >= 0 && hit.length) { play(hit[0]); return }
        sel = legal.some(function(m) { return m.from === i }) ? i : -1
    }
    function reset() {
        ai.stop(); b = B.start(); turn = "w"; sel = -1; last = null; result = ""; thinking = false; hints = 0; clearHint()
        save()
    }
    Timer { id: ai; interval: 400; onTriggered: bt.aiMove() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("breakthrough") || "null")
            if (o && o.b && o.b.length === 64) {
                b = o.b; turn = o.turn; level = o.level; last = o.last; rec = o.rec || [0, 0]; result = o.result || ""
                if (result === "" && turn === "b") { thinking = true; ai.start() }
            }
        } catch (e) {}
    }
    Component.onDestruction: ai.stop()

    AppHeader { id: hd; title: root.t("Breakthrough"); note: root.t("W %1 · L %2", bt.rec[0], bt.rec[1]) + (bt.hints > 0 && bt.result === "You win!" ? " · " + (bt.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", bt.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#777"; text: root.t("Reach the far row, or leave the enemy with no move") }
    Item {
        id: board
        y: hd.y + hd.height + 70; width: 858; height: 858
        Repeater {
            model: 64
            Rectangle {
                id: cell
                readonly property int r: Math.floor(index / 8)
                readonly property int c: index % 8
                readonly property string p: bt.b[index] || ""
                readonly property bool onLast: bt.last !== null && (bt.last.from === index || bt.last.to === index)
                readonly property var tm: bt.targets.filter(function(m) { return m.to === index })
                x: c * 107.25; y: r * 107.25; width: 107.25; height: 107.25
                color: onLast ? "#cfe0f7" : (r === 0 ? "#fbf1d6" : (r + c) % 2 === 1 ? "#e4e4e4" : "white")
                border.width: bt.sel === index ? 7 : 1; border.color: bt.sel === index ? root.accent : "#999"
                Rectangle {
                    visible: cell.p !== ""
                    anchors.centerIn: parent; width: 78; height: 78; radius: 39
                    color: cell.p === "w" ? "white" : "#1c1c1c"
                    border.width: 4; border.color: "black"
                }
                Rectangle { visible: cell.tm.length > 0 && cell.p === ""; anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: root.green }
                Rectangle { visible: cell.tm.length > 0 && cell.p === "b"; anchors.fill: parent; anchors.margins: 6; color: "transparent"; border.width: 6; border.color: root.accent }
                Rectangle { visible: bt.hintMv !== null && (bt.hintMv.from === index || bt.hintMv.to === index); anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 7
                            border.color: bt.hintMv !== null && bt.hintMv.from === index ? "black" : root.accent }
                MouseArea { anchors.fill: parent; onClicked: bt.tap(index) }
            }
        }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(46); font.weight: Font.DemiBold
            color: bt.result === "You win!" ? root.green : bt.result !== "" ? root.accent : "black"
            text: bt.result !== "" ? root.t(bt.result) : bt.thinking ? root.t("Tablet is thinking…") : bt.sel >= 0 ? root.t("Tap a green dot to move, a red ring to capture") : root.t("Your move: tap a pawn") }
    // t: "You win!"
    // t: "Tablet wins"
    Serif { anchors.top: st.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(bt.hintText ? 32 : 26); color: bt.hintText ? "black" : "#777"
            text: bt.hintText ? bt.hintText : root.t("You: %1 pawns · Tablet: %2 pawns · top row (shaded) is your goal", B.count(bt.b, "w"), B.count(bt.b, "b")) }
    Row {
        anchors.bottom: parent.bottom; width: 858; spacing: bt.hintOn ? 9 : 12
        Btn { width: bt.hintOn ? 280 : 423; label: root.t("New game"); filled: bt.result !== ""; onClicked: bt.reset() }
        Btn { width: 280; visible: bt.hintOn; label: root.t("Hint"); dim: bt.thinking || bt.result !== "" || bt.turn !== "w"; onClicked: bt.showHint() }
        Btn { width: bt.hintOn ? 280 : 423; size: bt.hintOn ? 28 : 32; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][bt.level])
              onClicked: { bt.level = (bt.level + 1) % 3; bt.save() } }
    }
}
