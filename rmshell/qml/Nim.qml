import QtQuick
import "Nim.js" as N
Item {
    id: nm
    property var heaps: [3, 5, 7]
    property bool misere: false
    property int level: 2               // 0 easy, 1 medium, 2 hard (hard plays perfectly)
    property string turn: "you"         // "you" or "tablet"
    property var pend: null             // pending {heap, take} chosen by tapping a stone
    property var last: null             // last move {heap, take, who}
    property var hint: null             // marked move {heap, take}; heap -1 = no winning move exists
    property string hintText: ""
    property int hints: 0
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    function clearHint() { hint = null; hintText = ""; hintT.stop() }
    property string winner: ""          // "you", "tablet" or ""
    property var rec: [0, 0]            // wins, losses against the tablet
    property bool thinking: false

    function save() {
        sys.writeData("nim", JSON.stringify({ heaps: heaps, misere: misere, level: level, turn: turn, last: last, winner: winner, rec: rec }))
    }
    function commit(m, who) {
        heaps = N.apply(heaps, m)
        last = { heap: m.heap, take: m.take, who: who }
        pend = null; clearHint()
        if (N.total(heaps) === 0) {
            // whoever took the last object wins in normal play and loses in misere play
            var youWin = misere ? who === "tablet" : who === "you"
            winner = youWin ? "you" : "tablet"
            var r = rec.slice(); r[youWin ? 0 : 1]++; rec = r
            turn = ""
        } else {
            turn = who === "you" ? "tablet" : "you"
            if (turn === "tablet") { thinking = true; ai.start() }
        }
        save()
    }
    function tapStone(i, k) {
        if (winner !== "" || turn !== "you" || thinking) return
        clearHint()
        var take = heaps[i] - k
        if (pend && pend.heap === i && pend.take === take) commit(pend, "you")
        else pend = { heap: i, take: take }
    }
    function confirm() { if (pend && winner === "" && turn === "you") commit(pend, "you") }
    function aiMove() {
        var m = null
        if (level === 2 || (level === 1 && Math.random() < 0.7)) m = N.perfectMove(heaps, misere)
        if (!m) m = N.randomMove(heaps)
        thinking = false
        commit(m, "tablet")
    }
    function newGame() {
        ai.stop()
        var h = [], n = 3 + Math.floor(Math.random() * 2)
        for (var i = 0; i < n; i++) h.push(1 + Math.floor(Math.random() * 7))
        heaps = h; pend = null; last = null; clearHint(); hints = 0; winner = ""; thinking = false
        turn = Math.random() < 0.5 ? "you" : "tablet"
        if (turn === "tablet") { thinking = true; ai.start() }
        save()
    }
    function showHint() {
        if (winner !== "" || turn !== "you") return
        var r = N.hint(heaps, misere)
        if (!hint) hints++
        hint = r.m ? r.m : { heap: -1, take: 0 }
        hintText = r.m ? root.t("Hint: take %1 from heap %2. %3", r.m.take, r.m.heap + 1, root.t(r.why)) : root.t(r.why)
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: nm.clearHint() }
    Timer { id: ai; interval: 900; onTriggered: nm.aiMove() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("nim") || "null")
            if (o && o.heaps) {
                heaps = o.heaps; misere = !!o.misere; level = o.level; turn = o.turn; last = o.last; winner = o.winner || ""; rec = o.rec || [0, 0]
                if (winner === "" && turn === "tablet") { thinking = true; ai.start() }
            } else newGame()
        } catch (e) { newGame() }
    }
    Component.onDestruction: ai.stop()

    AppHeader { id: hd; title: root.t("Nim"); note: root.t("W %1 · L %2", nm.rec[0], nm.rec[1]) + (nm.hints > 0 && nm.winner === "you" ? " · " + (nm.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", nm.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#777"
            text: nm.misere ? root.t("Misère: taking the last object LOSES") : root.t("Normal: taking the last object WINS") }
    Column {
        id: heapCol; anchors.top: sub.bottom; anchors.topMargin: 26; x: 0; width: 858; spacing: 18
        Repeater {
            model: 4
            Column {
                id: row
                readonly property int hi: index
                readonly property int cnt: nm.heaps[hi] || 0
                visible: hi < nm.heaps.length
                width: 858; spacing: 6
                Caps { text: root.t("HEAP %1 · %2", row.hi + 1, row.cnt); color: (nm.pend && nm.pend.heap === row.hi) || (nm.hint && nm.hint.heap === row.hi) ? root.accent : "#777" }
                Item {
                    width: 858; height: 96
                    Repeater {
                        model: 9
                        Rectangle {
                            id: stone
                            readonly property int k: index
                            readonly property bool here: k < row.cnt
                            readonly property bool doomed: nm.pend !== null && nm.pend.heap === row.hi && k >= row.cnt - nm.pend.take
                            readonly property bool hinted: nm.hint !== null && nm.hint.heap === row.hi && k >= row.cnt - nm.hint.take
                            visible: here
                            x: k * 95; y: 6; width: 84; height: 84; radius: 42
                            color: doomed ? "#f7d0d2" : hinted ? "#fbe8bf" : "#1c1c1c"
                            border.width: doomed || hinted ? 7 : 2; border.color: doomed || hinted ? root.accent : "black"
                            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: nm.tapStone(row.hi, stone.k) }
                        }
                    }
                }
            }
        }
    }
    Serif { id: st; anchors.top: heapCol.bottom; anchors.topMargin: 36; width: 858; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(48); font.weight: Font.DemiBold
            color: nm.winner === "you" ? root.green : nm.winner === "tablet" ? root.accent : "black"
            text: nm.winner === "you" ? root.t("You win!") : nm.winner === "tablet" ? root.t("Tablet wins") : nm.thinking ? root.t("Tablet is thinking…")
                  : nm.pend ? root.t("Take %1 from heap %2?", nm.pend.take, nm.pend.heap + 1) : root.t("Your move: tap a stone") }
    Serif { anchors.top: st.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(30); color: "#666"
            text: (nm.last ? (nm.last.who === "you" ? root.t("You took %1 from heap %2", nm.last.take, nm.last.heap + 1) : root.t("Tablet took %1 from heap %2", nm.last.take, nm.last.heap + 1)) : "")
                  + (nm.hintText ? (nm.last ? "\n" : "") + nm.hintText : "") }
    Column {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24; width: 858; spacing: 14
        Btn { width: 858; label: nm.pend ? root.t("Take %1", nm.pend.take) : root.t("Take"); filled: nm.pend !== null && nm.winner === "" && nm.turn === "you"
              dim: !(nm.pend !== null && nm.winner === "" && nm.turn === "you"); onClicked: nm.confirm() }
        Row {
            spacing: 0
            Btn { width: 286; visible: nm.hintOn; label: root.t("Hint"); dim: nm.winner !== "" || nm.turn !== "you"; onClicked: nm.showHint() }
            Btn { width: nm.hintOn ? 286 : 429; label: root.t("New game"); filled: nm.winner !== ""; onClicked: nm.newGame() }
            Btn { width: nm.hintOn ? 286 : 429; label: nm.misere ? root.t("Misère") : root.t("Normal"); onClicked: { nm.misere = !nm.misere; nm.newGame() } }
        }
        Btn { width: 858; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][nm.level]); onClicked: { nm.level = (nm.level + 1) % 3; nm.save() } }
    }
}
