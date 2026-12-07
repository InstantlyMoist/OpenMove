import QtQuick
import "SudokuPen.js" as Pen
Item {
    id: sp
    Component.onCompleted: {
        if (root.sdkSol.length !== 81) {
            var lv = ["easy", "medium", "hard"].indexOf(root.setting("games.sudoku.level", "medium"))
            root.sdkLevel = lv >= 0 ? lv : 1
            root.sdkNew()
        }
        if (startPage.indexOf("#peninput") >= 0) {      // screenshot hook: "sudoku#peninput" writes a 7 into the first empty cell
            var c = 0
            while (c < 80 && root.sdkGiven[c]) c++
            var ox = 3 + (c % 9) * 94, oy = 3 + Math.floor(c / 9) * 94
            penCell = c
            var pts = []                                 // the top bar, then the diagonal
            for (var i = 0; i <= 8; i++) pts.push({ x: ox + 28 + i * 4.5, y: oy + 22 })
            for (i = 1; i <= 12; i++) pts.push({ x: ox + 64 - i * 2.2, y: oy + 22 + i * 4.2 })
            penStrokes = [pts]
            finishPen()
        }
    }

    // ── pen input: write a digit in a cell, scribble to clear ──
    property var penStrokes: []
    property int penCell: -1
    function cellAt(x, y) {
        var c = Math.floor((x - 3) / 94), r = Math.floor((y - 3) / 94)
        return c < 0 || r < 0 || c > 8 || r > 8 ? -1 : r * 9 + c
    }
    function finishPen() {
        settle.stop()
        var cell = penCell, strokes = penStrokes
        penCell = -1; penStrokes = []
        penInk.requestPaint()
        if (cell < 0) return
        var ox = 3 + (cell % 9) * 94, oy = 3 + Math.floor(cell / 9) * 94
        var rel = strokes.map(function (st) { return st.map(function (p) { return { x: p.x - ox, y: p.y - oy } }) })
        var r = Pen.classify(rel, 94)
        root.touch()
        if (r.kind === "tap") root.sdkSel = cell
        else if (r.kind === "clear") root.sdkPut(cell, 0)
        else if (r.kind === "digit") root.sdkPut(cell, r.v)
    }
    Timer { id: settle; interval: 600; onTriggered: sp.finishPen() }
    AppHeader { id: sdh; title: "Sudoku"; back: "home"; note: root.sdkSolved() ? "SOLVED" : root.caps(root.sdkLevels[root.sdkLevel][0]) }
    Item {
        id: board
        anchors.top: sdh.bottom; anchors.topMargin: 20; width: 858; height: 858
        Grid {
            x: 3; y: 3; columns: 9
            Repeater {
                model: 81
                Rectangle {
                    readonly property int v: root.sdkVal[index] || 0
                    readonly property bool given: (root.sdkGiven[index] || 0) !== 0
                    readonly property bool sel: root.sdkSel === index
                    readonly property bool same: root.setting("games.sudoku.highlight", true) && !sel && v !== 0 && root.sdkSel >= 0 && root.sdkVal[root.sdkSel] === v
                    width: 94; height: 94
                    color: sel ? "black" : same ? "#ddd" : "white"
                    border.color: "#bbb"; border.width: 1
                    Text {
                        anchors.centerIn: parent; visible: parent.v !== 0; text: parent.v
                        font.family: parent.given ? root.sans : root.serif; font.pixelSize: parent.given ? 46 : 56
                        font.weight: parent.given ? Font.Bold : Font.Normal
                        color: parent.sel ? "white" : (root.sdkWrong.indexOf(index) >= 0 || (root.setting("games.sudoku.mistakes", false) && !parent.given && parent.v !== 0 && parent.v !== root.sdkSol[index])) ? root.accent : (parent.given ? "black" : root.blue)
                    }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.sdkSel = index } }
                }
            }
        }
        Canvas {                                       // live ink: only the cell being written in is repainted
            id: penInk
            visible: sp.penCell >= 0
            x: 3 + (sp.penCell % 9) * 94; y: 3 + Math.floor(sp.penCell / 9) * 94; width: 94; height: 94
            onPaint: {
                var c = getContext("2d"); c.reset()
                if (sp.penCell < 0) return
                c.lineWidth = 3; c.lineCap = "round"; c.lineJoin = "round"
                c.strokeStyle = root.sdkSel === sp.penCell ? "white" : "black"
                for (var i = 0; i < sp.penStrokes.length; i++) {
                    var st = sp.penStrokes[i]
                    c.beginPath(); c.moveTo(st[0].x - x, st[0].y - y)
                    if (st.length === 1) c.lineTo(st[0].x - x + 0.1, st[0].y - y)
                    for (var k = 1; k < st.length; k++) c.lineTo(st[k].x - x, st[k].y - y)
                    c.stroke()
                }
            }
        }
        MouseArea {                                    // the pen arrives as a real mouse; a finger is a touch-synthesised one and falls through to the cells
            anchors.fill: parent
            enabled: root.setting("games.sudoku.pen", true) !== false
            preventStealing: true
            onPressed: (m) => {
                if (m.source !== Qt.MouseEventNotSynthesized) { m.accepted = false; return }
                var c = sp.cellAt(m.x, m.y)
                if (c < 0) { m.accepted = false; return }
                settle.stop()
                if (sp.penCell >= 0 && c !== sp.penCell) sp.finishPen()
                sp.penCell = c
                var a = sp.penStrokes.slice(); a.push([{ x: m.x, y: m.y }]); sp.penStrokes = a
                penInk.requestPaint()
            }
            onPositionChanged: (m) => {
                var a = sp.penStrokes
                if (!a.length) return
                a[a.length - 1].push({ x: m.x, y: m.y })
                penInk.requestPaint()
            }
            onReleased: settle.restart()
            onCanceled: settle.restart()
        }
        Repeater {                                     // the 3×3 box lines
            model: 4
            Rectangle { x: index * 282; y: 0; width: 6; height: 852; color: "black" }
        }
        Repeater {
            model: 4
            Rectangle { x: 0; y: index * 282; width: 852; height: 6; color: "black" }
        }
    }
    Row {
        id: pad
        anchors.top: board.bottom; anchors.topMargin: 26; spacing: 8
        Repeater {
            model: 9
            Button { width: (858 - 8 * 9) / 10; height: 100; size: 44; label: index + 1; onClicked: root.sdkSet(index + 1) }
        }
        Button { width: (858 - 8 * 9) / 10; height: 100; size: 30; label: "Del"; onClicked: root.sdkSet(0) }
    }
    Row {
        anchors.top: pad.bottom; anchors.topMargin: 18; spacing: 18
        Button { width: 274; label: "New · " + root.sdkLevels[root.sdkLevel][0]; size: 28; filled: true; onClicked: root.sdkNew() }
        Button { width: 274; label: "Level"; size: 28; onClicked: root.sdkLevel = (root.sdkLevel + 1) % 3 }
        Button { width: 274; label: "Check"; size: 28
                 onClicked: { var w = []; for (var i = 0; i < 81; i++) if (root.sdkVal[i] && root.sdkVal[i] !== root.sdkSol[i]) w.push(i); root.sdkWrong = w } }
    }
}
