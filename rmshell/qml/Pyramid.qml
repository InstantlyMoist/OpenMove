import QtQuick
import "Cards.js" as C
import "Pyramid.js" as P
Item {
    id: py
    property var pyr: []                      // 28 cards or null when removed
    property var stock: []
    property var waste: []
    property var sel: null                    // {src: "p"|"w", i}
    property int passes: 0
    property int score: 0
    readonly property int remaining: pyr.filter(function(c) { return c }).length
    readonly property bool stuck: pyr.length > 0 && P.status(pyr, stock, waste, passes) === "stuck"
    function rowOf(i) { return P.rowOf(i) }
    function free(i) { return P.free(pyr, i) }
    function val(c) { return c.r }
    function newGame() { var d = C.deck(1); pyr = d.splice(0, 28); stock = d; waste = []; sel = null; passes = 0; score = 0 }
    function card(s) { return s.src === "p" ? pyr[s.i] : waste[waste.length - 1] }
    function remove(list) {
        var p = pyr.slice(), w = waste.slice()
        list.forEach(function(s) { if (s.src === "p") p[s.i] = null; else w.pop() })
        pyr = p; waste = w; score += list.length * 5; sel = null
        if (!p.some(function(c) { return c })) score += 100
    }
    function pick(s) {
        var c = card(s); if (!c) return
        if (c.r === 13) { remove([s]); return }
        if (!sel) { sel = s; return }
        if (sel.src === s.src && sel.i === s.i) { sel = null; return }
        if (val(card(sel)) + c.r === 13) remove([sel, s]); else sel = s
    }
    function drawCard() { sel = null
        if (stock.length) { var s = stock.slice(), w = waste.slice(); w.push(s.pop()); stock = s; waste = w }
        else if (passes < 2 && waste.length) { stock = waste.slice().reverse(); waste = []; passes++ } }
    Component.onCompleted: newGame()
    AppHeader { id: hd; title: "Pyramid"; note: py.remaining === 0 ? "CLEARED · " + py.score : py.stuck ? "NO MOVES LEFT" : py.score + " PTS · " + py.remaining + " LEFT" }
    Serif { id: hint; anchors.top: hd.bottom; anchors.topMargin: 4; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 28; color: py.stuck ? root.accent : "#777"
            text: py.stuck ? "No moves left. Start again." : "Pair uncovered cards that add up to 13 · J 11, Q 12, K alone" }
    Item {
        id: pyrBox; anchors.top: hint.bottom; anchors.topMargin: 20; width: 858; height: 760
        Repeater { model: 28
            Card { readonly property int r: py.rowOf(index); readonly property int k: index - r * (r + 1) / 2
                   visible: py.pyr[index] !== null && py.pyr[index] !== undefined
                   x: 429 - (r + 1) * 58 + k * 116 + 4; y: r * 92; s: 0.9
                   rank: visible ? py.pyr[index].r : 1; suit: visible ? py.pyr[index].s : 0
                   Rectangle { anchors.fill: parent; radius: 10; color: "white"; opacity: 0.45; visible: !py.free(index) }
                   picked: py.sel !== null && py.sel.src === "p" && py.sel.i === index
                   MouseArea { anchors.fill: parent; onClicked: if (py.free(index)) py.pick({ src: "p", i: index }) } } }
    }
    Row { anchors.top: pyrBox.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 60
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#bbb"; border.width: 3
                Text { anchors.centerIn: parent; text: py.passes < 2 ? "↻" : "×"; font.family: "DejaVu Sans"; font.pixelSize: 70; color: "#bbb" } }
            Card { visible: py.stock.length > 0; up: false; s: 1.33 }
            Caps { anchors.top: parent.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; text: py.stock.length + " · " + (2 - py.passes) + " REDEALS"; color: "#777"; font.pixelSize: 18 }
            MouseArea { anchors.fill: parent; onClicked: py.drawCard() } }
        Item { width: 160; height: 224
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.color: "#ddd"; border.width: 3 }
            Card { visible: py.waste.length > 0; readonly property var c: py.waste[py.waste.length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 1.33
                   picked: py.sel !== null && py.sel.src === "w" }
            MouseArea { anchors.fill: parent; onClicked: if (py.waste.length) py.pick({ src: "w" }) } }
    }
    NewBtn { anchors.bottom: parent.bottom; width: 858; caption: "New game"; filledWhen: py.remaining === 0 || py.stuck; busy: py.remaining < 28 && py.remaining > 0; onConfirmed: py.newGame() }
}
