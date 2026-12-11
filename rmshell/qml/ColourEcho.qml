import QtQuick
Item {
    id: ce
    readonly property var pal: ["#d4141c", "#1f5fbf", "#178a3c", "#e09a00"]
    readonly property var tint: ["#f7d0d2", "#cfe0f7", "#d6eedc", "#fbe8bf"]
    readonly property var names: ["Red", "Blue", "Green", "Amber"]   // t: "Red"  // t: "Blue"  // t: "Green"  // t: "Amber"
    property var seq: []          // the full sequence so far
    property int pos: 0           // how many pads of seq the player has repeated this round
    property int lit: -1          // pad currently lit (-1 none)
    property int tick: 0          // step counter while the sequence is shown
    property string phase: "idle" // idle / show / input / pause / over
    property int best: 0          // longest sequence ever completed
    property string msg: root.t("Repeat the colours. Each round adds one more.")

    function save() { sys.writeData("colourecho", JSON.stringify({ best: best })) }
    function start() {
        seq = [Math.floor(Math.random() * 4)]
        pos = 0
        begin()
    }
    function begin() {
        phase = "show"; tick = 0; lit = -1
        msg = seq.length === 1 ? root.t("Watch: 1 colour") : root.t("Watch: %1 colours", seq.length)
        showTimer.start()
    }
    function flash(p) { lit = p; flashOff.restart() }
    function tap(p) {
        if (phase !== "input") return
        flash(p)
        if (p !== seq[pos]) {
            phase = "over"
            var got = seq.length - 1
            if (got > best) { best = got; save() }
            msg = got === 1 ? root.t("Wrong colour. You reached 1 colour.") : root.t("Wrong colour. You reached %1 colours.", got)
            return
        }
        pos++
        if (pos === seq.length) {
            if (seq.length > best) { best = seq.length; save() }
            seq = seq.concat([Math.floor(Math.random() * 4)])
            pos = 0; phase = "pause"
            msg = root.t("Correct! Next round…")
            roundTimer.restart()
        } else msg = root.t("Keep going: %1 left to repeat", seq.length - pos)
    }
    Timer {
        id: showTimer; interval: 350; repeat: true
        onTriggered: {
            if (ce.tick >= ce.seq.length * 2) {
                stop(); ce.lit = -1; ce.phase = "input"; ce.pos = 0
                ce.msg = root.t("Your turn: repeat the sequence")
                return
            }
            ce.lit = ce.tick % 2 === 0 ? ce.seq[ce.tick / 2] : -1
            ce.tick++
        }
    }
    Timer { id: flashOff; interval: 300; onTriggered: ce.lit = -1 }
    Timer { id: roundTimer; interval: 900; onTriggered: ce.begin() }
    Component.onCompleted: {
        try { best = JSON.parse(sys.readData("colourecho") || "{}").best || 0 } catch (e) {}
    }
    Component.onDestruction: { showTimer.stop(); roundTimer.stop(); flashOff.stop() }

    AppHeader { id: hd; title: root.t("Colour Echo"); note: root.t("BEST %1", ce.best) }
    Serif { id: sl; anchors.top: hd.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(50); font.weight: Font.DemiBold
            color: ce.phase === "over" ? root.accent : ce.phase === "input" ? root.blue : "black"
            text: ce.phase === "idle" ? root.t("Ready?") : ce.msg }
    Serif { id: cnt; anchors.top: sl.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(30); color: "#555"
            text: ce.phase === "idle" ? root.t("Press Start to play") : ce.phase === "input" ? root.t("Sequence length %1 · %2 repeated", ce.seq.length, ce.pos) : root.t("Sequence length %1", ce.seq.length) }
    Grid {
        id: pads; anchors.top: cnt.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
        columns: 2; spacing: 18
        Repeater {
            model: 4
            Rectangle {
                readonly property bool isLit: ce.lit === index
                width: 390; height: 390; radius: 48
                color: isLit ? ce.pal[index] : ce.tint[index]
                border.width: 6; border.color: isLit ? "black" : ce.pal[index]
                Text { anchors.centerIn: parent; text: root.t(ce.names[index]); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                       color: parent.isLit ? "white" : "#222" }
                MouseArea { anchors.fill: parent; onClicked: ce.tap(index) }
            }
        }
    }
    Serif { anchors.top: pads.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(30); color: "#777"
            text: root.t("Tap the colours in the same order they flashed") }
    Btn { anchors.bottom: parent.bottom; width: 858
          label: ce.phase === "idle" ? root.t("Start") : ce.phase === "over" ? root.t("Play again") : root.t("Restart")
          filled: ce.phase === "idle" || ce.phase === "over"
          onClicked: { showTimer.stop(); roundTimer.stop(); ce.lit = -1; ce.start() } }
}
