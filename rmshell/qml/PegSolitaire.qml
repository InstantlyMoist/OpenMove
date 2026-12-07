import QtQuick
import "PegSolitaire.js" as P
Item {
    id: pg
    property var b: []                        // 49 cells: -1 off board, 0 hole, 1 peg
    property int sel: -1
    property var hist: []
    readonly property int pegs: b.filter(function(x) { return x === 1 }).length
    function reset() { b = P.start(); sel = -1; hist = [] }
    function jumps(i) { return P.jumps(b, i) }
    // won | stuck (no jump left) | hopeless (jumps left but one peg can't be reached any more) | play
    readonly property string phase: b.length ? P.status(b) : "play"
    readonly property bool stuck: phase === "stuck" || phase === "hopeless"
    function tap(i) {
        if (b[i] === 1) { sel = jumps(i).length ? i : -1; return }
        if (sel < 0 || b[i] !== 0) return
        var j = jumps(sel).filter(function(x) { return x[0] === i }); if (!j.length) return
        hist = hist.concat([b.slice()]); var a = b.slice(); a[sel] = 0; a[j[0][1]] = 0; a[i] = 1; b = a; sel = jumps(i).length ? i : -1
    }
    Component.onCompleted: reset()
    AppHeader { id: hd; title: "Peg Solitaire"; note: pg.stuck ? (pg.phase === "stuck" ? "NO MOVES LEFT" : "NO WAY TO WIN") + " · " + pg.pegs + " PEGS" : pg.pegs + " PEGS LEFT" }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 6; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 30; color: "#777"
            text: "Jump a peg over a neighbour into an empty hole · finish with one peg in the centre" }
    Grid { id: board; anchors.top: sub.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; columns: 7
        Repeater { model: 49
            Item { width: 118; height: 118
                readonly property int v: pg.b[index] === undefined ? -1 : pg.b[index]
                readonly property bool target: pg.sel >= 0 && pg.jumps(pg.sel).some(function(x) { return x[0] === index })
                Rectangle { visible: parent.v >= 0; anchors.centerIn: parent; width: 104; height: 104; radius: 52; color: parent.target ? "#fff3d6" : "#eee"; border.width: parent.target ? 5 : 0; border.color: root.amber }
                Rectangle { visible: parent.v === 1; anchors.centerIn: parent; width: 80; height: 80; radius: 40
                            color: pg.sel === index ? root.accent : index === 24 && pg.pegs === 1 ? root.green : "#1f4f99" }
                MouseArea { anchors.fill: parent; onClicked: pg.tap(index) } } } }
    Serif { anchors.top: board.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: pg.pegs === 1 ? 50 : 38; font.weight: Font.DemiBold
            color: pg.pegs === 1 ? root.green : pg.stuck ? root.accent : "black"
            text: pg.pegs === 1 ? (pg.b[24] === 1 ? "Perfect — centre peg!" : "One peg left!") : pg.phase === "stuck" ? "No moves left. Undo or start again." : pg.phase === "hopeless" ? "One peg is out of reach. Undo or start again." : "" }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 420; label: "Undo"; dim: !pg.hist.length; onClicked: if (pg.hist.length) { pg.b = pg.hist[pg.hist.length - 1]; pg.hist = pg.hist.slice(0, -1); pg.sel = -1 } }
        NewBtn { width: 420; caption: "Restart"; filledWhen: pg.stuck || pg.pegs === 1; busy: pg.hist.length > 0 && !pg.stuck && pg.pegs > 1; onConfirmed: pg.reset() } }
}
