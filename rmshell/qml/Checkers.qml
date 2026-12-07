import QtQuick
import "Checkers.js" as C
Item {
    id: ck
    property var b: C.start()
    property string turn: "w"           // whose move: "w" = you (white), "b" = tablet
    property int sel: -1                // selected square of yours
    property var trail: []              // squares already visited by the selected piece's jump sequence
    property var last: null             // last move played (for highlight)
    property int level: 1               // 0 easy, 1 medium, 2 hard
    property var rec: [0, 0, 0]         // wins, losses, draws
    property int quiet: 0               // plies since the last capture
    property bool thinking: false
    property string result: ""
    readonly property var legal: result === "" && turn === "w" ? C.legal(b, "w") : []
    readonly property var cands: sel < 0 ? [] : legal.filter(function(m) {
        if (m.from !== sel || m.path.length <= trail.length) return false
        for (var j = 0; j < trail.length; j++) if (m.path[j] !== trail[j]) return false
        return true })
    readonly property var targets: cands.map(function(m) { return m.path[trail.length] })
    readonly property bool mustCapture: legal.length > 0 && legal[0].caps.length > 0

    function save() {
        sys.writeData("checkers", JSON.stringify({ b: b, turn: turn, level: level, rec: rec, quiet: quiet, last: last, result: result }))
    }
    function finish(text, idx) {
        result = text
        var r = rec.slice(); r[idx]++; rec = r
        thinking = false; sel = -1; trail = []
        save()
    }
    function afterMove(side) {
        var nxt = C.legal(b, side === "w" ? "b" : "w")
        if (quiet >= 80) return finish("Draw: 40 moves without a capture", 2)
        if (!nxt.length) return side === "w" ? finish("You win!", 0) : finish("Tablet wins", 1)
        turn = side === "w" ? "b" : "w"
        if (turn === "b") { thinking = true; ai.start() }
        save()
    }
    function play(m, side) {
        var wasMan = !C.isKing(b[m.from])
        var nb = C.apply(b, m)
        var end = m.path[m.path.length - 1]
        var promoted = wasMan && C.isKing(nb[end])
        b = nb; last = m; sel = -1; trail = []
        quiet = m.caps.length || promoted ? 0 : quiet + 1
        afterMove(side)
    }
    function tap(i) {
        if (thinking || result !== "" || turn !== "w") return
        if (sel >= 0) {
            var hit = cands.filter(function(m) { return m.path[trail.length] === i })
            if (hit.length) {
                var done = hit.filter(function(m) { return m.path.length === trail.length + 1 })
                if (done.length) play(done[0], "w")
                else trail = trail.concat([i])
                return
            }
        }
        if (C.owner(b[i]) === "w" && legal.some(function(m) { return m.from === i })) { sel = i; trail = [i] }
        else { sel = -1; trail = [] }
    }
    function aiMove() {
        var m = C.choose(b, "b", [2, 4, 6][level], level === 0 ? 90 : 0)
        thinking = false
        if (!m) return finish("You win!", 0)
        var wasMan = !C.isKing(b[m.from])
        var nb = C.apply(b, m)
        var promoted = wasMan && C.isKing(nb[m.path[m.path.length - 1]])
        b = nb; last = m
        quiet = m.caps.length || promoted ? 0 : quiet + 1
        afterMove("b")
    }
    function reset() {
        b = C.start(); turn = "w"; sel = -1; trail = []; last = null; quiet = 0; result = ""; thinking = false
        save()
    }
    Timer { id: ai; interval: 400; onTriggered: ck.aiMove() }
    Component.onCompleted: {
        try {
            var o = JSON.parse(sys.readData("checkers") || "null")
            if (o && o.b && o.b.length === 64) {
                b = o.b; turn = o.turn; level = o.level; rec = o.rec || [0, 0, 0]; quiet = o.quiet || 0; last = o.last; result = o.result || ""
                if (result === "" && turn === "b") { thinking = true; ai.start() }
            }
        } catch (e) {}
    }
    Component.onDestruction: ai.stop()

    AppHeader { id: hd; title: "Checkers"; note: "W " + ck.rec[0] + " · L " + ck.rec[1] + " · D " + ck.rec[2] }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 28; color: "#777"; text: "English draughts · you are white, moving up · captures are mandatory" }
    Item {
        id: board
        y: hd.y + hd.height + 70; width: 858; height: 858
        Repeater {
            model: 64
            Rectangle {
                id: cell
                readonly property int r: Math.floor(index / 8)
                readonly property int c: index % 8
                readonly property bool dark: (r + c) % 2 === 1
                readonly property string p: ck.b[index] || ""
                readonly property bool onLast: ck.last !== null && ck.last.path.indexOf(index) >= 0
                readonly property bool isTarget: ck.targets.indexOf(index) >= 0
                x: c * 107.25; y: r * 107.25; width: 107.25; height: 107.25
                color: !dark ? "white" : onLast ? "#e9dca8" : "#a3a3a3"
                border.width: ck.sel === index ? 7 : 0; border.color: root.accent
                Rectangle {
                    visible: cell.p !== ""
                    anchors.centerIn: parent; width: 80; height: 80; radius: 40
                    color: cell.p.toLowerCase() === "w" ? "white" : "#1c1c1c"
                    border.width: 4; border.color: "black"
                    Text { anchors.centerIn: parent; visible: C.isKing(cell.p); text: "♛"; font.family: "DejaVu Sans"; font.pixelSize: 46
                           color: cell.p === "W" ? root.amber : "#f2c200" }
                }
                Rectangle { visible: cell.isTarget; anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: root.green }
                MouseArea { anchors.fill: parent; onClicked: ck.tap(index) }
            }
        }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 46; font.weight: Font.DemiBold
            color: ck.result === "You win!" ? root.green : ck.result !== "" ? root.accent : ck.mustCapture ? root.accent : "black"
            text: ck.result !== "" ? ck.result : ck.thinking ? "Tablet is thinking…" : ck.mustCapture ? "You must capture" : "Your move" }
    Serif { anchors.top: st.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: 26; color: "#777"
            text: ck.sel >= 0 ? "Tap a green dot to move there. Multi-jumps: tap each landing square in turn." : "Tap a piece of yours to select it." }
    Row {
        anchors.bottom: parent.bottom; width: 858; spacing: 12
        Btn { width: 423; label: "New game"; filled: ck.result !== ""; onClicked: ck.reset() }
        Btn { width: 423; label: "Level: " + ["Easy", "Medium", "Hard"][ck.level]
              onClicked: { ck.level = (ck.level + 1) % 3; ck.save() } }
    }
}
