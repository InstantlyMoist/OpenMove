import QtQuick
import "SolKit.js" as K
import "Scorpion.js" as S
import "Stuck.js" as ST
import "Cards.js" as Cards
import "GameSave.js" as GS
Item {
    id: sc
    property var tab: []
    property var res: []
    property var done: []                    // suits built King to Ace and put aside
    property var sel: null                   // {col, idx}: a face-up card, picked up with every card on it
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
    property var playable: ({})              // "col:idx" of cards that have somewhere to go
    readonly property bool autoClear: root.setting("games.scorpion.autoClear", true) !== false
    readonly property bool lightOn: root.setting("games.scorpion.highlight", true) !== false
    readonly property bool warnOn: root.setting("games.scorpion.stuckWarn", true) !== false
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    readonly property bool liveTime: root.setting("games.liveTimer", true) !== false
    // header and win lines: the moves, the time and the hints used, each one sentence
    function movesText() { return hints === 0 ? root.t("%1 MOVES", moves) : hints === 1 ? root.t("%1 MOVES · 1 HINT", moves) : root.t("%1 MOVES · %2 HINTS", moves, hints) }
    function solvedText() { return hints === 0 ? root.t("SOLVED IN %1", moves) : hints === 1 ? root.t("SOLVED IN %1 · 1 HINT", moves) : root.t("SOLVED IN %1 · %2 HINTS", moves, hints) }
    function cur() { return { tab: tab, res: res, done: done } }
    function secs() { var t = tick; return won ? solvedSecs : GS.elapsedSec(Date.now(), startT) }

    // ---- hints and "no moves left": a search that runs a slice at a time ----
    property var srch: null
    property bool srchDone: false
    property bool stuck: false
    property bool hintWant: false
    property var hm: null                    // the hinted move, see Stuck.js scorpionSearch() ({deal: true} for the reserve)
    property string hmText: ""
    Timer { id: hmT; interval: 8000; onTriggered: sc.clearHm() }
    Timer { id: hintT; interval: 3500; onTriggered: sc.hint = "" }
    Timer { id: srchT; interval: 30; repeat: true; running: sc.srch !== null && !sc.srchDone && !opts.shown
            onTriggered: if (sc.srch.run(25)) sc.searchDone() }
    function clearHm() { hm = null; hmText = ""; hintWant = false }
    onSelChanged: clearHm()
    function restartSearch() {
        stuck = false; srchDone = false; srch = null
        if (won) return
        srch = ST.scorpionSearch({ tab: tab, res: res })
    }
    function searchDone() {
        srchDone = true
        stuck = srch.result.stuck
        if (hintWant) applyHint()
    }
    // hint lines from Stuck.js describe():
    // t: "Deal the reserve"
    // t: "Move the %1"  // t: "Move the %1 and turn up a card"
    // t: "Move the %1 onto the %2"  // t: "Move the %1 onto the %2 and turn up a card"
    // t: "Move the %1 to an empty column"  // t: "Move the %1 to an empty column and turn up a card"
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
    function hmCard(c, i) { return hm !== null && !hm.deal && ((hm.from.c === c && i >= hm.from.i) || (hm.to.c === c && i === tab[c].length - 1)) }
    function hmEmpty(c) { return hm !== null && !hm.deal && hm.to.c === c && tab[c].length === 0 }

    // ---- saving ----
    function saveRec() { sys.writeData("scorpion", JSON.stringify(rec)) }
    function saveGame() {
        sys.writeData("scorpion_game", won ? "" : JSON.stringify({ tab: tab, res: res, done: done, moves: moves, hints: hints, started: started,
                                                                    el: GS.elapsedSec(pausedAt > 0 ? pausedAt : Date.now(), startT), undo: undoStack }))
    }
    function validSave(o) {
        return S.valid(o) && GS.isInt(o.moves, 0, 1e6) && GS.isInt(o.hints, 0, 1e6) && typeof o.started === "boolean" && GS.isInt(o.el, 0, 1e7) &&
               GS.isArr(o.undo) && o.undo.length <= 200 && o.undo.every(function (u) { return S.valid(u) && GS.isInt(u.moves, 0, 1e6) })
    }
    function restoreGame() {
        var o = GS.parse(sys.readData("scorpion_game"), validSave)
        if (!o) return false
        tab = o.tab; res = o.res; done = o.done; moves = o.moves; hints = o.hints; started = o.started; undoStack = o.undo
        startT = GS.startFor(Date.now(), o.el); won = false; sel = null; afterChange()
        return true
    }
    function loadRec() { var o = GS.parse(sys.readData("scorpion"), K.validRec); if (o) rec = o }

    // ---- playing ----
    function afterChange() {
        var p = {}
        for (var a = 0; a < 7; a++) for (var i = 0; i < tab[a].length; i++)
            for (var b = 0; b < 7 && !p[a + ":" + i]; b++) if (S.canMove(tab, a, i, b)) p[a + ":" + i] = true
        playable = p
        clearHm(); restartSearch()
    }
    function newGame() {
        var g = S.deal(Cards.deck(1).map(ST.encUp))
        tab = g.tab; res = g.res; done = []; undoStack = []; moves = 0; hints = 0; started = false; won = false; sel = null
        startT = Date.now(); pausedAt = 0; clearHm(); hint = ""
        saveGame(); afterChange()
    }
    // pushes the position before a change onto the undo stack
    function snapshot() { undoStack = undoStack.concat([{ tab: tab, res: res, done: done, moves: moves }]).slice(-200) }
    // after any change: put finished suits aside, check for the win, save
    function settle() {
        if (autoClear) { var c = S.clearDone(cur()); if (c) { tab = c.tab; done = c.done } }
        if (S.won(cur())) {
            won = true; solvedSecs = Math.max(1, GS.elapsedSec(Date.now(), startT))
            rec = K.recWon(rec, solvedSecs); saveRec()
        }
        saveGame(); afterChange()
    }
    // takes the game g as the new position (one move)
    function commit(g) {
        snapshot()
        tab = g.tab; res = g.res; done = g.done; moves++; sel = null
        if (!started) { started = true; rec = K.recStarted(rec); saveRec() }
        settle()
    }
    function undo() {
        if (won || !undoStack.length) return
        var o = undoStack[undoStack.length - 1]
        tab = o.tab; res = o.res; done = o.done; moves = o.moves; undoStack = undoStack.slice(0, -1); sel = null
        saveGame(); afterChange()
    }
    function say(t) { hint = t; hintT.restart() }
    function dealRes() {
        if (won) return
        var g = S.dealReserve(cur())
        if (g) commit(g)
    }
    // tap a card (i >= 0) or the empty space of column c (i = -1)
    function tapCol(c, i) {
        if (won) return
        if (sel && sel.col !== c) {
            var g = S.move(cur(), sel.col, sel.idx, c)
            if (g) { commit(g); return }
            say(tab[c].length ? root.t("It goes onto the next higher card of the same suit")
                : ST.rk(tab[sel.col][sel.idx]) === 13 ? root.t("That card can't go there") : root.t("Only a King can go in an empty column"))
            sel = null
        } else if (sel && i === sel.idx) { sel = null; return }
        if (i < 0) return
        if (S.isUp(tab[c][i])) sel = { col: c, idx: i }
        else say(root.t("Face-down cards can't move"))
    }
    function resume() {
        if (pausedAt > 0) { startT += Date.now() - pausedAt; pausedAt = 0 }
        if (autoClear && !won && S.clearDone(cur())) { snapshot(); settle() }       // not a move of the player's
    }
    function yOf(c, k) {
        var col = tab[c] || [], f = fit(c), y = 0
        for (var j = 0; j < k; j++) y += (S.isUp(col[j]) ? 44 : 22) * f
        return y
    }
    function fit(c) {                        // squeeze a long column to the room there is
        var col = tab[c] || [], h = 0
        for (var j = 0; j < col.length; j++) h += S.isUp(col[j]) ? 44 : 22
        return h > 840 ? 840 / h : 1
    }

    Component.onCompleted: { loadRec(); if (!restoreGame()) newGame()
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    Component.onDestruction: saveGame()
    Timer { interval: 1000; repeat: true; running: !sc.won && !opts.shown && sc.liveTime; onTriggered: sc.tick++ }

    AppHeader { id: hd; title: root.t("Scorpion")
        note: sc.won ? sc.solvedText() : sc.stuck && sc.warnOn ? root.t("NO MOVES LEFT")
              : sc.liveTime ? root.t("%1 · %2 MOVES", K.fmtTime(sc.secs()), sc.moves) : root.t("%1 MOVES", sc.moves) }
    // the reserve, and the four suits once built and put aside
    Item { id: topRow; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 155
        Item { width: 110; height: 155
            Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#bbb"; border.width: 2 }
            Repeater { model: sc.res.length
                Card { x: index * 12; y: index * 4; up: false; s: 0.92 } }
            Rectangle { visible: sc.hm !== null && sc.hm.deal === true; anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
            MouseArea { anchors.fill: parent; onClicked: sc.dealRes() } }
        Text { x: 200; anchors.verticalCenter: parent.verticalCenter; width: 300; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(26); color: "#666"
               text: sc.res.length ? root.t("Tap the reserve to deal one card onto each of the first three columns") : root.t("Build each suit from King down to Ace") }
        Repeater { model: 4
            Item { x: 858 - 4 * 84 + index * 84; width: 78; height: 109
                Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.color: "#bbb"; border.width: 2 }
                Text { anchors.centerIn: parent; text: ["♠", "♥", "♦", "♣"][index]; font.family: "DejaVu Sans"; font.pixelSize: 44; color: index === 1 || index === 2 ? "#e9b3b6" : "#ccc" }
                Card { visible: sc.done.indexOf(index) >= 0; rank: 13; suit: index; s: 0.65 } } }
    }
    // seven columns
    Item { id: tabl; anchors.top: topRow.bottom; anchors.topMargin: 22; width: 858; height: 1000
        Repeater { model: 7
            Item { id: colBox; readonly property int c: index; x: 8 + index * 121; width: 110; height: tabl.height
                Rectangle { width: 110; height: 155; radius: 10; color: "transparent"; border.color: sc.hmEmpty(colBox.c) ? root.accent : "#ddd"; border.width: sc.hmEmpty(colBox.c) ? 5 : 2 }
                MouseArea { anchors.fill: parent; onClicked: sc.tapCol(colBox.c, -1) }
                Repeater { model: sc.tab[colBox.c] || []
                    Card { y: sc.yOf(colBox.c, index); rank: ST.rk(modelData); suit: ST.su(modelData); up: S.isUp(modelData); s: 0.92; suitBeside: true
                           picked: sc.sel !== null && sc.sel.col === colBox.c && index >= sc.sel.idx
                           Rectangle { visible: sc.lightOn && !parent.picked && sc.playable[colBox.c + ":" + index] === true; x: 0; y: 0; width: 7; height: parent.height; radius: 3; color: root.blue }
                           Rectangle { visible: sc.hmCard(colBox.c, index); anchors.fill: parent; anchors.margins: -5; radius: 12; color: "transparent"; border.width: 5; border.color: root.accent }
                           MouseArea { anchors.fill: parent; onClicked: sc.tapCol(colBox.c, index) } } } } } }
    SolWin { visible: sc.won; y: 560
        lines: [root.t("Time %1", K.fmtTime(sc.solvedSecs)), sc.movesText()] }
    Caps { id: recLine; anchors.bottom: msg.top; anchors.bottomMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#777"; font.capitalization: Font.AllUppercase
           text: root.t("WON %1 OF %2 · BEST %3", sc.rec.won, sc.rec.played, sc.rec.best ? K.fmtTime(sc.rec.best) : "–") }
    Caps { id: msg; anchors.bottom: btns.top; anchors.bottomMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; color: root.accent; font.capitalization: Font.AllUppercase
           text: sc.hmText || (sc.hintWant ? root.t("Looking for a move…") : "") || sc.hint || (sc.stuck && sc.warnOn && !sc.won ? root.t("No moves left that get you anywhere. Undo or deal again.") : "") }
    Row { id: btns; anchors.bottom: parent.bottom; spacing: 18
        NewBtn { width: sc.hintOn ? 201 : 274; size: 28; caption: root.t("New deal"); filledWhen: sc.won || (sc.stuck && sc.warnOn); busy: sc.started && !sc.won; onConfirmed: sc.newGame() }
        Btn { width: sc.hintOn ? 201 : 274; label: root.t("Undo"); dim: sc.won || !sc.undoStack.length; onClicked: sc.undo() }
        Btn { visible: sc.hintOn; width: 201; label: root.t("Hint"); onClicked: sc.showHint() }
        Btn { width: sc.hintOn ? 201 : 274; label: root.t("Options"); onClicked: { sc.pausedAt = Date.now(); opts.show() } } }
    OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: sc.resume()
        SetToggle { label: root.t("PUT FINISHED SUITS ASIDE"); path: "games.scorpion.autoClear"; dflt: true; note: root.t("A suit built from King down to Ace moves out of its column by itself. Off: it stays where it is.") }
        SetToggle { label: root.t("HIGHLIGHT PLAYABLE CARDS"); path: "games.scorpion.highlight"; dflt: true; note: root.t("A blue bar marks every face-up card that has somewhere to go.") }
        SetToggle { label: root.t("SHOW STUCK WARNING"); path: "games.scorpion.stuckWarn"; dflt: true; note: root.t("Says so when no sequence of moves gets you anywhere.") } }
}
