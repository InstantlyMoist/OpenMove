import QtQuick
import "Cards.js" as C
import "Stuck.js" as ST
Item {
    id: fc
    property var tab: []
    property var cells: [null, null, null, null]
    property var found: [[], [], [], []]
    property var sel: null                    // {src: "tab"|"cell", col, idx}
    property var undoStack: []
    property int moves: 0
    property string hint: ""
    // stuck: no sequence of moves gets anywhere (bounded search in Stuck.js, run once after each change)
    property bool stuck: false
    Timer { id: stuckT; interval: 60; running: true
        onTriggered: fc.stuck = !(fc.won) && ST.freecell({ tab: fc.tab, cells: fc.cells, found: fc.found }).stuck }
    readonly property bool won: found.every(function(f) { return f.length === 13 })
    function red(c) { return c.s === 1 || c.s === 2 }
    function save() { stuck = false; stuckT.restart(); sys.writeData("freecell", JSON.stringify({ tab: tab, cells: cells, found: found, moves: moves })) }
    function newGame() { var d = C.deck(1), t = [[], [], [], [], [], [], [], []]; for (var i = 0; i < 52; i++) t[i % 8].push(d[i])
                         tab = t; cells = [null, null, null, null]; found = [[], [], [], []]; sel = null; undoStack = []; moves = 0; save() }
    function snap() { var u = undoStack.slice(); u.push(JSON.stringify({ tab: tab, cells: cells, found: found, moves: moves })); undoStack = u.slice(-60) }
    function cap(toEmpty) { var free = cells.filter(function(x) { return !x }).length, empty = tab.filter(function(c) { return !c.length }).length - (toEmpty ? 1 : 0); return (free + 1) * Math.pow(2, Math.max(0, empty)) }
    function seq(c, i) { var col = tab[c]; for (var k = i; k < col.length - 1; k++) if (red(col[k]) === red(col[k + 1]) || col[k].r !== col[k + 1].r + 1) return false; return true }
    function picked() { return !sel ? [] : sel.src === "cell" ? [cells[sel.col]] : tab[sel.col].slice(sel.idx) }
    function take() { var t = JSON.parse(JSON.stringify(tab)), ce = cells.slice(); if (sel.src === "cell") ce[sel.col] = null; else t[sel.col] = t[sel.col].slice(0, sel.idx); return [t, ce] }
    function commit(t, ce, f) { tab = t; cells = ce; if (f) found = f; moves++; sel = null; save() }
    function toTab(c) {
        var mv = picked(); if (!mv.length || (sel.src === "tab" && sel.col === c)) return false
        var top = tab[c][tab[c].length - 1]
        if (top && !(red(top) !== red(mv[0]) && top.r === mv[0].r + 1)) { hint = "Needs the opposite colour, one rank higher"; hintT.restart(); return false }
        if (mv.length > cap(!top)) { hint = "Only " + cap(!top) + " cards can move at once now"; hintT.restart(); return false }
        snap(); var r = take(); r[0][c] = r[0][c].concat(mv); commit(r[0], r[1]); return true
    }
    function toCell(k) { var mv = picked(); if (mv.length !== 1 || cells[k]) return false; snap(); var r = take(); r[1][k] = mv[0]; commit(r[0], r[1]); return true }
    function toFound() { var mv = picked(); if (mv.length !== 1) return false; var c = mv[0], f = found[c.s]
        if (!(f.length ? f[f.length - 1].r === c.r - 1 : c.r === 1)) return false
        snap(); var r = take(), nf = JSON.parse(JSON.stringify(found)); nf[c.s].push(c); commit(r[0], r[1], nf); return true }
    function autoAll() { var again = true; while (again) { again = false
        for (var c = 0; c < 8 && !again; c++) if (tab[c].length) { sel = { src: "tab", col: c, idx: tab[c].length - 1 }; if (toFound()) again = true }
        for (var k = 0; k < 4 && !again; k++) if (cells[k]) { sel = { src: "cell", col: k }; if (toFound()) again = true } } sel = null }
    function tapTab(c, i) {
        if (sel) { if (sel.src === "tab" && sel.col === c && sel.idx === i) { if (!toFound()) { var k = cells.indexOf(null); if (k < 0 || !toCell(k)) sel = null } return }
                   if (toTab(c)) return }
        if (i >= 0 && seq(c, i)) sel = { src: "tab", col: c, idx: i }; else { sel = null; if (i >= 0) { hint = "That isn't an ordered run"; hintT.restart() } }
    }
    Timer { id: hintT; interval: 3500; onTriggered: fc.hint = "" }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("freecell") || "null"); if (o && o.tab) { tab = o.tab; cells = o.cells; found = o.found; moves = o.moves } else newGame() } catch (e) { newGame() } }
    AppHeader { id: hd; title: "FreeCell"; note: fc.won ? "SOLVED IN " + fc.moves : fc.stuck ? "NO MOVES LEFT" : fc.moves + " MOVES" }
    Row { id: topRow; anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 6
        Repeater { model: 4
            Item { width: 102; height: 143
                Rectangle { anchors.fill: parent; radius: 10; color: "#eef3fb"; border.color: "#8fb0e6"; border.width: 3 }
                Card { visible: fc.cells[index] !== null; rank: visible ? fc.cells[index].r : 1; suit: visible ? fc.cells[index].s : 0; s: 0.85
                       picked: fc.sel !== null && fc.sel.src === "cell" && fc.sel.col === index }
                MouseArea { anchors.fill: parent; onClicked: { if (fc.sel && fc.sel.src === "cell" && fc.sel.col === index) { if (!fc.toFound()) fc.sel = null }
                                                               else if (fc.sel && !fc.cells[index]) fc.toCell(index)
                                                               else if (fc.cells[index]) fc.sel = { src: "cell", col: index } } } } }
        Item { width: 18; height: 1 }
        Repeater { model: 4
            Item { width: 102; height: 143
                Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 3
                    Text { anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]; font.family: "DejaVu Sans"; font.pixelSize: 56; color: "#ccc" } }
                Card { visible: fc.found[index].length > 0; readonly property var c: fc.found[index][fc.found[index].length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.85 }
                MouseArea { anchors.fill: parent; onClicked: if (fc.sel) { if (!fc.toFound()) fc.sel = null } } } } }
    Item {
        id: tableau; anchors.top: topRow.bottom; anchors.topMargin: 18; width: 858; height: 1200
        Repeater { model: 8
            Item { readonly property int c: index; readonly property var col: fc.tab[index] || []
                readonly property real step: col.length > 14 ? 40 : 52
                x: index * 108; width: 102; height: parent.height
                Rectangle { width: 102; height: 143; radius: 10; color: "transparent"; border.color: "#ddd"; border.width: 2 }
                MouseArea { anchors.fill: parent; onClicked: fc.tapTab(parent.c, -1) }
                Repeater { model: parent.col
                    Card { y: index * parent.step; rank: modelData.r; suit: modelData.s; s: 0.85
                           picked: fc.sel !== null && fc.sel.src === "tab" && fc.sel.col === parent.c && index >= fc.sel.idx
                           MouseArea { anchors.fill: parent; onClicked: fc.tapTab(parent.parent.c, index) } } } } }
    }
    Caps { anchors.bottom: btns.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; text: (fc.hint || (fc.stuck ? "No moves left that get you anywhere. Undo or deal again." : "")).toUpperCase(); color: root.accent; font.pixelSize: 17 }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: 274; caption: "New deal"; filledWhen: fc.won || fc.stuck; busy: fc.moves > 0 && !fc.won; onConfirmed: fc.newGame() }
        Btn { width: 274; label: "Undo"; dim: !fc.undoStack.length; onClicked: if (fc.undoStack.length) { var u = fc.undoStack.slice(), o = JSON.parse(u.pop()); fc.tab = o.tab; fc.cells = o.cells; fc.found = o.found; fc.moves = o.moves; fc.undoStack = u; fc.sel = null; fc.save() } }
        Btn { width: 274; label: "Auto home"; onClicked: fc.autoAll() } }
}
