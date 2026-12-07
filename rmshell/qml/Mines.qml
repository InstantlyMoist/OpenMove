import QtQuick
Item {
    id: mn
    readonly property int cols: 9
    readonly property int rows: 12
    readonly property int count: 18
    property var mine: []
    property var open: []
    property var flag: []
    property bool flagMode: false
    property int game: 0                  // 0 fresh, 1 playing, 2 lost, 3 won
    property double started: 0
    property int secs: 0
    function nb(i) { var r = Math.floor(i / cols), c = i % cols, out = []
        for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) { if (!dr && !dc) continue; var rr = r + dr, cc = c + dc
            if (rr >= 0 && rr < rows && cc >= 0 && cc < cols) out.push(rr * cols + cc) } return out }
    function near(i) { var n = 0, a = nb(i); for (var k = 0; k < a.length; k++) if (mine[a[k]]) n++; return n }
    function reset() { var z = []; for (var i = 0; i < rows * cols; i++) z.push(false); mine = z.slice(); open = z.slice(); flag = z.slice(); game = 0; secs = 0 }
    function plant(safe) {                 // first tap is never a mine
        var m = mine.slice(), avoid = nb(safe).concat([safe]), placed = 0
        while (placed < count) { var p = Math.floor(Math.random() * rows * cols); if (!m[p] && avoid.indexOf(p) < 0) { m[p] = true; placed++ } }
        mine = m; game = 1; started = Date.now()
    }
    function tap(i) {
        if (game >= 2) return
        if (flagMode) { if (!open[i]) { var f = flag.slice(); f[i] = !f[i]; flag = f } return }
        if (flag[i] || open[i]) return
        if (game === 0) plant(i)
        if (mine[i]) { var o = open.slice(); for (var j = 0; j < o.length; j++) if (mine[j]) o[j] = true; open = o; game = 2; return }
        var op = open.slice(), stack = [i]
        while (stack.length) { var x = stack.pop(); if (op[x]) continue; op[x] = true
            if (near(x) === 0) { var a = nb(x); for (var k = 0; k < a.length; k++) if (!op[a[k]] && !mine[a[k]]) stack.push(a[k]) } }
        open = op
        var closed = 0; for (var q = 0; q < op.length; q++) if (!op[q]) closed++
        if (closed === count) { game = 3; secs = Math.floor((Date.now() - started) / 1000) }
    }
    Component.onCompleted: reset()
    Timer { interval: 1000; repeat: true; running: mn.game === 1 && root.setting("games.liveTimer", true) !== false; onTriggered: mn.secs = Math.floor((Date.now() - mn.started) / 1000) }
    AppHeader { id: hd; title: "Mines"
                note: mn.game === 2 ? "BOOM" : mn.game === 3 ? "CLEARED IN " + mn.secs + " S" : (mn.count - mn.flag.filter(function(f) { return f }).length) + " LEFT" + (root.setting("games.liveTimer", true) !== false ? " · " + mn.secs + " S" : "") }
    Grid {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        columns: mn.cols; spacing: 4
        Repeater {
            model: mn.rows * mn.cols
            Rectangle {
                readonly property bool isOpen: mn.open[index] === true
                readonly property int n: isOpen && !mn.mine[index] ? mn.near(index) : 0
                width: 90; height: 90; radius: 6
                color: isOpen ? (mn.mine[index] ? (mn.game === 2 ? root.accent : "black") : "white") : "#cfcfcf"
                border.color: isOpen ? "#ddd" : "#999"; border.width: 2
                Text { anchors.centerIn: parent; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 44
                       text: parent.isOpen ? (mn.mine[index] ? "" : (parent.n || "")) : (mn.flag[index] ? "F" : "")
                       color: parent.isOpen ? (mn.mine[index] ? "white" : ["black", root.blue, root.green, root.accent, "#1a237e", "#8b1a1a", "#00838f", "black", "#777"][parent.n]) : root.accent }
                Rectangle { visible: parent.isOpen && mn.mine[index] === true; anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: "white" }
                MouseArea { anchors.fill: parent; onClicked: mn.tap(index) }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 420; label: mn.flagMode ? "Mode: flag" : "Mode: dig"; filled: mn.flagMode; onClicked: mn.flagMode = !mn.flagMode }
        Btn { width: 420; label: "New game"; onClicked: mn.reset() }
    }
}
