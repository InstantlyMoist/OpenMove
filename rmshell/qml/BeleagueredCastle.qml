import QtQuick
import "SolKit.js" as K
import "BeleagueredCastle.js" as B
import "Stuck.js" as ST
import "Cards.js" as Cards
import "GameSave.js" as GS
// Beleaguered Castle; StreetsAlleys.qml is the same page with kind "streets" (own title, save and options).
Item {
    id: bc
    property string kind: "castle"
    readonly property string dn: kind === "castle" ? "beleagueredcastle" : "streetsalleys"        // data name
    readonly property string sp: kind === "castle" ? "games.beleagueredcastle" : "games.streetsalleys"   // options path
    property var tab: []
    property var found: [0, 0, 0, 0]         // cards on each suit foundation
    property int sel: -1                     // the column whose top card is picked up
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
    readonly property string autoMode: root.setting(sp + ".auto", "safe")
    readonly property bool lightOn: root.setting(sp + ".highlight", true) !== false
    readonly property bool warnOn: root.setting(sp + ".stuckWarn", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool liveTime: root.setting("games.liveTimer", true) !== false
    // header and win lines: the moves, the time and the hints used, each one sentence
    function movesText() { return hints === 0 ? root.t("%1 MOVES", moves) : hints === 1 ? root.t("%1 MOVES · 1 HINT", moves) : root.t("%1 MOVES · %2 HINTS", moves, hints) }
    function solvedText() { return hints === 0 ? root.t("SOLVED IN %1", moves) : hints === 1 ? root.t("SOLVED IN %1 · 1 HINT", moves) : root.t("SOLVED IN %1 · %2 HINTS", moves, hints) }
    function cur() { return { tab: tab, found: found } }
    function secs() { var t = tick; return won ? solvedSecs : GS.elapsedSec(Date.now(), startT) }
    function playable(c) {
        var col = tab[c]
        if (!col.length) return false
        if (B.canFound(col[col.length - 1], found)) return true
        for (var b = 0; b < 8; b++) if (b !== c && tab[b].length && B.canCol(col[col.length - 1], tab[b])) return true
        return false
    }

    // ---- hints and "no moves left": a search that runs a slice at a time ----
    property var srch: null
    property bool srchDone: false
    property bool stuck: false
    property bool hintWant: false
    property var hm: null                    // the hinted move, see Stuck.js castleSearch()
    property string hmText: ""
    Timer { id: hmT; interval: 8000; onTriggered: bc.clearHm() }
    Timer { id: hintT; interval: 3500; onTriggered: bc.hint = "" }
    Timer { id: srchT; interval: 30; repeat: true; running: bc.srch !== null && !bc.srchDone && !opts.shown
            onTriggered: if (bc.srch.run(25)) bc.searchDone() }
    function clearHm() { hm = null; hmText = ""; hintWant = false }
    onSelChanged: clearHm()
    function restartSearch() {
        stuck = false; srchDone = false; srch = null
        if (won) return
        srch = ST.castleSearch(cur())
    }
    function searchDone() {
        srchDone = true
        stuck = srch.result.stuck
        if (hintWant) applyHint()
    }
    // hint lines from Stuck.js describe():
    // t: "Move the %1 to the foundation"
    // t: "Move the %1 onto the %2"  // t: "Move the %1 to an empty column"
    function applyHint() {
        hintWant = false
        var r = srch.result
        if (r.move && !hmText) hints++
        hm = r.move; hmT.restart()
        hmText = r.move ? root.t(ST.describe(r.move)) : r.stuck ? root.t("No moves left that get you anywhere. Undo or deal again.") : root.t("No hint: no clear next step. Try Undo or a different order.")
    }
    function showHint() {
        if (won) return
        hintWant = true
        if (srchDone) applyHint()
    }
    function hmCol(c) { return hm !== null && (hm.from.c === c || (hm.to.k === "tab" && hm.to.c === c && tab[c].length > 0)) }
    function hmEmpty(c) { return hm !== null && hm.to.k === "tab" && hm.to.c === c && tab[c].length === 0 }

    // ---- saving ----
    function saveRec() { sys.writeData(dn, JSON.stringify(rec)) }
    function snap() { return { tab: tab, found: found, moves: moves } }
    function saveGame() {
        var o = snap(); o.hints = hints; o.started = started; o.undo = undoStack
        o.el = GS.elapsedSec(pausedAt > 0 ? pausedAt : Date.now(), startT)
        sys.writeData(dn + "_game", won ? "" : JSON.stringify(o))
    }
    function validSave(o) {
        return B.valid(o) && GS.isInt(o.moves, 0, 1e6) && GS.isInt(o.hints, 0, 1e6) && typeof o.started === "boolean" && GS.isInt(o.el, 0, 1e7) &&
               GS.isArr(o.undo) && o.undo.length <= 200 && o.undo.every(function (u) { return B.valid(u) && GS.isInt(u.moves, 0, 1e6) })
    }
    function setGame(o) { tab = o.tab; found = o.found; moves = o.moves; sel = -1 }
    function restoreGame() {
        var o = GS.parse(sys.readData(dn + "_game"), validSave)
        if (!o) return false
        setGame(o); hints = o.hints; started = o.started; undoStack = o.undo; won = false
        startT = GS.startFor(Date.now(), o.el); restartSearch()
        return true
    }
    function loadRec() { var o = GS.parse(sys.readData(dn), K.validRec); if (o) rec = o }

    // ---- playing ----
    function newGame() {
        setGame(Object.assign(B.deal(Cards.deck(1).map(ST.encUp), kind), { moves: 0 }))
        undoStack = []; hints = 0; started = false; won = false; startT = Date.now(); pausedAt = 0; clearHm(); hint = ""
        autoPlay(); moves = 0; saveGame(); restartSearch()
    }
    // plays every foundation move the automatic play allows; true when it made any
    function autoPlay() {
        var any = false, m
        while ((m = B.autoMove(cur(), autoMode))) {
            var g = B.move(cur(), m.a, { k: "found" })
            tab = g.tab; found = g.found; moves++; any = true
        }
        return any
    }
    function finish() {
        if (!B.won(cur())) return
        won = true; solvedSecs = Math.max(1, GS.elapsedSec(Date.now(), startT))
        rec = K.recWon(rec, solvedSecs); saveRec()
    }
    // takes g as the new position (the undo snapshot is the one before)
    function commit(g) {
        undoStack = undoStack.concat([snap()]).slice(-200)
        tab = g.tab; found = g.found; moves++; sel = -1; clearHm()
        if (!started) { started = true; rec = K.recStarted(rec); saveRec() }
        autoPlay(); finish(); saveGame(); restartSearch()
    }
    function undo() {
        if (won || !undoStack.length) return
        setGame(undoStack[undoStack.length - 1]); undoStack = undoStack.slice(0, -1); clearHm(); saveGame(); restartSearch()
    }
    function say(t) { hint = t; hintT.restart() }
    function resume() {
        if (pausedAt > 0) { startT += Date.now() - pausedAt; pausedAt = 0 }
        if (won) return
        var before = snap()
        if (autoPlay()) { undoStack = undoStack.concat([before]).slice(-200); finish(); saveGame(); restartSearch() }
    }
    // the top card of column c goes to its foundation; when it can't, say so unless asked quietly (tapping the picked-up card again)
    function toFoundation(c, quiet) {
        var g = B.move(cur(), c, { k: "found" })
        if (g) commit(g)
        else { if (!quiet) say(root.t("That card needs to be the next rank up")); sel = -1 }
    }
    function tapCol(c) {
        if (won) return
        if (sel < 0) { if (tab[c].length) sel = c; return }
        if (sel === c) { toFoundation(c, true); return }
        var g = B.move(cur(), sel, { k: "col", c: c })
        if (g) { commit(g); return }
        say(root.t("Only a card one rank lower can go on a column"))
        sel = tab[c].length ? c : -1
    }
    function tapFound(f) {
        if (won || sel < 0) return
        if (ST.su(tab[sel][tab[sel].length - 1]) !== f) { say(root.t("That foundation is for another suit")); sel = -1; return }
        toFoundation(sel)
    }
    function step(c) { return Math.max(26, Math.min(52, Math.floor(950 / Math.max(1, tab[c].length)))) }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    Component.onDestruction: saveGame()
    Timer { interval: 1000; repeat: true; running: !bc.won && !opts.shown && bc.liveTime; onTriggered: bc.tick++ }

    AppHeader { id: hd; title: bc.kind === "castle" ? root.t("Beleaguered Castle") : root.t("Streets & Alleys")
        note: bc.won ? bc.solvedText() : bc.stuck && bc.warnOn ? root.t("NO MOVES LEFT")
              : bc.liveTime ? root.t("%1 · %2 MOVES", K.fmtTime(bc.secs()), bc.moves) : root.t("%1 MOVES", bc.moves) }
    // foundations, one per suit (spades, hearts, diamonds, clubs)
    Item { id: fRow; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 143
        Repeater { model: 4
            Item { x: index * 108; width: 102; height: 143
                Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 2 }
                Text { visible: bc.found[index] === 0; anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]
                       font.family: "DejaVu Sans"; font.pixelSize: 52; color: index === 1 || index === 2 ? "#e9b3b6" : "#ccc" }
                Card { visible: bc.found[index] > 0; rank: Math.max(1, bc.found[index]); suit: index; s: 0.85 }
                Rectangle { visible: bc.hm !== null && bc.hm.to.k === "found" && bc.hm.to.f === index; anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: bc.tapFound(index) } } }
        Text { x: 450; anchors.verticalCenter: parent.verticalCenter; width: 400; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(26); color: "#666"
               text: root.t("Build each suit up from Ace to King") }
    }
    // eight columns
    Item { id: tabl; anchors.top: fRow.bottom; anchors.topMargin: 24; width: 858; height: 1000
        Repeater { model: 8
            Item { id: colBox; readonly property int c: index; x: index * 108; width: 102; height: tabl.height
                Rectangle { width: 102; height: 143; radius: 10; color: "transparent"; border.color: bc.hmEmpty(colBox.c) ? root.accent : "#ddd"; border.width: bc.hmEmpty(colBox.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: bc.tapCol(colBox.c) }
                Repeater { model: bc.tab[colBox.c] || []
                    Card { y: index * bc.step(colBox.c); rank: ST.rk(modelData); suit: ST.su(modelData); s: 0.85
                           readonly property bool isTop: index === bc.tab[colBox.c].length - 1
                           picked: isTop && bc.sel === colBox.c
                           Rectangle { visible: bc.lightOn && parent.isTop && !parent.picked && bc.playable(colBox.c); x: 0; y: 0; width: 7; height: parent.height; radius: 3; color: root.blue }
                           Rectangle { visible: parent.isTop && bc.hmCol(colBox.c); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent } } } } } }
    SolWin { visible: bc.won; y: 560
        lines: [root.t("Time %1", K.fmtTime(bc.solvedSecs)), bc.movesText()] }
    Caps { id: recLine; anchors.bottom: msg.top; anchors.bottomMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#777"; font.capitalization: Font.AllUppercase
           text: root.t("WON %1 OF %2 · BEST %3", bc.rec.won, bc.rec.played, bc.rec.best ? K.fmtTime(bc.rec.best) : "–") }
    Caps { id: msg; anchors.bottom: btns.top; anchors.bottomMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; color: root.accent; font.capitalization: Font.AllUppercase
           text: bc.hmText || (bc.hintWant ? root.t("Looking for a move…") : "") || bc.hint || (bc.stuck && bc.warnOn && !bc.won ? root.t("No moves left that get you anywhere. Undo or deal again.") : "") }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: bc.hintOn ? 201 : 274; size: 28; caption: root.t("New deal"); filledWhen: bc.won || (bc.stuck && bc.warnOn); busy: bc.started && !bc.won; onConfirmed: bc.newGame() }
        Btn { width: bc.hintOn ? 201 : 274; label: root.t("Undo"); dim: bc.won || !bc.undoStack.length; onClicked: bc.undo() }
        Btn { visible: bc.hintOn; width: 201; label: root.t("Hint"); onClicked: bc.showHint() }
        Btn { width: bc.hintOn ? 201 : 274; label: root.t("Options"); onClicked: { bc.pausedAt = Date.now(); opts.show() } } }
    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: bc.resume()
        SetChoice { label: root.t("AUTO-MOVE TO FOUNDATIONS"); path: bc.sp + ".auto"; dflt: "safe"
                    options: [["safe", root.t("Safe moves")], ["all", root.t("All")], ["off", root.t("Off")]]
                    note: root.t("Safe moves: a card goes up when no card left in the columns could still need it as a support. All: every card that can go up does.") }
        SetToggle { label: root.t("HIGHLIGHT PLAYABLE CARDS"); path: bc.sp + ".highlight"; dflt: true; note: root.t("A blue bar marks a top card that can move somewhere.") }
        SetToggle { label: root.t("SHOW STUCK WARNING"); path: bc.sp + ".stuckWarn"; dflt: true; note: root.t("Says so when no sequence of moves gets a card to a foundation.") } }
}
