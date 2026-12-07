import QtQuick
import "FloodFillLib.js" as L
Item {
    id: ff
    readonly property int cols: 14
    readonly property int rows: 14
    readonly property int limit: 25
    readonly property int cell: 56
    readonly property var pal: ["#d4141c", "#1f5fbf", "#178a3c", "#e09a00", "#7a3fb0", "#0f9ec2"]
    readonly property var names: ["Red", "Blue", "Green", "Amber", "Purple", "Teal"]
    property var g: []
    property int moves: 0
    property int best: 0          // fewest moves ever used to win (0 = none yet)
    property int wins: 0
    property string state: "playing"   // playing / won / lost
    property int hint: -1

    function save() { sys.writeData("floodfill", JSON.stringify({ best: best, wins: wins, g: g, moves: moves, state: state })) }
    function newPuzzle() {
        g = L.newBoard(cols, rows, pal.length, Math.random, 22)
        moves = 0; state = "playing"; hint = -1
        save()
    }
    function pick(k) {
        if (state !== "playing" || k === g[0]) return
        g = L.flood(g, cols, rows, k)
        moves++; hint = -1
        if (L.solved(g)) {
            state = "won"; wins++
            if (best === 0 || moves < best) best = moves
        } else if (moves >= limit) state = "lost"
        save()
    }
    function showHint() {
        if (state !== "playing") return
        hint = L.bestColour(g, cols, rows, pal.length)
    }
    Component.onCompleted: {
        var d = {}
        try { d = JSON.parse(sys.readData("floodfill") || "{}") } catch (e) {}
        best = d.best || 0; wins = d.wins || 0
        if (d.g && d.g.length === cols * rows && d.state === "playing") { g = d.g; moves = d.moves || 0; state = "playing" }
        else newPuzzle()
    }

    AppHeader { id: hd; title: "Flood Fill"; note: "WINS " + ff.wins + (ff.best ? " · BEST " + ff.best : "") }
    Serif { id: mv; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 52; font.weight: Font.DemiBold
            color: ff.state === "won" ? root.green : ff.state === "lost" ? root.accent : "black"
            text: ff.state === "won" ? "Solved in " + ff.moves + "!" : ff.state === "lost" ? "Out of moves" : "Moves " + ff.moves + " / " + ff.limit }
    Serif { id: sub; anchors.top: mv.bottom; anchors.topMargin: 2; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: 28; color: "#555"
            text: ff.state === "playing" ? "Fill the whole board with one colour" : ff.state === "won" ? "Tap New puzzle to keep going" : "Tap New puzzle to try again" }
    Item {
        id: board; anchors.top: sub.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        width: ff.cols * ff.cell; height: ff.rows * ff.cell
        Repeater {
            model: ff.cols * ff.rows
            Rectangle {
                readonly property int v: ff.g[index] !== undefined ? ff.g[index] : 0
                x: (index % ff.cols) * ff.cell; y: Math.floor(index / ff.cols) * ff.cell
                width: ff.cell - 2; height: ff.cell - 2; radius: 6
                color: ff.pal[v]
                border.width: index === 0 ? 4 : 0; border.color: "black"
            }
        }
    }
    Row {
        id: sw; anchors.top: board.bottom; anchors.topMargin: 26; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 0
        Repeater {
            model: ff.pal.length
            Rectangle {
                readonly property bool current: ff.g.length > 0 && ff.g[0] === index
                width: 143; height: 130; color: ff.pal[index]
                border.width: ff.hint === index ? 8 : (current ? 4 : 0); border.color: ff.hint === index ? "black" : "white"
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                       text: ff.names[index]; font.family: "Noto Sans"; font.pixelSize: 26; font.weight: Font.DemiBold; color: "white" }
                MouseArea { anchors.fill: parent; onClicked: ff.pick(index) }
            }
        }
    }
    Text { anchors.top: sw.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
           font.family: "Noto Sans"; font.pixelSize: 24; color: "#555"
           text: ff.hint >= 0 ? "Hint: " + ff.names[ff.hint] + " grows the region most" : "Start cell has the black outline" }
    Row {
        anchors.bottom: parent.bottom; spacing: 12
        Btn { width: 423; label: "Hint"; dim: ff.state !== "playing"; onClicked: ff.showHint() }
        Btn { width: 423; label: "New puzzle"; filled: ff.state !== "playing"; onClicked: ff.newPuzzle() }
    }
}
