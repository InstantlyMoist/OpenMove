import QtQuick
import "Konane.js" as K
Item {
    id: kn
    property var b: K.start()
    property string phase: "open"       // "open" (you remove a centre stone), "play"
    property string turn: "b"           // in play: "b" = you (move first), "w" = tablet
    property int sel: -1
    property var last: null             // last jump {from, over, to}
    property int level: 1               // 0 easy, 1 medium, 2 hard
    property var rec: [0, 0]            // wins, losses
    property bool thinking: false
    property string result: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: kn.clearHint() }
    function showHint() {
        if (thinking || result !== "") return
        var h = null, t = ""
        if (phase === "open") {
            var o = K.openingBlack(b); if (!o.length || b.filter(function(x) { return x === "" }).length) return
            h = { from: o[0], over: -1, to: -1 }
            t = root.t("Hint: remove the marked centre stone. The other one is just as good.")
        } else if (phase === "play" && turn === "b") {
            var r = K.hint(b); if (!r) return
            h = r.m; t = root.t("Hint: jump the dark-ringed stone over the red-ringed stone.") + " " + root.t(r.why)
        } else return
        if (!hintMv) hints++
        hintMv = h; hintText = t; hintT.restart()
    }
    onBChanged: clearHint()
    onSelChanged: clearHint()
    readonly property var legal: result === "" && phase === "play" && turn === "b" ? K.moves(b, "b") : []
    readonly property var targets: sel < 0 ? [] : legal.filter(function(m) { return m.from === sel })
    readonly property var openSquares: result === "" && phase === "open" ? K.openingBlack(b) : []

    function save() {
        sys.writeData("konane", JSON.stringify({ b: b, phase: phase, turn: turn, last: last, level: level, rec: rec, result: result }))
    }
    function finish(text, idx) {
        result = text; sel = -1; thinking = false
        var r = rec.slice(); r[idx]++; rec = r
        save()
    }
    function removeOpening(i) {
        // you remove a black centre stone; the tablet then removes a white stone beside the gap
        var nb = b.slice(); nb[i] = ""; b = nb
        phase = "open_w"; thinking = true; ai.start(); save()
    }
    function tapStone(i) {
        if (result !== "" || thinking) return
        if (phase === "open") {
            if (K.openingBlack(b).indexOf(i) >= 0 && b.filter(function(x) { return x === "" }).length === 0) removeOpening(i)
            return
        }
        if (phase !== "play" || turn !== "b") return
        var hit = targets.filter(function(m) { return m.to === i })
        if (sel >= 0 && hit.length) { jump(hit[0]); return }
        sel = legal.some(function(m) { return m.from === i }) ? i : -1
    }
    function jump(m) {
        b = K.apply(b, m); last = m; sel = -1
        if (!K.moves(b, "w").length) return finish("You win!", 0)
        turn = "w"; thinking = true; ai.start(); save()
    }
    function aiStep() {
        thinking = false
        if (phase === "open_w") {
            var nb = b.slice()
            var opts = K.openingWhite(b)
            if (!opts.length) return
            nb[opts[Math.floor(Math.random() * opts.length)]] = ""
            b = nb
            phase = "play"; turn = "b"; save()
            if (!K.moves(b, "b").length) finish("Tablet wins", 1)
            return
        }
        var m = K.choose(b, "w", [1, 2, 4][level], level === 0 ? 4 : 0)
        if (!m) return finish("You win!", 0)
        b = K.apply(b, m); last = m
        if (!K.moves(b, "b").length) return finish("Tablet wins", 1)
        turn = "b"; save()
    }
    function reset() {
        ai.stop()
        b = K.start(); phase = "open"; turn = "b"; sel = -1; last = null; result = ""; thinking = false; hints = 0; clearHint()
        save()
    }
    Timer { id: ai; interval: 500; onTriggered: kn.aiStep() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("konane") || "null")
            if (o && o.b && o.b.length === 64) {
                b = o.b; phase = o.phase; turn = o.turn; last = o.last; level = o.level; rec = o.rec || [0, 0]; result = o.result || ""
                if (result === "" && (phase === "open_w" || turn === "w" && phase === "play")) { thinking = true; ai.start() }
            }
        } catch (e) {}
    }
    Component.onDestruction: ai.stop()

    // t: "You win!"
    // t: "Tablet wins"
    AppHeader { id: hd; title: root.t("Konane"); note: kn.hints > 0 && kn.result === "You win!" ? (kn.hints === 1 ? root.t("W %1 · L %2 · 1 HINT", kn.rec[0], kn.rec[1]) : root.t("W %1 · L %2 · %3 HINTS", kn.rec[0], kn.rec[1], kn.hints)) : root.t("W %1 · L %2", kn.rec[0], kn.rec[1]) }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#777"; text: root.t("Hawaiian checkers · you are black and move first") }
    Item {
        id: board
        y: hd.y + hd.height + 64; width: 858; height: 858
        Repeater {
            model: 64
            Rectangle {
                id: cell
                readonly property int r: Math.floor(index / 8)
                readonly property int c: index % 8
                readonly property string p: kn.b[index] || ""
                readonly property bool isTarget: kn.targets.some(function(m) { return m.to === index })
                readonly property bool isOver: kn.targets.some(function(m) { return m.over === index })
                readonly property bool isOpen: kn.openSquares.indexOf(index) >= 0
                readonly property bool onLast: kn.last !== null && (kn.last.from === index || kn.last.to === index)
                x: c * 107.25; y: r * 107.25; width: 107.25; height: 107.25
                color: onLast ? "#cfe0f7" : (r + c) % 2 === 0 ? "#f0f0ec" : "#d0d0cc"
                border.width: kn.sel === index || cell.isOpen ? 7 : 1
                border.color: kn.sel === index ? root.accent : cell.isOpen ? root.blue : "#999"
                Rectangle {
                    visible: cell.p !== ""
                    anchors.centerIn: parent; width: 78; height: 78; radius: 39
                    color: cell.p === "b" ? "#1c1c1c" : "white"
                    border.width: 4; border.color: "black"
                }
                Rectangle { visible: cell.isOver; anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: "transparent"; border.width: 6; border.color: root.accent }
                Rectangle { visible: cell.isTarget && cell.p === ""; anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: root.green }
                Rectangle { visible: kn.hintMv !== null && (kn.hintMv.from === index || kn.hintMv.to === index); anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 8
                            border.color: kn.hintMv !== null && kn.hintMv.from === index ? (kn.hintMv.to < 0 ? root.accent : "black") : root.accent }
                Rectangle { visible: kn.hintMv !== null && kn.hintMv.over === index; anchors.centerIn: parent; width: 92; height: 92; radius: 46; color: "transparent"; border.width: 8; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: kn.tapStone(index) }
            }
        }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(40); font.weight: Font.DemiBold
            color: kn.result === "You win!" ? root.green : kn.result !== "" ? root.accent : "black"
            text: kn.result !== "" ? root.t(kn.result)
                  : kn.phase === "open" ? root.t("Opening: tap a blue-ringed black stone to remove it")
                  : kn.thinking ? root.t("Tablet is thinking…")
                  : kn.sel >= 0 ? root.t("Tap a green dot to jump there") : root.t("Your jump: tap one of your black stones") }
    Serif { anchors.top: st.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(kn.hintText ? 32 : 26); color: kn.hintText ? "black" : "#777"; wrapMode: Text.WordWrap
            text: kn.hintText ? kn.hintText : root.t("Black %1 jumps · White %2 jumps · red ring = stone taken", K.moves(kn.b, "b").length, K.moves(kn.b, "w").length) }
    Row {
        anchors.bottom: parent.bottom; width: 858; spacing: kn.hintOn ? 9 : 12
        Btn { width: kn.hintOn ? 280 : 423; label: root.t("New game"); filled: kn.result !== ""; onClicked: kn.reset() }
        Btn { width: 280; visible: kn.hintOn; label: root.t("Hint"); dim: kn.thinking || kn.result !== "" || !(kn.phase === "open" || (kn.phase === "play" && kn.turn === "b")); onClicked: kn.showHint() }
        Btn { width: kn.hintOn ? 280 : 423; size: kn.hintOn ? 28 : 32; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][kn.level])
              onClicked: { kn.level = (kn.level + 1) % 3; kn.save() } }
    }
}
