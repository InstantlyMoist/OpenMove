import QtQuick
Item {
    id: pg
    property var b: []                        // 49 cells: -1 off board, 0 hole, 1 peg
    property int sel: -1
    property var hist: []
    readonly property int pegs: b.filter(function(x) { return x === 1 }).length
    function reset() { var a = []; for (var i = 0; i < 49; i++) { var r = Math.floor(i / 7), c = i % 7; a.push((r < 2 || r > 4) && (c < 2 || c > 4) ? -1 : (i === 24 ? 0 : 1)) } b = a; sel = -1; hist = [] }
    function jumps(i) { var out = [], r = Math.floor(i / 7), c = i % 7;
        [[0, 1], [0, -1], [1, 0], [-1, 0]].forEach(function(d) { var mr = r + d[0], mc = c + d[1], tr = r + 2 * d[0], tc = c + 2 * d[1]
            if (tr < 0 || tr > 6 || tc < 0 || tc > 6) return; if (pg.b[mr * 7 + mc] === 1 && pg.b[tr * 7 + tc] === 0) out.push([tr * 7 + tc, mr * 7 + mc]) }); return out }
    readonly property bool stuck: { for (var i = 0; i < 49; i++) if (b[i] === 1 && jumps(i).length) return false; return b.length > 0 }
    function tap(i) {
        if (b[i] === 1) { sel = jumps(i).length ? i : -1; return }
        if (sel < 0 || b[i] !== 0) return
        var j = jumps(sel).filter(function(x) { return x[0] === i }); if (!j.length) return
        hist = hist.concat([b.slice()]); var a = b.slice(); a[sel] = 0; a[j[0][1]] = 0; a[i] = 1; b = a; sel = jumps(i).length ? i : -1
    }
    Component.onCompleted: reset()
    AppHeader { id: hd; title: "Peg Solitaire"; note: pg.pegs + " PEGS LEFT" }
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
    Serif { anchors.top: board.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 50; font.weight: Font.DemiBold
            color: pg.pegs === 1 ? root.green : pg.stuck ? root.accent : "black"
            text: pg.pegs === 1 ? (pg.b[24] === 1 ? "Perfect — centre peg!" : "One peg left!") : pg.stuck ? "No moves left · " + pg.pegs + " pegs" : "" }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 420; label: "Undo"; dim: !pg.hist.length; onClicked: if (pg.hist.length) { pg.b = pg.hist[pg.hist.length - 1]; pg.hist = pg.hist.slice(0, -1); pg.sel = -1 } }
        Btn { width: 420; label: "Restart"; filled: pg.stuck; onClicked: pg.reset() } }
}
