import QtQuick
import "Walls.js" as W
Item {
    id: wl
    property var st: W.start()
    property string turn: "a"           // "a" = you (bottom, goal: top row), "b" = tablet
    property bool wallMode: false       // false: move your pawn, true: place a wall
    property var pend: null             // pending wall {kind, r, c}
    property int orient: 0              // 0 horizontal, 1 vertical (for the next wall tapped)
    property int level: 1               // 0 easy, 1 medium, 2 hard
    property var rec: [0, 0]            // wins, losses
    property bool thinking: false
    property string result: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null                 // {type:"move", to} or {type:"wall", kind, r, c}
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    function showHint() {
        if (result !== "" || turn !== "a" || thinking) return
        var r = W.hint(st); if (!r) return
        if (!hintMv) hints++
        hintMv = r.m
        hintText = r.m.type === "move" ? root.t("Hint: step to the ringed square. %1", root.t(r.why))
                   : r.m.kind === 0 ? root.t("Hint: place the marked flat wall (Wall mode). %1", root.t(r.why))
                   : root.t("Hint: place the marked upright wall (Wall mode). %1", root.t(r.why))
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: wl.clearHint() }
    onStChanged: clearHint()
    onPendChanged: clearHint()
    onWallModeChanged: clearHint()
    readonly property real cell: 858 / 9
    readonly property var targets: result === "" && turn === "a" && !wallMode ? W.pawnMoves(st, st.pa, st.pb) : []
    readonly property bool pendOk: pend !== null && st.wa > 0 && W.canPlace(st, pend.kind, pend.r, pend.c)

    function save() {
        sys.writeData("walls", JSON.stringify({ st: st, turn: turn, level: level, rec: rec, result: result }))
    }
    // result strings are stored and shown through root.t:
    // t: "You win!"  // t: "Tablet wins"
    function finish(text, idx) {
        result = text; thinking = false; pend = null
        var r = rec.slice(); r[idx]++; rec = r
        save()
    }
    function afterMove(side) {
        var w = W.won(st)
        if (w === "a") return finish("You win!", 0)
        if (w === "b") return finish("Tablet wins", 1)
        turn = side === "a" ? "b" : "a"
        if (turn === "b") { thinking = true; ai.start() }
        save()
    }
    function tapSquare(s) {
        if (result !== "" || turn !== "a" || thinking || wallMode) return
        if (targets.indexOf(s) < 0) return
        st = W.apply(st, { type: "move", to: s }, "a")
        afterMove("a")
    }
    function tapBoard(x, y) {
        if (result !== "" || turn !== "a" || thinking || !wallMode) return
        var r = Math.round(y / cell) - 1, c = Math.round(x / cell) - 1
        if (r < 0 || r > 7 || c < 0 || c > 7) return
        pend = { kind: orient, r: r, c: c }
    }
    function placePending() {
        if (!pendOk) return
        st = W.apply(st, { type: "wall", kind: pend.kind, r: pend.r, c: pend.c }, "a")
        pend = null; wallMode = false
        afterMove("a")
    }
    function aiMove() {
        var m = W.choose(st, "b", level, Math.random)
        thinking = false
        if (!m) return finish("You win!", 0)
        st = W.apply(st, m, "b")
        afterMove("b")
    }
    function reset() {
        st = W.start(); turn = "a"; wallMode = false; pend = null; result = ""; thinking = false; hints = 0; clearHint(); ai.stop()
        save()
    }
    Timer { id: ai; interval: 500; onTriggered: wl.aiMove() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("walls") || "null")
            if (o && o.st && o.st.H && o.st.H.length === 64) {
                st = o.st; turn = o.turn; level = o.level; rec = o.rec || [0, 0]; result = o.result || ""
                if (result === "" && turn === "b") { thinking = true; ai.start() }
            }
        } catch (e) {}
    }
    Component.onDestruction: ai.stop()

    AppHeader { id: hd; title: root.t("Walls"); note: root.t("W %1 · L %2", wl.rec[0], wl.rec[1]) + (wl.hints > 0 && wl.result === "You win!" ? " · " + (wl.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", wl.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(28); color: "#777"; text: root.t("Race your pawn to the top row. Walls slow, never block.") }
    Item {
        id: board
        y: hd.y + hd.height + 64; width: 858; height: 858
        Repeater {
            model: 81
            Rectangle {
                readonly property int r: Math.floor(index / 9)
                readonly property int c: index % 9
                readonly property bool tgt: wl.targets.indexOf(index) >= 0
                x: c * wl.cell; y: r * wl.cell; width: wl.cell; height: wl.cell
                color: tgt ? "#d6eedc" : "#f6f6f2"
                border.width: 1; border.color: "#9a9a9a"
                Rectangle { visible: parent.tgt; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: root.green }
                Rectangle { visible: wl.hintMv !== null && wl.hintMv.type === "move" && wl.hintMv.to === index; anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 8; border.color: root.accent }
                Rectangle { visible: wl.st.pa === index; anchors.centerIn: parent; width: 60; height: 60; radius: 30
                            color: "#111"; border.width: 3; border.color: "black" }
                Rectangle { visible: wl.st.pb === index; anchors.centerIn: parent; width: 60; height: 60; radius: 30
                            color: root.accent; border.width: 3; border.color: "black" }
            }
        }
        Repeater {
            model: 64
            Rectangle {
                readonly property int r: Math.floor(index / 8)
                readonly property int c: index % 8
                visible: wl.st.H[index]
                x: c * wl.cell + 6; y: (r + 1) * wl.cell - 9; width: 2 * wl.cell - 12; height: 18; radius: 4
                color: "#222"
            }
        }
        Repeater {
            model: 64
            Rectangle {
                readonly property int r: Math.floor(index / 8)
                readonly property int c: index % 8
                visible: wl.st.V[index]
                x: (c + 1) * wl.cell - 9; y: r * wl.cell + 6; width: 18; height: 2 * wl.cell - 12; radius: 4
                color: "#222"
            }
        }
        Rectangle {
            visible: wl.pend !== null && wl.wallMode
            color: wl.pendOk ? "#7fb08f" : "#e9a0a4"; radius: 4
            x: wl.pend === null ? 0 : wl.pend.kind === 0 ? wl.pend.c * wl.cell + 6 : (wl.pend.c + 1) * wl.cell - 9
            y: wl.pend === null ? 0 : wl.pend.kind === 0 ? (wl.pend.r + 1) * wl.cell - 9 : wl.pend.r * wl.cell + 6
            width: wl.pend !== null && wl.pend.kind === 1 ? 18 : 2 * wl.cell - 12
            height: wl.pend !== null && wl.pend.kind === 1 ? 2 * wl.cell - 12 : 18
        }
        Rectangle {
            visible: wl.hintMv !== null && wl.hintMv.type === "wall"
            color: "#f2c200"; radius: 4; border.width: 5; border.color: root.accent
            x: wl.hintMv === null || wl.hintMv.type !== "wall" ? 0 : wl.hintMv.kind === 0 ? wl.hintMv.c * wl.cell + 6 : (wl.hintMv.c + 1) * wl.cell - 9
            y: wl.hintMv === null || wl.hintMv.type !== "wall" ? 0 : wl.hintMv.kind === 0 ? (wl.hintMv.r + 1) * wl.cell - 9 : wl.hintMv.r * wl.cell + 6
            width: wl.hintMv !== null && wl.hintMv.type === "wall" && wl.hintMv.kind === 1 ? 18 : 2 * wl.cell - 12
            height: wl.hintMv !== null && wl.hintMv.type === "wall" && wl.hintMv.kind === 1 ? 2 * wl.cell - 12 : 18
        }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (wl.wallMode) wl.tapBoard(mouse.x, mouse.y)
                else wl.tapSquare(Math.floor(mouse.y / wl.cell) * 9 + Math.floor(mouse.x / wl.cell))
            }
        }
    }
    Serif { id: st2; anchors.top: board.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(44); font.weight: Font.DemiBold
            color: wl.result === "You win!" ? root.green : wl.result !== "" ? root.accent : "black"
            text: wl.result !== "" ? root.t(wl.result) : wl.thinking ? root.t("Tablet is thinking…")
                  : !wl.wallMode ? root.t("Your move: tap a green square")
                  : wl.pend === null ? root.t("Tap a grid corner to place a wall")
                  : wl.pendOk ? root.t("Tap Place wall to confirm") : root.t("Not allowed here") }
    Serif { anchors.top: st2.bottom; anchors.topMargin: 4; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(wl.hintText ? 32 : 26); color: wl.hintText ? "black" : "#777"
            text: wl.hintText ? wl.hintText : root.t("Your walls %1 · Tablet walls %2", wl.st.wa, wl.st.wb) }
    Column {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 20; width: 858; spacing: 14
        Row {
            Btn { width: 286; label: root.t("Move"); filled: !wl.wallMode; onClicked: { wl.wallMode = false; wl.pend = null } }
            Btn { width: 286; label: root.t("Wall"); filled: wl.wallMode; dim: wl.st.wa === 0; onClicked: { if (wl.st.wa > 0) wl.wallMode = true } }
            Btn { width: 286; label: wl.orient === 0 ? root.t("Flat wall") : root.t("Upright wall"); dim: !wl.wallMode
                  onClicked: { wl.orient = 1 - wl.orient; if (wl.pend) wl.pend = { kind: wl.orient, r: wl.pend.r, c: wl.pend.c } } }
        }
        Row {
            Btn { width: wl.hintOn ? 286 : 429; label: root.t("Place wall"); filled: wl.pendOk; dim: !wl.pendOk; onClicked: wl.placePending() }
            Btn { width: 286; visible: wl.hintOn; label: root.t("Hint"); dim: wl.result !== "" || wl.turn !== "a" || wl.thinking; onClicked: wl.showHint() }
            Btn { width: wl.hintOn ? 286 : 429; size: wl.hintOn ? 28 : 32; label: [root.t("Level: Easy"), root.t("Level: Medium"), root.t("Level: Hard")][wl.level]; onClicked: { wl.level = (wl.level + 1) % 3; wl.save() } }
        }
        Btn { width: 858; label: root.t("New game"); filled: wl.result !== ""; onClicked: wl.reset() }
    }
}
