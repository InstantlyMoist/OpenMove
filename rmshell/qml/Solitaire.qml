import QtQuick
import "Cards.js" as C
Item {
    id: so
    property var stock: []
    property var waste: []
    property var found: [[], [], [], []]
    property var tab: [[], [], [], [], [], [], []]
    property var sel: null                   // { src: "waste"|"tab"|"found", col, idx }
    property var undoStack: []
    property int moves: 0
    property bool anyToEmpty: true           // relaxed rule: any card/stack may fill an empty column
    property string hint: ""
    readonly property bool won: found.every(function(f) { return f.length === 13 })
    readonly property real cw: 122
    // stuck: no move left that gets the game anywhere (checked after every change)
    readonly property bool stuck: !won && !hasProgress(stock, waste, tab, found, anyToEmpty)
    function reachable(st, wa) {               // deck cards you can get to by cycling the stock
        if (root.setting("games.klondikeDraw", 1) !== 3) return wa.concat(st)
        var s = st.slice(), w = wa.slice(), out = [], seen = {}
        function add(c) { var k = c.r + "-" + c.s; if (!seen[k]) { seen[k] = true; out.push(c) } }
        if (w.length) add(w[w.length - 1])
        for (var guard = 0; guard < 2 * (s.length + w.length) + 4; guard++) {
            if (s.length) { for (var n = 0; n < 3 && s.length; n++) w.push(s.pop()); add(w[w.length - 1]) }
            else if (w.length) { s = w.reverse(); w = [] }
            else break
        }
        return out
    }
    function hasProgress(st, wa, tb, fd, anyEmpty) {
        function fits(card, f) { var t = fd[f][fd[f].length - 1]; return t ? (t.s === card.s && card.r === t.r + 1) : card.r === 1 }
        function home(card) { for (var f = 0; f < 4; f++) if (fits(card, f)) return true; return false }
        function onTab(card, c, from) {
            if (c === from) return false
            var t = tb[c][tb[c].length - 1]
            return t ? (t.up && red(t) !== red(card) && t.r === card.r + 1) : (anyEmpty || card.r === 13)
        }
        for (var c = 0; c < 7; c++) { var col = tb[c]; if (col.length && col[col.length - 1].up && home(col[col.length - 1])) return true }
        var deck = reachable(st, wa)
        for (var i = 0; i < deck.length; i++) {
            if (home(deck[i])) return true
            for (c = 0; c < 7; c++) if (onTab(deck[i], c, -1)) return true
        }
        for (c = 0; c < 7; c++) {
            col = tb[c]
            for (var k = 0; k < col.length; k++) {
                if (!col[k].up) continue
                var revealsHidden = k > 0 && !col[k - 1].up
                var freesHome = k > 0 && col[k - 1].up && home(col[k - 1])
                if (!revealsHidden && !freesHome) continue      // moving it would change nothing (e.g. a whole column to an empty one)
                for (var d = 0; d < 7; d++) if (onTab(col[k], d, c)) return true
            }
        }
        return false
    }
    function red(c) { return c.s === 1 || c.s === 2 }
    function snapshot() { var u = undoStack.slice(); u.push(JSON.stringify({ stock: stock, waste: waste, found: found, tab: tab, moves: moves })); undoStack = u.slice(-60) }
    function restore(j) { var o = JSON.parse(j); stock = o.stock; waste = o.waste; found = o.found; tab = o.tab; moves = o.moves; sel = null }
    function save() { sys.writeData("solitaire", JSON.stringify({ stock: stock, waste: waste, found: found, tab: tab, moves: moves, anyToEmpty: anyToEmpty })) }
    Timer { id: hintTimer; interval: 4000; onTriggered: so.hint = "" }
    function newGame() {
        var d = C.deck(1), t = [[], [], [], [], [], [], []]
        for (var c = 0; c < 7; c++) for (var k = 0; k <= c; k++) { var card = d.pop(); card.up = k === c; t[c].push(card) }
        tab = t; stock = d.map(function(x) { x.up = false; return x }); waste = []; found = [[], [], [], []]; sel = null; moves = 0; undoStack = []; save()
    }
    function clone(a) { return JSON.parse(JSON.stringify(a)) }
    function picked() {                      // cards being moved
        if (!sel) return []
        if (sel.src === "waste") return waste.slice(-1)
        if (sel.src === "found") return found[sel.col].slice(-1)
        return tab[sel.col].slice(sel.idx)
    }
    function canFound(card, f) { var top = found[f][found[f].length - 1]; return top ? (top.s === card.s && card.r === top.r + 1) : (card.r === 1 && f === card.s) }
    function canTab(card, c) { var top = tab[c][tab[c].length - 1]; return top ? (top.up && red(top) !== red(card) && top.r === card.r + 1) : (anyToEmpty || card.r === 13) }
    function removeSel() {
        if (sel.src === "waste") { var w = waste.slice(); w.pop(); waste = w }
        else if (sel.src === "found") { var f = clone(found); f[sel.col].pop(); found = f }
        else { var t = clone(tab); t[sel.col] = t[sel.col].slice(0, sel.idx); var col = t[sel.col]; if (col.length) col[col.length - 1].up = true; tab = t }
    }
    function moveTo(kind, col) {
        var cards = picked(); if (!cards.length) return false
        if (kind === "found") { if (cards.length !== 1 || !canFound(cards[0], col)) return false
            snapshot(); removeSel(); var f = clone(found); f[col].push(cards[0]); found = f }
        else { if (sel.src === "tab" && sel.col === col) return false
            if (!canTab(cards[0], col)) {
                var top = tab[col][tab[col].length - 1]
                hint = !top ? "Only a King can go in an empty column (switch Rule to allow any)"
                     : "Needs a " + (red(top) ? "black " : "red ") + ["", "", "", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q"][top.r] + " on that column"
                hintTimer.restart(); return false }
            snapshot(); removeSel(); var t = clone(tab); t[col] = t[col].concat(cards); tab = t }
        moves++; sel = null; save()
        if (!inAuto && root.setting("games.autoHome", false) === true) autoAll()
        return true
    }
    function autoFound() {                   // send this selection home if it fits
        var cards = picked(); if (cards.length !== 1) return false
        return moveTo("found", cards[0].s)
    }
    function tapStock() {
        snapshot(); sel = null
        if (stock.length) { var s = stock.slice(), w = waste.slice(), n = root.setting("games.klondikeDraw", 1) === 3 ? 3 : 1
            while (n-- > 0 && s.length) { var c = s.pop(); c.up = true; w.push(c) }
            stock = s; waste = w }
        else { stock = waste.slice().reverse().map(function(x) { x.up = false; return x }); waste = [] }
        moves++; save()
    }
    function tapTab(c, i) {
        if (sel) {
            if (sel.src === "tab" && sel.col === c && sel.idx === i) { if (!autoFound()) sel = null; return }
            if (moveTo("tab", c)) return
        }
        if (i >= 0 && tab[c][i].up) sel = { src: "tab", col: c, idx: i }; else sel = null
    }
    property bool inAuto: false
    function autoAll() {
        inAuto = true
        var again = true
        while (again) { again = false
            for (var c = 0; c < 7 && !again; c++) if (tab[c].length) { sel = { src: "tab", col: c, idx: tab[c].length - 1 }; if (autoFound()) again = true }
            if (!again && waste.length) { sel = { src: "waste" }; if (autoFound()) again = true } }
        sel = null; inAuto = false
    }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("solitaire") || "null"); if (o && o.tab) { stock = o.stock; waste = o.waste; found = o.found; tab = o.tab; moves = o.moves; if (o.anyToEmpty !== undefined) anyToEmpty = o.anyToEmpty } else newGame() } catch (e) { newGame() } }
    AppHeader { id: hd; title: "Solitaire"; note: so.won ? "SOLVED IN " + so.moves : so.stuck ? "NO MOVES LEFT" : so.moves + " MOVES" }
    Item {
        id: top; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 172
        // stock
        Item { x: 0; width: 114; height: 160
            Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.color: "#bbb"; border.width: 3
                Text { anchors.centerIn: parent; text: "↻"; font.family: "DejaVu Sans"; font.pixelSize: 60; color: "#bbb" } }
            Card { visible: so.stock.length > 0; up: false; s: 0.95 }
            MouseArea { anchors.fill: parent; onClicked: so.tapStock() } }
        // waste
        Item { x: so.cw; width: 114; height: 160
            Card { visible: so.waste.length > 0; readonly property var c: so.waste[so.waste.length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.95
                   picked: so.sel !== null && so.sel.src === "waste" }
            MouseArea { anchors.fill: parent; onClicked: { if (!so.waste.length) return; if (so.sel && so.sel.src === "waste") { if (!so.autoFound()) so.sel = null } else so.sel = { src: "waste" } } } }
        // foundations
        Repeater { model: 4
            Item { x: (3 + index) * so.cw; width: 114; height: 160
                Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.color: "#bbb"; border.width: 3
                    Text { anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]; font.family: "DejaVu Sans"; font.pixelSize: 64; color: "#ccc" } }
                Card { visible: so.found[index].length > 0; readonly property var c: so.found[index][so.found[index].length - 1]; rank: c ? c.r : 1; suit: c ? c.s : 0; s: 0.95
                       picked: so.sel !== null && so.sel.src === "found" && so.sel.col === index }
                MouseArea { anchors.fill: parent; onClicked: { if (so.sel && so.moveTo("found", index)) return
                                                               if (so.found[index].length) so.sel = { src: "found", col: index }; else so.sel = null } } } }
    }
    Item {
        id: tableau; anchors.top: top.bottom; anchors.topMargin: 18; width: 858; height: 1180
        Repeater { model: 7
            Item {
                readonly property int c: index
                readonly property var col: so.tab[index]
                readonly property real step: col.length > 14 ? 40 : 52
                x: index * so.cw; width: 114; height: parent.height
                Rectangle { width: 114; height: 160; radius: 12; color: "transparent"; border.color: "#ddd"; border.width: 3 }
                MouseArea { anchors.fill: parent; onClicked: so.tapTab(parent.c, -1) }
                Repeater { model: parent.col
                    Card { readonly property real yy: { var y = 0; for (var k = 0; k < index; k++) y += parent.col[k].up ? parent.step : 26; return y }
                           y: yy; rank: modelData.r; suit: modelData.s; up: modelData.up; s: 0.95
                           picked: so.sel !== null && so.sel.src === "tab" && so.sel.col === parent.c && index >= so.sel.idx
                           MouseArea { anchors.fill: parent; onClicked: so.tapTab(parent.parent.c, index) } } }
            }
        }
    }
    Caps { anchors.bottom: btnRow.top; anchors.bottomMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter; text: (so.hint || (so.stuck ? "No moves left that get you anywhere. Undo or deal again." : "")).toUpperCase(); color: root.accent; font.pixelSize: 18 }
    Row { id: btnRow; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: 201; size: 28; caption: "New deal"; filledWhen: so.won || so.stuck; busy: so.moves > 0 && !so.won; onConfirmed: { var keep = so.anyToEmpty; so.newGame(); so.anyToEmpty = keep; so.save() } }
        Btn { width: 201; size: 28; label: "Rule: " + (so.anyToEmpty ? "any" : "Kings"); onClicked: { so.anyToEmpty = !so.anyToEmpty; so.save() } }
        Btn { width: 201; size: 28; label: "Undo"; dim: !so.undoStack.length; onClicked: if (so.undoStack.length) { var u = so.undoStack.slice(); so.restore(u.pop()); so.undoStack = u; so.save() } }
        Btn { width: 201; size: 28; label: "Auto home"; onClicked: so.autoAll() } }
}
