import QtQuick
import "Kakuro.js" as K
Item {
    id: kk
    property int n: 8
    property var puz: null
    property var vals: ({})
    property int sel: -1
    property var bad: []
    property bool solved: false
    function newGame() { puz = K.generate(n); vals = {}; sel = -1; bad = []; solved = false }
    function setVal(d) {
        if (sel < 0 || solved) return
        var o = JSON.parse(JSON.stringify(vals)); if (d) o[sel] = d; else delete o[sel]; vals = o; check()
    }
    function check() {
        var b = [], full = true
        puz.runs.forEach(function(rn) {
            var vs = rn.cells.map(function(ci) { return kk.vals[ci] || 0 }), sum = vs.reduce(function(a, x) { return a + x }, 0)
            var filled = vs.every(function(x) { return x }), dup = vs.filter(function(x, i) { return x && vs.indexOf(x) !== i }).length > 0
            if (!filled) full = false
            if (dup || (filled && sum !== puz.cells[rn.clue][rn.dir]) || sum > puz.cells[rn.clue][rn.dir]) rn.cells.forEach(function(ci) { if (kk.vals[ci]) b.push(ci) })
        })
        bad = b; solved = full && !b.length
    }
    Component.onCompleted: newGame()
    readonly property real cell: 858 / n
    AppHeader { id: hd; title: "Kakuro"; note: kk.n + "×" + kk.n }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 2; width: 858; font.pixelSize: 27; color: "#777"; wrapMode: Text.WordWrap
            text: "Each run adds up to its clue (▸ across, ▾ down) · no repeats in a run" }
    Grid { id: grid; anchors.top: sub.bottom; anchors.topMargin: 14; columns: kk.n
        Repeater { model: kk.puz ? kk.puz.cells : []
            Rectangle { width: kk.cell; height: kk.cell; border.width: 1; border.color: "#888"
                color: !modelData.w ? "#2b2b2b" : kk.sel === index ? "#fff3d6" : "white"
                Canvas { anchors.fill: parent; visible: !modelData.w && (modelData.a || modelData.d)
                    onPaint: { var c = getContext("2d"); c.reset(); c.strokeStyle = "#999"; c.lineWidth = 2; c.beginPath(); c.moveTo(0, 0); c.lineTo(width, height); c.stroke() } }
                Text { visible: !modelData.w && modelData.a > 0; anchors.right: parent.right; anchors.rightMargin: 6; y: 4; text: modelData.a || ""
                       color: "white"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: kk.cell * 0.3 }
                Text { visible: !modelData.w && modelData.d > 0; x: 6; anchors.bottom: parent.bottom; anchors.bottomMargin: 2; text: modelData.d || ""
                       color: "#f2c200"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: kk.cell * 0.3 }
                Text { visible: modelData.w && kk.vals[index] !== undefined; anchors.centerIn: parent; text: kk.vals[index] || ""
                       font.family: "EB Garamond"; font.weight: Font.DemiBold; font.pixelSize: kk.cell * 0.6; color: kk.bad.indexOf(index) >= 0 ? root.accent : kk.solved ? root.green : root.blue }
                MouseArea { anchors.fill: parent; enabled: modelData.w; onClicked: kk.sel = index } } } }
    PenCells { x: grid.x; y: grid.y; cellsX: kk.n; cellsY: kk.n; cellW: kk.cell; cellH: kk.cell
               testPick: function () { for (var i = 0; i < kk.n * kk.n; i++) if (kk.puz && kk.puz.cells[i].w) return [i]; return [] }
               onTapped: (c) => { if (kk.puz.cells[c].w) kk.sel = c }
               onWritten: (c, v) => { if (kk.puz.cells[c].w) { kk.sel = c; kk.setVal(v) } }
               onCleared: (c) => { if (kk.puz.cells[c].w) { kk.sel = c; kk.setVal(0) } } }
    Serif { id: st; anchors.top: grid.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 44; font.weight: Font.DemiBold
            color: kk.solved ? root.green : "#777"; text: kk.solved ? "Solved!" : kk.bad.length ? "Something doesn't add up" : "Tap a white square, then a digit" }
    Row { id: pad; anchors.bottom: ctl.top; anchors.bottomMargin: 14; spacing: 8
        Repeater { model: 9; Btn { width: 78; height: 92; size: 38; label: index + 1; onClicked: kk.setVal(index + 1) } }
        Btn { width: 78; height: 92; size: 24; label: "Del"; onClicked: kk.setVal(0) } }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: 18
        Repeater { model: [6, 8, 10]; Btn { width: 180; label: modelData + "×" + modelData; filled: kk.n === modelData; onClicked: { kk.n = modelData; kk.newGame() } } }
        Btn { width: 264; label: "New puzzle"; onClicked: kk.newGame() } }
}
