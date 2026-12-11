import QtQuick
import "FloodFillLib.js" as L
Item {
    id: ff
    readonly property int cols: 14
    readonly property int rows: 14
    readonly property int limit: 25
    readonly property int cell: 56
    readonly property var pal: ["#d4141c", "#1f5fbf", "#178a3c", "#e09a00", "#7a3fb0", "#0f9ec2"]
    readonly property var names: [root.t("Red"), root.t("Blue"), root.t("Green"), root.t("Amber"), root.t("Purple"), root.t("Teal")]
    property var g: []
    property int moves: 0
    property int best: 0          // fewest moves ever used to win (0 = none yet)
    property int wins: 0
    property string state: "playing"   // playing / won / lost
    property int hint: -1
    property int hints: 0
    readonly property bool hintsOn: root.setting("games.hints", true) !== false

    function save() { sys.writeData("floodfill", JSON.stringify({ best: best, wins: wins, g: g, moves: moves, state: state })) }
    function newPuzzle() {
        g = L.newBoard(cols, rows, pal.length, Math.random, 22)
        moves = 0; state = "playing"; hint = -1; hints = 0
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
        var fresh = hint < 0
        hint = L.bestColour(g, cols, rows, pal.length)
        if (hint >= 0) { if (fresh) hints++; hintTimer.restart() }
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: ff.hint = -1 }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)
        var d = {}
        try { d = JSON.parse(sys.readData("floodfill") || "{}") } catch (e) {}
        best = d.best || 0; wins = d.wins || 0
        if (d.g && d.g.length === cols * rows && d.state === "playing") { g = d.g; moves = d.moves || 0; state = "playing" }
        else newPuzzle()
    }

    AppHeader { id: hd; title: root.t("Flood Fill"); note: root.t("WINS %1", ff.wins) + (ff.best ? " · " + root.t("BEST %1", ff.best) : "") + (ff.state === "won" && ff.hints > 0 ? " · " + (ff.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", ff.hints)) : "") }
    Serif { id: mv; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(52); font.weight: Font.DemiBold
            color: ff.state === "won" ? root.green : ff.state === "lost" ? root.accent : "black"
            text: ff.state === "won" ? (ff.hints === 0 ? root.t("Solved in %1!", ff.moves) : ff.hints === 1 ? root.t("Solved in %1 · 1 hint!", ff.moves) : root.t("Solved in %1 · %2 hints!", ff.moves, ff.hints)) : ff.state === "lost" ? root.t("Out of moves") : root.t("Moves %1 / %2", ff.moves, ff.limit) }
    Serif { id: sub; anchors.top: mv.bottom; anchors.topMargin: 2; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#555"
            text: ff.state === "playing" ? root.t("Fill the whole board with one colour") : ff.state === "won" ? root.t("Tap New puzzle to keep going") : root.t("Tap New puzzle to try again") }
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
                border.width: ff.hint === index ? 6 : (current ? 4 : 0); border.color: ff.hint === index ? "black" : "white"
                Rectangle { visible: ff.hint === index; anchors.fill: parent; anchors.margins: 6; color: "transparent"; border.width: 4; border.color: "white" }
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                       text: ff.names[index]; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; color: (index === 3 || index === 5) ? "black" : "white" }
                MouseArea { anchors.fill: parent; onClicked: ff.pick(index) }
            }
        }
    }
    Text { anchors.top: sw.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
           font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
           text: ff.hint >= 0 ? root.t("Pick the ringed colour: %1 grows your region most", ff.names[ff.hint]) : root.t("Start cell has the black outline") }
    Row {
        anchors.bottom: parent.bottom; spacing: 12
        Btn { visible: ff.hintsOn; width: 423; label: root.t("Hint"); dim: ff.state !== "playing"; onClicked: ff.showHint() }
        Btn { width: ff.hintsOn ? 423 : 858; label: root.t("New puzzle"); filled: ff.state !== "playing"; onClicked: ff.newPuzzle() }
    }
}
