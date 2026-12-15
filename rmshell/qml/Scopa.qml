import QtQuick
import "Scopa.js" as S
import "GameSave.js" as GS
Item {
    id: sc
    width: 858; height: 1600
    // seats: 0 you (bottom). Two players: 1 Tablet. Four: 1 Ada, 2 Bram (your partner), 3 Cees; you and Bram against Ada and Cees.
    // phases: play (a deal is on), dealover (the score of the deal), gameover
    readonly property var suitsRegional: ["Coppe", "Denari", "Bastoni", "Spade"]
    readonly property var suitsSpanish: ["Copas", "Oros", "Bastos", "Espadas"]
    readonly property var suitsFrench: ["Hearts", "Diamonds", "Clubs", "Spades"]   // t: "Hearts"  // t: "Diamonds"  // t: "Clubs"  // t: "Spades"
    readonly property var facesItalian: ["Fante", "Cavallo", "Re"]
    readonly property var facesSpanish: ["Sota", "Caballo", "Rey"]
    readonly property var facesFrench: ["Jack", "Queen", "King"]   // t: "Jack"  // t: "Queen"  // t: "King"
    property var st: S.newDeal("scopa", 2, 0)
    property int rev: 0                       // bumped when st changes inside (the arrays are edited in place)
    property string phase: "play"
    property int target: 11
    property var totals: [0, 0]
    property int deals: 0
    property var rec: [0, 0]                  // games won, lost
    property var lines: []                    // the message under the table, one sentence per line
    property var plays: []                    // what was played since your last turn: a list of sentence lists, the newest last
    property int pending: -1                  // the hand card you tapped while you choose what it takes
    property var pendOpts: []
    property var sel: []                      // table cards tapped so far
    property int placedId: -1                 // the card just laid on the table (ringed)
    property string hintText: ""
    property int hintI: -1
    property var hintIdxs: []

    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property string level: { var v = root.setting("games.scopa.level", "normal"); return v === "easy" || v === "hard" ? v : "normal" }
    readonly property int speed: { var v = root.setting("games.scopa.speed", 600); return typeof v === "number" && v >= 0 ? v : 600 }
    readonly property bool french: root.setting("games.scopa.suits", "regional") === "french"
    readonly property bool autoTake: root.setting("games.scopa.autoCapture", true) !== false
    readonly property bool autoOnly: root.setting("games.scopa.autoOnly", true) !== false
    readonly property bool showOpts: root.setting("games.scopa.showOptions", true) !== false
    readonly property bool live: root.setting("games.scopa.live", true) !== false
    readonly property int botMs: Math.max(30, speed)
    readonly property bool escoba: st.mode === "escoba"
    readonly property int players: st.n

    readonly property int tableLen: { rev; return st.table.length }       // the cards are read by index, so only a changed card repaints
    readonly property int handLen: { rev; return st.hands[0].length }
    function tableCard(i) { rev; return st.table[i] || { r: 1, s: 0 } }
    function handCard(i) { rev; return st.hands[0][i] || { r: 1, s: 0 } }
    readonly property var counts: { rev; return st.hands.map(function(h) { return h.length }) }
    readonly property int turnNow: { rev; return st.turn }
    readonly property int stockNow: { rev; return st.stock.length }
    readonly property var tallyNow: { rev; return S.tally(st) }
    readonly property var lastScore: { rev; return phase === "play" ? null : S.scoreDeal(st) }
    readonly property bool inProgress: { rev; return phase !== "gameover" && (deals > 0 || S.cardsLeftToPlay(st) < 36) }
    readonly property bool yourTurn: phase === "play" && turnNow === 0

    function who(p) { return p === 0 ? root.t("You") : players === 2 ? root.t("Tablet") : root.t(["Ada", "Bram", "Cees"][p - 1]) }   // t: "You"  // t: "Tablet"  // t: "Ada"  // t: "Bram"  // t: "Cees"
    function act(p, you, them) { return p === 0 ? you : them }
    function seatCaps(p) { return players === 2 ? root.t("TABLET") : p === 1 ? root.t("ADA") : p === 2 ? root.t("BRAM") : root.t("CEES") }
    function teamTurn(t) { return phase === "play" && (players === 2 ? turnNow === t : turnNow % 2 === t) }
    function teamName(t) { return players === 2 ? (t === 0 ? root.t("YOU") : root.t("TABLET")) : (t === 0 ? root.t("YOU + BRAM") : root.t("ADA + CEES")) }
    function suitName(s) { return french ? root.t(suitsFrench[s]) : escoba ? suitsSpanish[s] : suitsRegional[s] }
    function rankName(r) {
        if (r <= 7) return r === 1 && french ? root.t("Ace") : String(r)                         // t: "Ace"
        return french ? root.t(facesFrench[r - 8]) : escoba ? facesSpanish[r - 8] : facesItalian[r - 8]
    }
    function lbl(c) { return root.t("%1 of %2", rankName(c.r), suitName(c.s)) }
    function lblList(cs) { return cs.map(lbl).join(", ") }
    function say() { lines = Array.prototype.slice.call(arguments).filter(function(x) { return x !== "" }) }
    function clearHint() { hintText = ""; hintI = -1; hintIdxs = []; hintT.stop() }
    function turnPrompt() { return turnNow === 0 ? root.t("Your turn.") : root.t("%1 is thinking…", who(turnNow)) }

    // ---- saving
    function saveRec() { sys.writeData("scopa", JSON.stringify({ rec: rec })) }
    function save() {
        var game = phase === "gameover" ? null : { mode: st.mode, n: st.n, target: target, phase: phase, totals: totals, deals: deals, st: st }
        sys.writeData("scopa_game", JSON.stringify({ game: game }))
    }
    function load() {
        var okRec = function(o) { return GS.isArr(o.rec, 2) && o.rec.every(function(v) { return GS.isInt(v, 0, 1000000) }) }
        var r = GS.parse(sys.readData("scopa"), okRec)
        var d = GS.parse(sys.readData("scopa_game"), function(o) { return true })
        if (r) rec = r.rec
        else if (d && okRec(d)) { rec = d.rec; saveRec(); save() }          // once: the record used to live in scopa_game
        if (!d || !S.validGame(d.game)) return false
        var g = d.game
        target = g.target; totals = g.totals; deals = g.deals; st = g.st; phase = g.phase; rev++
        say(phase === "play" ? root.t("Welcome back. The game goes on.") : root.t("Welcome back."), phase === "play" ? turnPrompt() : "")
        schedule()
        return true
    }

    // ---- a game and its deals
    function newGame() {
        bot.stop(); clearHint()
        var mode = root.setting("games.scopa.mode", "scopa") === "escoba" ? "escoba" : "scopa"
        var n = root.setting("games.scopa.players", 2) === 4 ? 4 : 2
        var tg = mode === "escoba" ? root.setting("games.scopa.targetEscoba", 15) : root.setting("games.scopa.target", 11)
        target = mode === "escoba" ? (tg === 21 ? 21 : 15) : (tg === 16 || tg === 21 ? tg : 11)
        totals = [0, 0]; deals = 0
        startDeal(mode, n, Math.floor(Math.random() * n))
    }
    function nextDeal() { startDeal(st.mode, st.n, (st.dealer + 1) % st.n) }
    function startDeal(mode, n, dealer) {
        clearHint(); pending = -1; sel = []; pendOpts = []; placedId = -1
        st = S.newDeal(mode, n, dealer)
        phase = "play"; plays = []; rev++
        say(root.t("New deal. %1 deals.", who(dealer)),
            st.init === 0 ? "" : st.init === 1 ? act(dealer, root.t("The table adds up to 15: you take it for an escoba."), root.t("The table adds up to 15: %1 takes it for an escoba.", who(dealer)))
                      : act(dealer, root.t("The table adds up to 30: you take it for two escobas."), root.t("The table adds up to 30: %1 takes it for two escobas.", who(dealer))),
            turnPrompt())
        save(); schedule()
    }
    function endDeal() {
        var r = S.scoreDeal(st)
        totals = [totals[0] + r.pts[0], totals[1] + r.pts[1]]; deals++
        var w = S.gameWinner(totals, target)
        if (w >= 0) { var nr = rec.slice(); nr[w === 0 ? 0 : 1]++; rec = nr; phase = "gameover"; saveRec() }
        else phase = "dealover"
        save()
    }

    // ---- playing
    function needStep() { return phase === "play" && (turnNow !== 0 || (autoOnly && handLen === 1 && pending < 0)) }
    function schedule() { if (needStep()) bot.restart() }
    function step() {
        if (opts.shown || !needStep()) return
        if (turnNow !== 0) { var m = S.choose(st, turnNow, level); doPlay(turnNow, m.i, m.idxs) }
        else tapHand(0)
    }
    function doPlay(seat, i, idxs) {
        var card = st.hands[seat][i]
        var ev = S.play(st, seat, i, idxs)
        if (!ev) return
        clearHint(); pending = -1; sel = []; pendOpts = []
        placedId = idxs.length ? -1 : S.id(card)
        rev++
        var out = []
        if (idxs.length) out.push(act(seat, root.t("You take %1 with the %2.", lblList(ev.taken), lbl(card)), root.t("%1 takes %2 with the %3.", who(seat), lblList(ev.taken), lbl(card))))
        else out.push(act(seat, root.t("You lay down the %1.", lbl(card)), root.t("%1 lays down the %2.", who(seat), lbl(card))))
        if (ev.scopa) out.push(escoba ? root.t("Escoba! That is a point.") : root.t("Scopa! That is a point."))
        plays = (seat === 0 ? [] : plays).concat([out])          // the plays since your last turn
        var tail = []
        if (ev.over) {
            if (ev.swept.length) tail.push(act(st.last, root.t("You take the cards left on the table."), root.t("%1 takes the cards left on the table.", who(st.last))))
            showLog(tail)
            endDeal()
            return
        }
        if (ev.dealt) tail.push(root.t("New cards are dealt."))
        tail.push(turnPrompt())
        showLog(tail)
        save(); schedule()
    }
    // the message: the latest plays that fit (at least one), then the tail
    function showLog(tail) {
        var keep = plays.slice(), n = 5 - tail.length
        while (keep.length > 1 && (keep.length > 3 || keep.reduce(function(a, e) { return a + e.length }, 0) > n)) keep.shift()
        lines = keep.reduce(function(a, e) { return a.concat(e) }, []).concat(tail)
    }
    function tapHand(i) {
        if (!yourTurn || i >= handLen) return
        if (pending === i) { cancelPick(); return }
        var o = S.options(st.table, st.hands[0][i], st.mode)
        if (!o.length) { doPlay(0, i, []); return }
        if (o.length === 1 && autoTake && !escoba) { doPlay(0, i, o[0]); return }       // in Escoba laying down is always a choice
        clearHint(); pending = i; pendOpts = o; sel = []
        say(escoba ? root.t("Choose the cards the %1 takes, or lay it down.", lbl(st.hands[0][i])) : root.t("Choose the cards the %1 takes.", lbl(st.hands[0][i])))
    }
    function layDown() { if (pending >= 0 && S.canLay(st.table, st.hands[0][pending], st.mode)) doPlay(0, pending, []) }
    function cancelPick() { pending = -1; pendOpts = []; sel = []; say(turnPrompt()) }
    function inSomeOption(k) { return pendOpts.some(function(o) { return o.indexOf(k) >= 0 }) }
    function tapTable(k) {
        if (!yourTurn || pending < 0) return
        var at = sel.indexOf(k)
        if (at >= 0) { var rest = sel.slice(); rest.splice(at, 1); sel = rest; return }
        var next = sel.concat([k])
        if (!pendOpts.some(function(o) { return next.every(function(x) { return o.indexOf(x) >= 0 }) })) {
            say(whyNot(k)); return
        }
        sel = next
        for (var j = 0; j < pendOpts.length; j++) if (S.sameSet(pendOpts[j], next)) { doPlay(0, pending, pendOpts[j]); return }
    }
    function whyNot(k) {
        var card = st.hands[0][pending]
        if (!escoba && pendOpts.length && pendOpts[0].length === 1 && st.table[pendOpts[0][0]].r === card.r)
            return root.t("A card of the same rank must be taken on its own.")
        return escoba ? root.t("The %1 and those cards don't make 15.", lbl(card)) : root.t("Those cards don't add up to the %1.", rankName(card.r))
    }

    // ---- hints
    function hintWhy(m) {
        var n = lbl(st.hands[0][m.i])
        if (m.why === "scopa") return escoba ? root.t("Play the %1: it takes every card on the table, an escoba.", n) : root.t("Play the %1: it takes every card on the table, a scopa.", n)
        if (m.why === "seven_coins") return escoba ? root.t("Play the %1: it takes the 7 of oros.", n) : root.t("Play the %1: it takes the settebello, the 7 of coins.", n)
        if (m.why === "sevens") return escoba ? root.t("Play the %1: it takes a seven, and the sevens decide a point.", n) : root.t("Play the %1: it takes a seven, which is worth a lot in the primiera.", n)
        if (m.why === "coins") return escoba ? root.t("Play the %1: it takes several oros.", n) : root.t("Play the %1: it takes several coins.", n)
        if (m.why === "many") return root.t("Play the %1: it takes the most cards.", n)
        if (m.why === "take") return root.t("Play the %1: it takes cards from the table.", n)
        if (m.why === "safe") return escoba ? root.t("Lay down the %1: it leaves no easy escoba for the other side.", n) : root.t("Lay down the %1: it leaves no easy scopa for the other side.", n)
        return root.t("Lay down the %1: it gives away the least.", n)
    }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (!yourTurn) hintText = root.t("No hint right now.")
        else {
            var m = S.hint(st, 0)
            hintI = m.i; hintIdxs = m.idxs; hintText = hintWhy(m)
        }
        hintT.restart()
    }
    function openOptions() { bot.stop(); opts.show() }
    function playOut() {                                        // screenshot hook: finish the deal with the computer players
        while (phase === "play") { var seat = turnNow, m = S.choose(st, seat, "normal"); doPlay(seat, m.i, m.idxs) }
    }
    Timer { id: hintT; interval: 8000; onTriggered: sc.clearHint() }
    Timer { id: bot; interval: sc.botMs; onTriggered: sc.step() }
    Component.onCompleted: {
        if (!load()) newGame()
        if (root.page.indexOf("#hint") > 0) Qt.callLater(showHint)
        if (root.page.indexOf("#options") > 0) sc.openOptions()
        if (root.page.indexOf("#dealover") > 0) Qt.callLater(playOut)
    }
    Component.onDestruction: bot.stop()

    AppHeader { id: hd; title: sc.escoba ? root.t("Escoba") : root.t("Scopa"); note: root.t("W %1 · L %2", sc.rec[0], sc.rec[1]) }

    // score board
    Row { id: board; y: 124; spacing: 0
        Column { width: 286
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: sc.teamName(0); color: sc.teamTurn(0) ? root.accent : "#777"; font.pixelSize: root.fs(18) }
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: sc.totals[0]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold } }
        Column { width: 286
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("TARGET %1 · DEAL %2", sc.target, sc.deals + (sc.phase === "play" ? 1 : 0)); color: "#555"; font.pixelSize: root.fs(18) }
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("Stock %1", sc.stockNow); font.pixelSize: root.fs(32); color: "#555" } }
        Column { width: 286
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: sc.teamName(1); color: sc.teamTurn(1) ? root.accent : "#777"; font.pixelSize: root.fs(18) }
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: sc.totals[1]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold } }
    }

    // the other players: their name and the backs of their cards
    Repeater { model: sc.players - 1
        Item { id: opp; readonly property int seat: index + 1
               x: index * 858 / (sc.players - 1); y: 226; width: 858 / (sc.players - 1); height: 92
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: sc.seatCaps(opp.seat); color: sc.phase === "play" && sc.turnNow === opp.seat ? root.accent : "#333" }
            Row { y: 34; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                Repeater { model: sc.counts[opp.seat]
                    Card { up: false; s: 0.42 } } } } }

    // the table
    Rectangle {
        id: felt; y: 332; width: 858; height: 500; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        readonly property int per: sc.tableLen > 14 ? 9 : 7
        readonly property real cs: sc.tableLen > 14 ? 0.7 : 0.9
        function rowCount(i) { return Math.min(per, sc.tableLen - Math.floor(i / per) * per) }     // cards in the row of card i
        Serif { visible: sc.tableLen === 0; anchors.centerIn: parent; text: root.t("The table is empty."); font.pixelSize: root.fs(30); color: "#555" }
        Repeater { model: sc.tableLen
            ScopaCard { readonly property var cd: sc.tableCard(index)
                        readonly property bool chosen: sc.sel.indexOf(index) >= 0
                        readonly property bool ok: sc.pending >= 0 && sc.showOpts && sc.inSomeOption(index)
                        french: sc.french; spanish: sc.escoba; rank: cd.r; suit: cd.s; s: felt.cs; picked: chosen
                        x: (858 - felt.rowCount(index) * (838 / felt.per)) / 2 + (index % felt.per) * (838 / felt.per) + (838 / felt.per - width) / 2
                        y: 20 + Math.floor(index / felt.per) * (height + 12)
                        opacity: sc.pending >= 0 && sc.showOpts && !ok && !chosen ? 0.4 : 1
                        Rectangle { visible: parent.ok && !parent.chosen; anchors.fill: parent; anchors.margins: -6; radius: 16; color: "transparent"; border.width: 5; border.color: root.green }
                        Rectangle { visible: sc.hintIdxs.indexOf(index) >= 0; anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
                        Rectangle { visible: sc.placedId === S.id(cd); anchors.fill: parent; anchors.margins: -6; radius: 16; color: "transparent"; border.width: 4; border.color: root.blue }
                        MouseArea { anchors.fill: parent; onClicked: sc.tapTable(index) } } }

        // score of the deal
        Rectangle { visible: sc.phase !== "play"; x: 3; y: 3; width: 852; height: 494; radius: 28; color: "white"; border.width: 3; border.color: "black"
            Column { x: 30; y: 14; width: 792; spacing: 4
                Serif { width: parent.width; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; color: sc.phase === "gameover" ? (sc.totals[0] > sc.totals[1] ? root.green : root.accent) : "black"
                        text: sc.phase !== "gameover" ? root.t("Deal %1 is over", sc.deals)
                              : sc.totals[0] > sc.totals[1] ? (sc.players === 2 ? root.t("You win the game!") : root.t("You and Bram win the game!"))
                                                            : (sc.players === 2 ? root.t("Tablet wins the game.") : root.t("Ada and Cees win the game.")) }
                Row { height: 32
                    Caps { width: 332; height: 32; verticalAlignment: Text.AlignVCenter; text: root.t("THIS DEAL"); color: "#777"; font.pixelSize: root.fs(16) }
                    Caps { width: 230; height: 32; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: sc.teamName(0); color: "#777"; font.pixelSize: root.fs(16); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
                    Caps { width: 230; height: 32; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: sc.teamName(1); color: "#777"; font.pixelSize: root.fs(16); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 } }
                Repeater { model: sc.lastScore ? sc.lastScore.lines : []
                    Row { id: lr; readonly property var ln: modelData; height: 48
                        Serif { width: 332; height: 48; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(28); text: sc.lineName(lr.ln.key) }
                        Repeater { model: 2
                            Item { readonly property int val: index === 0 ? lr.ln.a : lr.ln.b
                                   readonly property bool won: lr.ln.win === index || (lr.ln.key === "scopas" && val > 0)
                                   width: 230; height: 48
                                Rectangle { anchors.centerIn: parent; width: 120; height: 42; radius: 10; color: parent.won ? "black" : "transparent"
                                    Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; color: parent.parent.won ? "white" : "black"
                                           text: lr.ln.key === "seven" ? (parent.parent.val ? "✓" : "–") : parent.parent.val } } } } } }
                Rectangle { width: parent.width; height: 3; color: "black" }
                Row { height: 48
                    Serif { width: 332; height: 48; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: root.t("Points this deal") }
                    Serif { width: 230; height: 48; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: sc.lastScore ? sc.lastScore.pts[0] : "" }
                    Serif { width: 230; height: 48; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: sc.lastScore ? sc.lastScore.pts[1] : "" } }
                Row { height: 48
                    Serif { width: 332; height: 48; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: root.t("Total, to %1", sc.target) }
                    Serif { width: 230; height: 48; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: sc.totals[0] }
                    Serif { width: 230; height: 48; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: sc.totals[1] } } } }
    }
    function lineName(key) {
        if (key === "cards") return root.t("Cards")
        if (key === "coins") return escoba ? root.t("Oros") : root.t("Coins")
        if (key === "seven") return escoba ? root.t("7 of oros") : root.t("Settebello")
        if (key === "prim") return escoba ? root.t("Sevens") : root.t("Primiera")
        return escoba ? root.t("Escobas") : root.t("Scopas")
    }

    // what each side holds so far
    Item { id: liveBox; visible: sc.live && sc.phase === "play"; y: 840; width: 858; height: 106
        Row { height: 28
            Item { width: 230; height: 28 }
            Repeater { model: [root.t("CARDS"), sc.escoba ? root.t("OROS") : root.t("COINS"), sc.escoba ? root.t("7 OF OROS") : root.t("SETTEBELLO"), sc.escoba ? root.t("SEVENS") : root.t("PRIMIERA"), sc.escoba ? root.t("ESCOBAS") : root.t("SCOPAS")]
                Caps { width: [100, 100, 170, 130, 128][index]; height: 28; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: "#777"
                       font.pixelSize: root.fs(15); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 } } }
        Repeater { model: 2
            Row { readonly property var tl: sc.tallyNow[index]
                  y: 30 + index * 38; height: 38
                Serif { width: 230; height: 38; verticalAlignment: Text.AlignVCenter; text: sc.teamName(index); font.pixelSize: root.fs(24); font.weight: Font.DemiBold; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12 }
                Repeater { model: [parent.tl.cards, parent.tl.coins, parent.tl.sevenCoins ? "✓" : "–", sc.escoba ? parent.tl.sevens : parent.tl.prim, parent.tl.scopas]
                    Serif { width: [100, 100, 170, 130, 128][index]; height: 38; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(28); text: modelData } } } }
    }

    // your hand
    Item { id: handBox; y: 950; width: 858; height: 192
        Repeater { model: sc.handLen
            ScopaCard { readonly property var cd: sc.handCard(index)
                        french: sc.french; spanish: sc.escoba; rank: cd.r; suit: cd.s; s: 1.1; picked: sc.pending === index
                        x: (858 - (sc.handLen * 132 + (sc.handLen - 1) * 24)) / 2 + index * 156; y: 4
                        Rectangle { visible: sc.hintI === index; anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
                        MouseArea { anchors.fill: parent; onClicked: sc.tapHand(index) } } }
    }

    // the message: what was played since your last turn
    Item { id: msgText; y: 1318; x: 24; width: 810; height: 152; clip: true
        Column { anchors.verticalCenter: parent.verticalCenter; width: 810
            Repeater { model: sc.hintText !== "" ? [sc.hintText] : sc.lines
                Serif { width: 810; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24)
                        color: sc.hintText !== "" ? root.accent : "black"; text: modelData } } }
    }


    // the captures you can make with the chosen card
    Item { id: chipBox; y: 1146; width: 858; height: 168
        Btn { visible: sc.pending >= 0 && sc.escoba; x: 2 * 286; y: 88; width: 274; height: 80; size: 26; label: root.t("Lay down"); onClicked: sc.layDown() }
        Repeater { model: sc.pending >= 0 && sc.showOpts ? sc.pendOpts.slice(0, sc.escoba ? 5 : 6) : []
            Btn { x: (index % 3) * 286; y: Math.floor(index / 3) * 88; width: 274; height: 80; size: 26
                  label: root.t("Take %1", modelData.map(function(k) { return sc.st.table[k].r }).join(" + "))
                  onClicked: sc.doPlay(0, sc.pending, modelData) } }
    }

    Row { id: tools; y: 1480; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        NewBtn { width: 198; size: 26; caption: root.t("New game"); busy: sc.inProgress; onConfirmed: { sc.newGame() } }
        Btn { width: 198; size: 26; label: root.t("Options"); onClicked: sc.openOptions() }
        Btn { width: 198; size: 26; label: root.t("Hint"); visible: sc.hintsOn; dim: !sc.yourTurn; onClicked: sc.showHint() }
        Btn { width: 198; size: 26; label: root.t("Cancel"); visible: sc.pending >= 0; onClicked: sc.cancelPick() }
        Btn { width: 198; size: 26; label: root.t("Next deal"); filled: true; visible: sc.phase === "dealover"; onClicked: sc.nextDeal() }
    }
    // options
    OptionsPanel { id: opts; y: hd.y + hd.height
        onClosed: sc.schedule()
        SetChoice { label: root.t("GAME"); path: "games.scopa.mode"; dflt: "scopa"
                    options: [["scopa", root.t("Scopa")], ["escoba", root.t("Escoba")]]
                    note: root.t("Scopa is the Italian game: capture a card of the same rank, or cards that add up to it. Escoba is the Spanish game: capture cards that add up to 15 with yours. From the next game.") }
        SetChoice { label: root.t("PLAYERS"); path: "games.scopa.players"; dflt: 2
                    options: [[2, root.t("You and the Tablet")], [4, root.t("Four, in teams")]]
                    note: root.t("With four you and Bram play against Ada and Cees. From the next game.") }
        SetChoice { label: root.t("SCORE TO WIN, SCOPA"); path: "games.scopa.target"; dflt: 11
                    options: [[11, "11"], [16, "16"], [21, "21"]]; note: root.t("From the next game.") }
        SetChoice { label: root.t("SCORE TO WIN, ESCOBA"); path: "games.scopa.targetEscoba"; dflt: 15
                    options: [[15, "15"], [21, "21"]]; note: root.t("From the next game.") }
        SetChoice { label: root.t("SUITS"); path: "games.scopa.suits"; dflt: "regional"
                    options: [["regional", root.t("Regional")], ["french", root.t("French")]]
                    note: root.t("Regional: cups, coins, clubs and swords, in Italian for Scopa and Spanish for Escoba. French: hearts, diamonds, clubs and spades with A, J, Q, K. Coins are diamonds.") }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.scopa.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]]
                    note: root.t("Hard remembers every card that has been played and avoids leaving a table you can sweep.") }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.scopa.speed"; dflt: 600
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]]; note: root.t("How long the computer waits before a move.") }
        SetToggle { label: root.t("TAKE AUTOMATICALLY WHEN THERE IS ONE CHOICE"); path: "games.scopa.autoCapture"; dflt: true
                    note: root.t("Off: you tap the table cards yourself even when only one capture is possible. Not in Escoba, where laying a card down is always a choice.") }
        SetToggle { label: root.t("PLAY MY LAST CARD FOR ME"); path: "games.scopa.autoOnly"; dflt: true
                    note: root.t("In Escoba it stops and asks when the card can take cards, since laying it down is allowed.") }
        SetToggle { label: root.t("SHOW THE CAPTURES I CAN MAKE"); path: "games.scopa.showOptions"; dflt: true
                    note: root.t("Rings the table cards you can take and lists the captures. Off: you find them yourself.") }
        SetToggle { label: root.t("COUNT POINTS WHILE PLAYING"); path: "games.scopa.live"; dflt: true }
    }
}
