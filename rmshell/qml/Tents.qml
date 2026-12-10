import QtQuick
import "HintsLogic.js" as HL
import "TentsLib.js" as L
Item {
    id: tw
    property int n: 6
    property var trees: []
    property var rows: []
    property var cols: []
    property var st: []              // per cell: 0 empty, 1 tent, 2 grass (marked empty)
    property var res: ({})
    property string msg: ""
    property bool solved: false
    property bool showErr: true
    property real startT: 0
    property var rec: ({})
    readonly property var sizes: [6, 8, 10]
    readonly property int cs: Math.floor(768 / n)
    readonly property int bx: 90 + Math.floor((768 - cs * n) / 2)
    readonly property int by: 330

    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HL.tents(tw.n, tw.trees, tw.rows, tw.cols, tw.st)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = h.text
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: tw.clearHint() }
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onStChanged: clearHint()
    function save() { sys.writeData("tents", JSON.stringify(rec)) }
    function secText(s) { return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2) }
    function tentArr() { var a = []; for (var i = 0; i < n * n; i++) a.push(st[i] === 1 ? 1 : 0); return a }
    function refresh() {
        var r = L.check(n, trees, rows, cols, tentArr())
        res = r
        if (r.ok && !solved) finish()
        msg = solved ? "Solved in " + secText(Math.round((Date.now() - startT) / 1000)) + "!" : (r.msg || "Keep going")
    }
    function finish() {
        solved = true
        var secs = Math.max(1, Math.round((Date.now() - startT) / 1000))
        var r = rec[n] || { solved: 0, best: 0 }
        r = { solved: r.solved + 1, best: (!r.best || secs < r.best) ? secs : r.best }
        var z = {}
        for (var k in rec) z[k] = rec[k]
        z[n] = r
        rec = z
        save()
    }
    function newPuzzle() {
        var p = L.generate(n)
        trees = p.trees; rows = p.rows; cols = p.cols; hints = 0; clearHint()
        st = L.zeros(n * n)
        solved = false
        startT = Date.now()
        refresh()
    }
    function setSize() { n = sizes[(sizes.indexOf(n) + 1) % sizes.length]; newPuzzle() }
    function tap(i) {
        if (solved || trees[i]) return
        var a = st.slice()
        a[i] = (a[i] + 1) % 3
        st = a
        refresh()
    }
    Component.onCompleted: {
        try { rec = JSON.parse(sys.readData("tents") || "{}") } catch (e) { rec = {} }
        newPuzzle()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
    }

    AppHeader {
        id: hd; title: "Tents"
        note: (tw.solved && tw.hints ? tw.hints + " HINT" + (tw.hints > 1 ? "S" : "") + " · " : "") + "BEST " + (rec[tw.n] ? tw.secText(rec[tw.n].best) : "–")
    }
    Serif {
        id: sub; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
        font.pixelSize: root.fs(34); color: tw.solved ? root.green : tw.hintText ? "black" : (tw.msg === "Keep going" || tw.msg === "Every tree needs a tent" ? "#555" : root.accent)
        text: tw.hintText ? tw.hintText : tw.msg
    }
    Serif {
        anchors.top: sub.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: root.fs(26); color: "#777"
        text: "Tap: tent → grass dot → empty.  Every tree gets one tent."
    }
    // column clues
    Repeater {
        model: tw.n
        Text {
            x: tw.bx + index * tw.cs; y: tw.by - 80; width: tw.cs; height: 70
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold
            color: !tw.showErr ? "black" : (tw.res.colCnt && tw.res.colCnt[index] > tw.cols[index] ? root.accent : (tw.res.colCnt && tw.res.colCnt[index] === tw.cols[index] ? "#999" : "black"))
            text: tw.cols[index] !== undefined ? tw.cols[index] : ""
        }
    }
    // row clues
    Repeater {
        model: tw.n
        Text {
            x: 0; y: tw.by + index * tw.cs; width: tw.bx - 14; height: tw.cs
            horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
            font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold
            color: !tw.showErr ? "black" : (tw.res.rowCnt && tw.res.rowCnt[index] > tw.rows[index] ? root.accent : (tw.res.rowCnt && tw.res.rowCnt[index] === tw.rows[index] ? "#999" : "black"))
            text: tw.rows[index] !== undefined ? tw.rows[index] : ""
        }
    }
    Item {
        id: board
        x: tw.bx; y: tw.by; width: tw.cs * tw.n; height: tw.cs * tw.n
        Repeater {
            model: tw.n * tw.n
            Rectangle {
                readonly property int sv: tw.st[index] || 0
                readonly property bool isTree: (tw.trees[index] || 0) === 1
                readonly property bool err: tw.showErr && ((tw.res.bad && tw.res.bad[index]) || 0) === 1
                x: (index % tw.n) * tw.cs; y: Math.floor(index / tw.n) * tw.cs
                width: tw.cs; height: tw.cs
                color: isTree ? "#d6eedc" : (sv === 1 ? "#fbe8bf" : "white")
                border.width: err ? 8 : 2
                border.color: err ? root.accent : "#777"
                Text {
                    visible: parent.isTree
                    anchors.centerIn: parent; text: "♣"
                    font.family: "DejaVu Sans"; font.pixelSize: Math.floor(tw.cs * 0.6)
                    color: root.green
                }
                Text {
                    visible: parent.sv === 1
                    anchors.centerIn: parent; text: "▲"
                    font.family: "DejaVu Sans"; font.pixelSize: Math.floor(tw.cs * 0.5)
                    color: "black"
                }
                Rectangle {
                    visible: parent.sv === 2
                    anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: "#777"
                }
                MouseArea { anchors.fill: parent; onClicked: tw.tap(index) }
            Rectangle { visible: tw.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 8; border.color: "black" }
            Rectangle { visible: tw.hintRefs.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 5; border.color: root.blue }
            }
        }
        PenCells { mode: "mark"; cellsX: tw.n; cellsY: tw.n; cellW: tw.cs; cellH: tw.cs
                   testPick: function () { var o = []; for (var i = 0; i < tw.n * tw.n && o.length < 3; i++) if (!tw.trees[i]) o.push(i); return o }
                   onMarked: (c, kind) => {                // tent (dot or scribble), cross = grass dot; the same mark again clears
                       if (tw.solved || tw.trees[c]) return
                       var want = kind === "cross" ? 2 : 1, a = tw.st.slice(); a[c] = a[c] === want ? 0 : want; tw.st = a; tw.refresh() } }
    }
    Row {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Btn { width: 207; label: "New puzzle"; size: 24; filled: tw.solved; onClicked: tw.newPuzzle() }
        Btn { width: 207; label: tw.n + " × " + tw.n; size: 24; onClicked: tw.setSize() }
        Btn { width: 207; label: tw.showErr ? "Mistakes: on" : "Mistakes: off"; size: 24; onClicked: tw.showErr = !tw.showErr }
        Btn { width: 207; label: "Hint"; size: 24; visible: tw.hintOn && !tw.solved; onClicked: tw.showHint() }
    }
}
