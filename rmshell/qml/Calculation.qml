import QtQuick
import "SolKit.js" as K
import "Calculation.js" as C
import "Stuck.js" as ST
import "Cards.js" as Cards
import "GameSave.js" as GS
Item {
    id: ca
    property var stock: []
    property int hand: -1                    // the card just turned from the stock, or -1
    property var found: [[], [], [], []]
    property var piles: [[], [], [], []]     // the four waste piles
    property var sel: null                   // {from: "hand"} or {from: pile number}
    property var undoStack: []
    property int moves: 0
    property int hints: 0
    property bool started: false             // a move was made in this game (it counts as played)
    property bool won: false
    property var rec: K.newRec()
    property real startT: Date.now()
    property real pausedAt: 0
    property int solvedSecs: 0
    property int tick: 0
    property string hint: ""
    readonly property string autoMode: root.setting("games.calculation.auto", "safe")
    readonly property bool lightOn: root.setting("games.calculation.highlight", true) !== false
    readonly property bool helperOn: root.setting("games.calculation.helper", true) !== false
    readonly property bool warnOn: root.setting("games.calculation.stuckWarn", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool liveTime: root.setting("games.liveTimer", true) !== false
    // header and win lines: the moves, the time and the hints used, each one sentence
    function movesText() { return hints === 0 ? root.t("%1 MOVES", moves) : hints === 1 ? root.t("%1 MOVES · 1 HINT", moves) : root.t("%1 MOVES · %2 HINTS", moves, hints) }
    function solvedText() { return hints === 0 ? root.t("SOLVED IN %1", moves) : hints === 1 ? root.t("SOLVED IN %1 · 1 HINT", moves) : root.t("SOLVED IN %1 · %2 HINTS", moves, hints) }
    readonly property bool stuck: !won && C.isStuck(cur())
    function cur() { return { stock: stock, hand: hand, found: found, piles: piles } }
    function secs() { var t = tick; return won ? solvedSecs : GS.elapsedSec(Date.now(), startT) }
    function fitsText(card) { return C.fits(cur(), card).map(function (f) { return f + 1 }).join(" ") }

    // ---- hints ----
    property var hm: null                    // the hinted move, see Calculation.js hint()
    property string hmText: ""
    Timer { id: hmT; interval: 8000; onTriggered: ca.clearHm() }
    Timer { id: hintT; interval: 3500; onTriggered: ca.hint = "" }
    function clearHm() { hm = null; hmText = "" }
    onSelChanged: clearHm()
    function showHint() {
        if (won) return
        var h = C.hint(cur())
        if (h && !hmText) hints++
        hm = h; hmT.restart()
        if (!h) hmText = root.t("No moves left that get you anywhere. Undo or deal again.")
        else if (h.to.k === "draw") hmText = root.t("Draw from the stock")
        else if (h.to.k === "found") hmText = root.t("Move the %1 to the foundation", ST.cardName(h.card))
        else hmText = h.onto < 0 ? root.t("Move the %1 to an empty pile", ST.cardName(h.card)) : root.t("Move the %1 onto the %2", ST.cardName(h.card), ST.cardName(h.onto))
    }
    function hmFrom(from) { return hm !== null && hm.from === from }
    function hmPile(p) { return hm !== null && hm.to.k === "pile" && hm.to.p === p }

    // ---- saving ----
    function saveRec() { sys.writeData("calculation", JSON.stringify(rec)) }
    function snap() { return { stock: stock, hand: hand, found: found, piles: piles, moves: moves } }
    function saveGame() {
        var o = snap(); o.hints = hints; o.started = started; o.undo = undoStack
        o.el = GS.elapsedSec(pausedAt > 0 ? pausedAt : Date.now(), startT)
        sys.writeData("calculation_game", won ? "" : JSON.stringify(o))
    }
    function validSave(o) {
        return C.valid(o) && GS.isInt(o.moves, 0, 1e6) && GS.isInt(o.hints, 0, 1e6) && typeof o.started === "boolean" && GS.isInt(o.el, 0, 1e7) &&
               GS.isArr(o.undo) && o.undo.length <= 200 && o.undo.every(function (u) { return C.valid(u) && GS.isInt(u.moves, 0, 1e6) })
    }
    function setGame(o) { stock = o.stock; hand = o.hand; found = o.found; piles = o.piles; moves = o.moves; sel = null }
    function restoreGame() {
        var o = GS.parse(sys.readData("calculation_game"), validSave)
        if (!o) return false
        setGame(o); hints = o.hints; started = o.started; undoStack = o.undo; won = false
        startT = GS.startFor(Date.now(), o.el)
        return true
    }
    function loadRec() { var o = GS.parse(sys.readData("calculation"), K.validRec); if (o) rec = o }

    // ---- playing ----
    function newGame() {
        setGame(Object.assign(C.deal(Cards.deck(1).map(ST.encUp)), { moves: 0 }))
        undoStack = []; hints = 0; started = false; won = false; startT = Date.now(); pausedAt = 0; clearHm(); hint = ""
        saveGame()
    }
    // plays every foundation move the automatic play allows; true when it made any
    function autoPlay() {
        var any = false, m
        while ((m = C.autoMove(cur(), autoMode))) {
            var g = C.toFound(cur(), m.from, m.f)
            stock = g.stock; hand = g.hand; found = g.found; piles = g.piles; moves++; any = true
        }
        return any
    }
    function finish() {
        if (!C.won(cur())) return
        won = true; solvedSecs = Math.max(1, GS.elapsedSec(Date.now(), startT))
        rec = K.recWon(rec, solvedSecs); saveRec()
    }
    // takes g as the new position (the undo snapshot is the one before)
    function commit(g) {
        undoStack = undoStack.concat([snap()]).slice(-200)
        stock = g.stock; hand = g.hand; found = g.found; piles = g.piles; moves++; sel = null; clearHm()
        if (!started) { started = true; rec = K.recStarted(rec); saveRec() }
        autoPlay(); finish(); saveGame()
    }
    function undo() {
        if (won || !undoStack.length) return
        setGame(undoStack[undoStack.length - 1]); undoStack = undoStack.slice(0, -1); clearHm(); saveGame()
    }
    function say(t) { hint = t; hintT.restart() }
    function resume() {
        if (pausedAt > 0) { startT += Date.now() - pausedAt; pausedAt = 0 }
        if (won) return
        var before = snap()
        if (autoPlay()) { undoStack = undoStack.concat([before]).slice(-200); finish(); saveGame() }
    }
    function toFoundation(from, f) {
        var g = C.toFound(cur(), from, f)
        if (g) { commit(g); return true }
        var n = C.need(cur(), f)
        say(n ? root.t("That foundation needs %1 next", ST.RANKS[n - 1]) : root.t("That foundation is complete"))
        sel = null
        return false
    }
    function tapStock() {
        if (won) return
        sel = null
        if (hand >= 0) { say(root.t("Place the turned card first")); return }
        var g = C.draw(cur())
        if (g) commit(g)
    }
    function tapHand() {
        if (won || hand < 0) return
        if (sel && sel.from === "hand") { var fs = C.fits(cur(), hand); if (fs.length) toFoundation("hand", fs[0]); else sel = null }
        else sel = { from: "hand" }
    }
    function tapPile(p) {
        if (won) return
        if (sel && sel.from === "hand") { commit(C.toPile(cur(), p)); return }
        if (sel && sel.from === p) { var fs = C.fits(cur(), C.cardAt(cur(), p)); if (fs.length) toFoundation(p, fs[0]); else sel = null; return }
        if (piles[p].length) sel = { from: p }
        else if (hand >= 0) commit(C.toPile(cur(), p))
        else sel = null
    }
    function tapFound(f) {
        if (won || !sel) return
        toFoundation(sel.from, f)
    }
    function step(p) { var n = piles[p].length; return Math.min(46, Math.floor(900 / Math.max(1, n))) }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    Component.onDestruction: saveGame()
    Timer { interval: 1000; repeat: true; running: !ca.won && !opts.shown && ca.liveTime; onTriggered: ca.tick++ }

    AppHeader { id: hd; title: root.t("Calculation")
        note: ca.won ? ca.solvedText() : ca.stuck && ca.warnOn ? root.t("NO MOVES LEFT")
              : ca.liveTime ? root.t("%1 · %2 MOVES", K.fmtTime(ca.secs()), ca.moves) : root.t("%1 MOVES", ca.moves) }
    // stock, the card in hand and the four foundations
    Item { id: topRow; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 200
        Item { x: 8; width: 110; height: 155
            Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 2 }
            Card { visible: ca.stock.length > 0; up: false; s: 0.92 }
            Rectangle { visible: ca.hm !== null && ca.hm.to.k === "draw"; anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
            MouseArea { anchors.fill: parent; onClicked: ca.tapStock() }
            Caps { y: 160; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: "#777"; text: ca.stock.length } }
        Item { x: 129; width: 110; height: 155
            Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#ddd"; border.width: 2 }
            Card { visible: ca.hand >= 0; rank: ST.rk(Math.max(0, ca.hand)); suit: ST.su(Math.max(0, ca.hand)); s: 0.92
                   picked: ca.sel !== null && ca.sel.from === "hand"
                   Rectangle { visible: ca.lightOn && !parent.picked && ca.hand >= 0 && C.fits(ca.cur(), ca.hand).length > 0; x: 0; y: 0; width: 7; height: parent.height; radius: 3; color: root.blue }
                   Rectangle { visible: ca.hmFrom("hand"); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent } }
            Rectangle { visible: ca.helperOn && ca.hand >= 0 && ca.fitsText(ca.hand) !== ""; anchors.right: parent.right; anchors.rightMargin: 6; y: 106; width: fh.width + 14; height: 38; radius: 8; color: "white"; border.width: 2; border.color: "black"
                        Text { id: fh; anchors.centerIn: parent; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(24); text: ca.hand >= 0 ? ca.fitsText(ca.hand) : "" } }
            MouseArea { anchors.fill: parent; onClicked: ca.tapHand() } }
        Repeater { model: 4
            Item { x: 280 + index * 121; width: 110; height: 200
                Rectangle { width: 110; height: 155; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 2 }
                Card { visible: ca.found[index].length > 0; readonly property int v: ca.found[index].length ? ca.found[index][ca.found[index].length - 1] : 0
                       rank: ST.rk(v); suit: ST.su(v); s: 0.92 }
                Rectangle { visible: ca.hm !== null && ca.hm.to.k === "found" && ca.hm.to.f === index; x: -5; y: -5; width: 120; height: 165; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                Caps { y: 160; width: 110; horizontalAlignment: Text.AlignHCenter; color: "#777"
                       text: "+" + (index + 1) + (C.need(ca.cur(), index) ? " → " + ST.RANKS[C.need(ca.cur(), index) - 1] : " ✓") }
                MouseArea { width: 110; height: 155; onClicked: ca.tapFound(index) } } }
    }
    // the four waste piles
    Item { id: tabl; anchors.top: topRow.bottom; anchors.topMargin: 30; width: 858; height: 1000
        Repeater { model: 4
            Item { id: pileBox; readonly property int p: index; x: index * 214; width: 200; height: tabl.height
                Rectangle { x: 45; width: 110; height: 155; radius: 10; color: "transparent"; border.color: ca.hmPile(pileBox.p) ? root.accent : "#ddd"; border.width: ca.hmPile(pileBox.p) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: ca.tapPile(pileBox.p) }
                Repeater { model: ca.piles[pileBox.p]
                    Card { x: 45; y: index * ca.step(pileBox.p); rank: ST.rk(modelData); suit: ST.su(modelData); s: 0.92
                           readonly property bool isTop: index === ca.piles[pileBox.p].length - 1
                           picked: isTop && ca.sel !== null && ca.sel.from === pileBox.p
                           Rectangle { visible: ca.lightOn && parent.isTop && !parent.picked && C.fits(ca.cur(), modelData).length > 0; x: 0; y: 0; width: 7; height: parent.height; radius: 3; color: root.blue }
                           Rectangle { visible: parent.isTop && ca.hmFrom(pileBox.p); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                           Rectangle { visible: ca.helperOn && parent.isTop && ca.fitsText(modelData) !== ""; anchors.right: parent.right; anchors.rightMargin: 6; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                                       width: ph.width + 14; height: 38; radius: 8; color: "white"; border.width: 2; border.color: "black"
                                       Text { id: ph; anchors.centerIn: parent; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(24); text: ca.fitsText(modelData) } } } } } }
    }
    SolWin { visible: ca.won; y: 560
        lines: [root.t("Time %1", K.fmtTime(ca.solvedSecs)), ca.movesText()] }
    Caps { id: recLine; anchors.bottom: msg.top; anchors.bottomMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#777"; font.capitalization: Font.AllUppercase
           text: root.t("WON %1 OF %2 · BEST %3", ca.rec.won, ca.rec.played, ca.rec.best ? K.fmtTime(ca.rec.best) : "–") }
    Caps { id: msg; anchors.bottom: btns.top; anchors.bottomMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; color: root.accent; font.capitalization: Font.AllUppercase
           text: ca.hmText || ca.hint || (ca.stuck && ca.warnOn ? root.t("No moves left that get you anywhere. Undo or deal again.") : "") }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: ca.hintOn ? 201 : 274; size: 28; caption: root.t("New deal"); filledWhen: ca.won || (ca.stuck && ca.warnOn); busy: ca.started && !ca.won; onConfirmed: ca.newGame() }
        Btn { width: ca.hintOn ? 201 : 274; label: root.t("Undo"); dim: ca.won || !ca.undoStack.length; onClicked: ca.undo() }
        Btn { visible: ca.hintOn; width: 201; label: root.t("Hint"); onClicked: ca.showHint() }
        Btn { width: ca.hintOn ? 201 : 274; label: root.t("Options"); onClicked: { ca.pausedAt = Date.now(); opts.show() } } }
    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: ca.resume()
        SetChoice { label: root.t("AUTO-MOVE TO FOUNDATIONS"); path: "games.calculation.auto"; dflt: "safe"
                    options: [["safe", root.t("Safe moves")], ["all", root.t("All")], ["off", root.t("Off")]]
                    note: root.t("Safe moves: a card goes to its foundation by itself when only one foundation can take it. All: also when two can; the lower one is used.") }
        SetToggle { label: root.t("SHOW WHICH FOUNDATION A CARD FITS"); path: "games.calculation.helper"; dflt: true; note: root.t("The card in hand and the top cards of the piles show the numbers of the foundations they can go on.") }
        SetToggle { label: root.t("HIGHLIGHT PLAYABLE CARDS"); path: "games.calculation.highlight"; dflt: true; note: root.t("A blue bar marks a card that can go on a foundation now.") }
        SetToggle { label: root.t("SHOW STUCK WARNING"); path: "games.calculation.stuckWarn"; dflt: true; note: root.t("Says so when the stock is used up and no pile can move.") } }
}
