import QtQuick
import "ColourClearLib.js" as L
Item {
    id: cc
    readonly property int cols: 10
    readonly property int rows: 12
    readonly property int pitch: 85
    readonly property var pal: ["#d4141c", "#1f5fbf", "#178a3c", "#e09a00", "#7a3fb0"]
    property var g: []
    property int score: 0
    property int best: 0
    property bool over: false
    property string msg: "Tap a group of two or more blocks"
    property int hints: 0
    property var hintCells: []           // block cells of the hinted group
    readonly property bool hintsOn: root.setting("games.hints", true) !== false

    function save() { sys.writeData("colourclear", JSON.stringify({ best: best, g: g, score: score, over: over })) }
    function newGame() {
        g = L.newBoard(cols, rows, Math.random, pal.length)
        score = 0; over = false; hints = 0; hintCells = []
        msg = "Tap a group of two or more blocks"
        save()
    }
    function giveHint() {
        if (over) return
        var h = L.hint(g, cols, rows)
        if (!h) { hintCells = []; msg = "No hint: no group of two or more blocks is left"; return }
        hintCells = h; hints++; hintTimer.restart()
        msg = "Clear the ringed group of " + h.length + " blocks"
    }
    function tap(i) {
        if (over || !g[i]) return
        hintCells = []
        var grp = L.group(g, cols, rows, i)
        if (grp.length < 2) { msg = "Single blocks cannot be removed. Find a bigger group."; return }
        var pts = L.scoreFor(grp.length)
        g = L.removeGroup(g, cols, rows, grp)
        score += pts
        var left = L.count(g)
        if (left === 0) { score += 1000; over = true; msg = "Board cleared! Bonus 1,000" + (hints > 0 ? " · " + hints + (hints === 1 ? " hint" : " hints") : "") }
        else if (!L.hasMoves(g, cols, rows)) { over = true; msg = left + " blocks left and no groups remain" }
        else msg = "+" + pts + " for " + grp.length + " blocks"
        if (score > best) best = score
        save()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: cc.hintCells = [] }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint)
        var d = {}
        try { d = JSON.parse(sys.readData("colourclear") || "{}") } catch (e) {}
        best = d.best || 0
        if (d.g && d.g.length === cols * rows && !d.over) { g = d.g; score = d.score || 0 }
        else newGame()
    }

    AppHeader { id: hd; title: "Colour Clear"; note: cc.over && L.count(cc.g) > 0 ? "NO MOVES LEFT" : "BEST " + cc.best + (cc.over && cc.hints > 0 ? " · " + cc.hints + (cc.hints === 1 ? " HINT" : " HINTS") : "") }
    Serif { id: sc; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(56); font.weight: Font.DemiBold; color: cc.over ? root.accent : "black"
            text: "Score " + cc.score }
    Serif { id: st; anchors.top: sc.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(30); color: "#555"
            text: cc.over ? (L.count(cc.g) > 0 ? "No moves left. " + cc.msg + ". Start again." : cc.msg) : cc.msg }
    Item {
        id: board; anchors.top: st.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        width: cc.cols * cc.pitch - 3; height: cc.rows * cc.pitch - 3
        Repeater {
            model: cc.cols * cc.rows
            Rectangle {
                readonly property int v: cc.g[index] || 0
                x: (index % cc.cols) * cc.pitch; y: Math.floor(index / cc.cols) * cc.pitch
                width: 82; height: 82; radius: 14
                color: v ? cc.pal[v - 1] : "#f2f2f2"
                readonly property bool hinted: cc.hintCells.indexOf(index) >= 0
                border.width: hinted ? 7 : v ? 0 : 2; border.color: hinted ? "black" : "#dddddd"
                MouseArea { anchors.fill: parent; onClicked: cc.tap(index) }
            }
        }
    }
    Row { anchors.bottom: parent.bottom; spacing: 24
        Btn { visible: cc.hintsOn; width: 417; label: "Hint"; dim: cc.over; onClicked: cc.giveHint() }
        Btn { width: cc.hintsOn ? 417 : 858; label: cc.over ? "New game" : "Restart board"
              filled: cc.over; onClicked: cc.newGame() } }
}
