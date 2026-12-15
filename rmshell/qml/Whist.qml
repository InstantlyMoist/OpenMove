import QtQuick
import "Whist.js" as W
import "GameSave.js" as GS
Item {
    id: wh
    width: 858; height: 1600
    // Seats go round the table: 0 you (bottom), then to your left. In whist you and Bram (seat 2, across) play Ada (1) and Cees (3).
    // Oh Hell has 3 to 5 seats, each for itself: You, Ada, Bram, Cees, Dirk.
    // phases: bid (Oh Hell: the bids), play, collect (the full trick lies there a moment), roundover (score of the hand), gameover
    readonly property var names: ["You", "Ada", "Bram", "Cees", "Dirk"]   // t: "You"
    readonly property var suitNames: ["Spades", "Hearts", "Diamonds", "Clubs"]   // t: "Spades"  // t: "Hearts"  // t: "Diamonds"  // t: "Clubs"
    readonly property var suitLow: ["spades", "hearts", "diamonds", "clubs"]   // t: "spades"  // t: "hearts"  // t: "diamonds"  // t: "clubs"
    // where the cards and the name of each seat go on the felt: [card x, card y, label x, label y, label width, label right-aligned]
    readonly property var layouts: ({
        3: [[363, 372, 100, 520, 250, true], [215, 34, 131, 4, 300, false], [511, 34, 427, 4, 300, false]],
        4: [[363, 372, 100, 520, 250, true], [50, 200, 0, 392, 232, false], [363, 34, 229, 4, 400, false], [676, 200, 626, 392, 232, false]],
        5: [[363, 372, 100, 520, 250, true], [50, 200, 0, 392, 232, false], [215, 34, 131, 4, 300, false], [511, 34, 427, 4, 300, false], [676, 200, 626, 392, 232, false]] })
    function say() { lines = Array.prototype.slice.call(arguments).filter(function(x) { return x !== "" }) }

    property var rules: ({ mode: "whist", n: 4, sizes: [13], hook: false, minus: false, honours: false, to: 5, noTrumpLast: false })   // fixed when the game starts
    property var st: W.newRound("whist", 4, 13, 0, false)
    property int rev: 0                       // bumped when st changes inside (the arrays are edited in place)
    property string phase: "play"
    property int bidSeat: 1
    property var sheet: []                    // one entry per finished round (see Whist.js roundEntry)
    property var scores: [0, 0]               // running totals: whist the two sides, Oh Hell each seat
    property var rec: ({ whist: [0, 0, 0], ohhell: [0, 0, 0] })   // games won, lost, drawn
    property var lines: []                    // the message under the table, one sentence per line
    property var hintLines: []
    property int hintId: -1
    property var search: null                 // the hard computer's search for its card
    property bool sheetOpen: false

    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property string level: root.setting("games.whist.level", "normal")
    readonly property int speed: { var v = root.setting("games.whist.speed", 600); return typeof v === "number" && v >= 0 ? v : 600 }
    readonly property bool autoOnly: root.setting("games.whist.autoOnly", true) !== false
    readonly property bool autoSort: root.setting("games.whist.autoSort", true) !== false
    readonly property bool showLast: root.setting("games.whist.showLast", true) !== false
    readonly property bool dimIllegal: root.setting("games.whist.dim", true) !== false
    readonly property int botMs: Math.max(30, speed)
    readonly property int collectMs: speed === 0 ? 150 : speed <= 600 ? 1000 : 1800
    readonly property bool isWhist: rules.mode === "whist"

    readonly property var lay: layouts[rules.n]
    readonly property var trickNow: { rev; return st.trick.slice() }
    readonly property int trumpNow: { rev; return st.trump }
    readonly property int turnNow: { rev; return st.turn }
    readonly property int countNow: { rev; return st.count }
    readonly property int dealerNow: { rev; return st.dealer }
    readonly property var counts: { rev; return st.hands.map(function(h) { return h.length }) }
    readonly property var lastRec: { rev; return st.hist.length ? st.hist[st.hist.length - 1] : null }
    readonly property var legalNow: { rev; return phase === "play" && st.turn === 0 && st.trick.length < st.n ? W.legalPlays(st.hands[0], st.trick) : [] }
    readonly property var myHand: { rev; return sortHand(st.hands[0]) }
    readonly property int forbidNow: { rev; return phase === "bid" && bidSeat === 0 && st.dealer === 0 && rules.hook ? W.hookBid(st, 0) : -1 }
    readonly property var lastEntry: sheet.length ? sheet[sheet.length - 1] : null
    property var winners: []                  // seats (Oh Hell) or sides (whist) that won the game; set when it ends
    readonly property bool dealerPlayed: { rev; return isWhist && (st.count > 0 || st.trick.some(function(x) { return x.p === st.dealer })) }
    readonly property var boardCols: {
        rev; scores
        var out = [], p
        if (isWhist) {
            var tk = [st.won[0] + st.won[2], st.won[1] + st.won[3]]
            for (p = 0; p < 2; p++) out.push({ cap: p === 0 ? root.t("YOU & BRAM") : root.t("ADA & CEES"), big: scores[p], sub: root.t("Tricks %1", tk[p]) })
        } else for (p = 0; p < rules.n; p++)
            out.push({ cap: capsName(p), big: scores[p], sub: st.bids[p] < 0 ? "" : root.t("Bid %1 · took %2", st.bids[p], st.won[p]) })
        return out
    }

    function glyph(s) { return ["♠", "♥", "♦", "♣"][s] || "" }
    function nm(c) { return ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][c.r] + glyph(c.s) }
    function capsName(p) { return p === 0 ? root.t("YOU") : p === 1 ? root.t("ADA") : p === 2 ? root.t("BRAM") : p === 3 ? root.t("CEES") : root.t("DIRK") }
    function who(p) { return root.t(names[p]) }
    function act(p, you, them) { return p === 0 ? you : them }
    function teamName(t) { return t === 0 ? root.t("You and Bram") : root.t("Ada and Cees") }
    function sortHand(h) {
        if (!autoSort) return h
        var order = [0, 1, 3, 2]                                  // ♠ ♥ ♣ ♦ keeps red and black suits apart
        if (st.trump >= 0) order = [st.trump].concat(order.filter(function(s) { return s !== st.trump }))
        return h.slice().sort(function(a, b) { return order.indexOf(a.s) - order.indexOf(b.s) || W.rankOf(b) - W.rankOf(a) })
    }
    function isLegal(c) { return legalNow.some(function(x) { return W.same(x, c) }) }
    // cards fan out in one row; a hand of more than eight takes two rows, the second laid over the lower part of the first
    function rowOf(i, n) { return n > 8 && i >= Math.ceil(n / 2) ? 1 : 0 }
    function cardX(i, n) {
        var per = n > 8 ? Math.ceil(n / 2) : n, k = rowOf(i, n) === 1 ? i - per : i, m = rowOf(i, n) === 1 ? n - per : per
        var step = m > 1 ? Math.min(104, 738 / (m - 1)) : 0
        return (858 - ((m - 1) * step + 120)) / 2 + k * step
    }
    function seatLine(p) {
        var caps = capsName(p)
        if (p === dealerNow) caps = root.t("%1 · DEALER", caps)
        return isWhist && p > 0 ? root.t("%1 · %2", caps, counts[p]) : caps
    }
    function clearHint() { hintLines = []; hintId = -1; hintT.stop() }
    function stopThinking() { thinkT.stop(); search = null }

    // ---- rules and saving
    function makeRules() {
        if (root.setting("games.whist.mode", "whist") !== "ohhell")
            return { mode: "whist", n: 4, sizes: [13], hook: false, minus: false, honours: root.setting("games.whist.honours", false) === true,
                     to: root.setting("games.whist.to", 5) === 10 ? 10 : 5, noTrumpLast: false }
        var n = root.setting("games.whist.players", 4)
        return { mode: "ohhell", n: n === 3 || n === 5 ? n : 4,
                 sizes: W.roundSizes(root.setting("games.whist.handSize", 7) === 10 ? 10 : 7, root.setting("games.whist.rounds", "updown") === "down"),
                 hook: root.setting("games.whist.hook", true) !== false, minus: root.setting("games.whist.scoring", "exact") === "minus", honours: false, to: 5,
                 noTrumpLast: root.setting("games.whist.noTrumpLast", false) === true }
    }
    function save() {
        var game = phase === "gameover" ? null : { rules: rules, phase: phase, bidSeat: bidSeat, sheet: sheet, scores: scores, st: st }
        sys.writeData("whist_game", JSON.stringify({ rec: rec, game: game }))
    }
    function load() {
        function okRec(a) { return GS.isArr(a, 3) && a.every(function(v) { return GS.isInt(v, 0, 1000000) }) }
        var d = GS.parse(sys.readData("whist_game"), function(o) { return !!o.rec && okRec(o.rec.whist) && okRec(o.rec.ohhell) })
        if (d) rec = d.rec
        if (!d || !W.validGame(d.game)) return false
        var g = d.game
        adopt(g.rules, g.st, g.sheet, g.scores); bidSeat = g.bidSeat; phase = g.phase; rev++
        say(root.t("Welcome back. The game goes on."), phase === "bid" ? bidPrompt() : "")
        if (phase === "collect") collect.restart(); else schedule()
        return true
    }

    // ---- a game and its rounds
    function newGame() {
        bot.stop(); collect.stop(); stopThinking(); clearHint()
        var r = makeRules()
        startRound(r, Math.floor(Math.random() * r.n), [], r.mode === "whist" ? [0, 0] : Array.apply(null, Array(r.n)).map(function() { return 0 }))
    }
    // Takes over a game. The parts are set in an order that keeps the board, the table layout and the score sheet
    // from ever seeing a seat or a sheet entry that doesn't belong to the rules.
    function adopt(r, state, sh, sc) { st = state; scores = sc; sheet = []; rules = r; sheet = sh }
    function startRound(r, dealer, sh, sc) {
        clearHint(); winners = []
        var last = r.mode === "ohhell" && sh.length === r.sizes.length - 1
        adopt(r, W.newRound(r.mode, r.n, r.sizes[r.mode === "whist" ? 0 : sh.length], dealer, r.noTrumpLast && last), sh, sc)
        bidSeat = (dealer + 1) % r.n; phase = isWhist ? "play" : "bid"; rev++
        var trumpLine = st.trump < 0 ? root.t("No trump this round.") : root.t("The turned card is %1, so %2 are trumps.", nm(st.turned), root.t(suitLow[st.trump]))
        say(trumpLine, isWhist ? turnPrompt() : bidPrompt())
        save(); schedule()
    }
    function nextRound() { startRound(rules, (st.dealer + 1) % rules.n, sheet, scores) }
    function bidPrompt() {
        if (bidSeat !== 0) return root.t("%1 is bidding…", who(bidSeat))
        return forbidNow >= 0 ? root.t("How many tricks will you take? As dealer you may not bid %1.", forbidNow) : root.t("How many tricks will you take?")
    }
    function turnPrompt() { return st.turn === 0 ? root.t("Your lead.") : root.t("%1 leads.", who(st.turn)) }
    function doBid(seat, b) {
        st.bids[seat] = b; clearHint()
        var done = seat === st.dealer
        if (done) phase = "play"; else bidSeat = (seat + 1) % rules.n
        rev++
        say(act(seat, root.t("You bid %1.", b), root.t("%1 bids %2.", who(seat), b)), done ? turnPrompt() : bidPrompt())
        save(); schedule()
    }
    function tapBid(b) {
        if (b === forbidNow) { say(root.t("You may not bid %1: the bids would add up to %2.", b, st.hs)); return }
        doBid(0, b)
    }
    function botBidNow() {
        var p = bidSeat
        doBid(p, W.botBid(st.hands[p], st, level, p === st.dealer && rules.hook ? W.hookBid(st, p) : -1))
    }

    // ---- playing
    function needStep() {
        if (phase === "bid") return bidSeat !== 0
        return phase === "play" && st.trick.length < st.n && (st.turn !== 0 || (autoOnly && legalNow.length === 1))
    }
    function schedule() { if (needStep() && search === null) bot.restart() }
    function step() {
        if (opts.shown) return
        if (phase === "bid") { if (bidSeat !== 0) botBidNow(); return }
        if (phase !== "play" || st.trick.length >= st.n) return
        if (st.turn === 0) { if (autoOnly && legalNow.length === 1) put(legalNow[0]); return }
        if (level === "hard" && W.legalPlays(st.hands[st.turn], st.trick).length > 1) { search = W.newSearch(st); thinkT.restart() }
        else put(W.choosePlay(st, level).c)
    }
    function think() {
        if (opts.shown) { stopThinking(); return }
        W.stepSearch(search, 12)
        if (!search.done) return
        var c = W.bestCard(search)
        stopThinking()
        put(c)
    }
    function put(c) {
        clearHint()
        var full = W.playCard(st, c)
        rev++
        if (full) {
            var w = W.trickWinner(st.trick, st.trump)
            phase = "collect"; say(act(w, root.t("You take the trick."), root.t("%1 takes the trick.", who(w)))); collect.restart()
        } else say(st.turn === 0 ? root.t("Your turn.") : root.t("%1 is thinking…", who(st.turn)))
        save()
        if (!full) schedule()
    }
    function tapCard(c) {
        if (phase !== "play" || st.turn !== 0 || st.trick.length >= st.n) return
        if (!isLegal(c)) { say(root.t("Follow suit: play a card of the suit that was led.")); return }
        put(c)
    }
    function finishTrick() {
        W.resolveTrick(st)
        rev++
        phase = "play"
        if (st.count >= st.hs) { endRound(); return }
        say(turnPrompt())
        save(); schedule()
    }
    function endRound() {
        var r = W.roundEntry(rules, st, scores, sheet.length)
        sheet = sheet.concat([r.entry]); scores = r.scores
        if (r.winners.length) {
            var nr = { whist: rec.whist.slice(), ohhell: rec.ohhell.slice() }, k = r.winners.indexOf(0) < 0 ? 1 : r.winners.length === 1 ? 0 : 2
            nr[rules.mode][k]++
            rec = nr; winners = r.winners; phase = "gameover"
        } else phase = "roundover"
        say(isWhist ? root.t("Hand %1 is over", sheet.length) : root.t("Round %1 is over", sheet.length))
        save()
    }

    // ---- hints
    function hintWhy(r) {
        var n = nm(r.c)
        if (r.why === "only") return root.t("Play the %1: it is the only card you may play.", n)
        if (r.why === "lead_sure") return root.t("Lead the %1: no higher card of that suit is left, so it wins the trick.", n)
        if (r.why === "lead_high") return root.t("Lead the %1: a high trump is likely to win the trick.", n)
        if (r.why === "lead_short") return root.t("Lead the %1: a low card from your shortest suit costs little, and later you can trump that suit.", n)
        if (r.why === "lead_low") return root.t("Lead the %1: it is the card least likely to win the trick.", n)
        if (r.why === "win_sure") return root.t("Play the %1: no higher card of that suit is left, so it takes the trick.", n)
        if (r.why === "win_cheap") return root.t("Play the %1: the cheapest card that takes the trick.", n)
        if (r.why === "win_trump") return root.t("Play the %1: trump it to take the trick.", n)
        if (r.why === "partner") return root.t("Play the %1: your partner is winning, so keep your good cards.", n)
        if (r.why === "duck") return root.t("Play the %1: the highest card that does not win, so the trick goes to someone else.", n)
        if (r.why === "dump_high") return root.t("Play the %1: you can't follow suit, so get rid of a high card that could win a trick you don't want.", n)
        if (r.why === "forced") return root.t("Play the %1: every card you may play wins the trick, so play the lowest.", n)
        return root.t("Play the %1: you can't win this trick, so give up your lowest card.", n)
    }
    function goalLine() {
        if (isWhist) return ""
        var need = st.bids[0] - st.won[0]
        return need > 0 ? root.t("You still need %1 for your bid: try to win tricks.", need)
                        : need === 0 ? root.t("You have made your bid: now avoid taking more tricks.") : root.t("You are over your bid: avoid taking more tricks.")
    }
    function showHint() {
        if (hintLines.length) { hintT.restart(); return }
        if (phase === "bid" && bidSeat === 0) {
            var est = W.estimateTricks(st.hands[0], st.trump, st.hs, st.n, st.turned)
            hintLines = [root.t("Bid %1: your hand looks worth about %2 tricks.", W.nearestBid(est, st.hs, forbidNow), Math.round(est * 10) / 10)]
        } else if (phase === "play" && st.turn === 0 && st.trick.length < st.n) {
            var r = W.choosePlay(st, "hard")
            hintId = W.id(r.c); hintLines = [hintWhy(r), goalLine()].filter(function(x) { return x !== "" })
        } else hintLines = [root.t("No hint right now.")]
        hintT.restart()
    }
    function openOptions() { bot.stop(); collect.stop(); stopThinking(); opts.show() }
    Timer { id: hintT; interval: 8000; onTriggered: wh.clearHint() }
    Timer { id: bot; interval: wh.botMs; onTriggered: wh.step() }
    Timer { id: thinkT; interval: 30; repeat: true; onTriggered: wh.think() }
    Timer { id: collect; interval: wh.collectMs; onTriggered: if (!opts.shown) wh.finishTrick() }
    Component.onCompleted: {
        if (!load()) newGame()
        if (root.page.indexOf("#hint") > 0) Qt.callLater(showHint)
        if (root.page.indexOf("#score") > 0) sheetOpen = true
        if (root.page.indexOf("#options") > 0) wh.openOptions()
    }
    Component.onDestruction: stopThinking()

    AppHeader { id: hd; title: root.t("Whist"); note: root.t("W %1 · L %2", wh.rec[wh.rules.mode][0], wh.rec[wh.rules.mode][1]) }

    // scores
    Row { id: board; anchors.top: hd.bottom; anchors.topMargin: 6
        Repeater { model: wh.boardCols
            Column { width: 858 / wh.boardCols.length
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.cap; color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: wh.boardCols.length > 4 ? 1.5 : 3.5 }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.big; font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.sub !== "" ? modelData.sub : " "; font.pixelSize: root.fs(21); color: "#555" } } }
    }

    // trump, the round, the last trick
    Item { id: strip; anchors.top: board.bottom; anchors.topMargin: 6; width: 858; height: 104
        Caps { x: 6; y: 0; text: wh.trumpNow >= 0 ? root.t("TRUMP") : root.t("NO TRUMP"); color: "#777"; font.pixelSize: root.fs(16) }
        Serif { x: 6; y: 20; visible: wh.trumpNow >= 0; text: wh.glyph(wh.trumpNow); font.family: "DejaVu Sans"; font.pixelSize: root.fs(62)
                color: wh.trumpNow === 1 || wh.trumpNow === 2 ? root.accent : "black" }
        Card { visible: wh.st.turned !== null && !wh.dealerPlayed && wh.phase !== "roundover" && wh.phase !== "gameover"; x: 92; y: 12; s: 0.5; rank: wh.st.turned ? wh.st.turned.r : 1; suit: wh.st.turned ? wh.st.turned.s : 0 }
        Column { x: 170; y: 0; width: 330; spacing: 6
            Caps { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: wh.isWhist ? root.t("WHIST") : root.t("OH HELL"); color: "#555"; font.pixelSize: root.fs(16) }
            Caps { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(16)
                   text: wh.isWhist ? root.t("HAND %1", wh.sheet.length + (wh.phase === "roundover" || wh.phase === "gameover" ? 0 : 1)) : root.t("ROUND %1 OF %2", Math.min(wh.sheet.length + (wh.phase === "roundover" || wh.phase === "gameover" ? 0 : 1), wh.rules.sizes.length), wh.rules.sizes.length) }
            Caps { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(16)
                   text: wh.isWhist ? root.t("GAME TO %1", wh.rules.to) : root.t("HAND OF %1", wh.st.hs) } }
        Item { visible: wh.showLast && wh.lastRec !== null && wh.phase !== "roundover" && wh.phase !== "gameover"; x: 520; y: 0; width: 338; height: 104
            Caps { x: 6; text: root.t("LAST TRICK"); color: "#777"; font.pixelSize: root.fs(16) }
            Repeater { model: wh.lastRec ? wh.lastRec.cards : []
                Card { x: 6 + index * 64; y: 22; s: 0.5; rank: modelData.c.r; suit: modelData.c.s; picked: wh.lastRec !== null && modelData.p === wh.lastRec.winner } } }
    }

    // the table
    Rectangle {
        id: felt; anchors.top: strip.bottom; anchors.topMargin: 6; width: 858; height: 570; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Repeater { model: wh.trickNow
            Card { rank: modelData.c.r; suit: modelData.c.s; s: 1.1; x: wh.lay[modelData.p][0]; y: wh.lay[modelData.p][1] } }
        Repeater { model: wh.lay.length
            Caps { x: wh.lay[index][2]; y: wh.lay[index][3]; width: wh.lay[index][4]; horizontalAlignment: wh.lay[index][5] ? Text.AlignRight : Text.AlignHCenter
                   wrapMode: Text.WordWrap; text: wh.seatLine(index)
                   color: wh.phase === "play" && wh.turnNow === index || wh.phase === "bid" && wh.bidSeat === index ? root.accent : "#333" } }

        // your bid (Oh Hell)
        Rectangle { visible: wh.phase === "bid" && wh.bidSeat === 0; x: 29; y: 90; width: 800; height: bidCol.height + 40; radius: 20; color: "white"; border.width: 3; border.color: "black"
            Column { id: bidCol; x: 20; y: 20; width: 760; spacing: 14
                Serif { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); text: root.t("How many tricks will you take?") }
                Flow { width: parent.width; spacing: 12
                    Repeater { model: wh.st.hs + 1
                        Btn { width: 112; height: 88; label: index; dim: index === wh.forbidNow; filled: wh.hintLines.length > 0 && wh.phase === "bid" && wh.hintBid === index
                              onClicked: wh.tapBid(index) } } } } }

        // score of the round
        Rectangle { visible: wh.phase === "roundover" || wh.phase === "gameover"; x: 3; y: 3; width: 852; height: 564; radius: 28; color: "white"; border.width: 3; border.color: "black"
            Column { x: 40; y: 24; width: 770; spacing: 8
                Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(38); font.weight: Font.DemiBold
                        color: wh.phase === "gameover" ? (wh.winners.indexOf(0) >= 0 && wh.winners.length === 1 ? root.green : wh.winners.indexOf(0) < 0 ? root.accent : "black") : "black"
                        text: wh.phase !== "gameover" ? (wh.isWhist ? root.t("Hand %1 is over", wh.sheet.length) : root.t("Round %1 is over", wh.sheet.length)) : wh.gameOverText() }
                // whist
                Serif { visible: wh.isWhist && wh.lastEntry !== null; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#222"
                        text: wh.isWhist && wh.lastEntry ? root.t("%1 took %2 tricks, %3 took %4.", wh.teamName(0), wh.lastEntry.tricks[0], wh.teamName(1), wh.lastEntry.tricks[1]) : "" }
                Serif { visible: wh.isWhist && wh.lastEntry !== null; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#222"
                        text: wh.isWhist && wh.lastEntry ? root.t("Points from tricks: %1 %2, %3 %4.", wh.teamName(0), wh.lastEntry.pts[0], wh.teamName(1), wh.lastEntry.pts[1]) : "" }
                Serif { visible: wh.isWhist && wh.lastEntry !== null && wh.lastEntry.hon[0] > 0; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.green
                        text: wh.isWhist && wh.lastEntry ? root.t("%1 score %2 for honours.", wh.teamName(0), wh.lastEntry.hon[0]) : "" }
                Serif { visible: wh.isWhist && wh.lastEntry !== null && wh.lastEntry.hon[1] > 0; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.green
                        text: wh.isWhist && wh.lastEntry ? root.t("%1 score %2 for honours.", wh.teamName(1), wh.lastEntry.hon[1]) : "" }
                Serif { visible: wh.isWhist; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                        text: root.t("Score: %1 %2, %3 %4.", wh.teamName(0), wh.scores[0], wh.teamName(1), wh.scores[1]) }
                // Oh Hell
                Repeater { model: wh.isWhist || wh.lastEntry === null ? [] : wh.lastEntry.pts
                    Serif { width: 770; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: wh.lastEntry.bids[index] === wh.lastEntry.won[index] ? root.green : "#222"
                            text: root.t("%1 bid %2 and took %3: %4 points.", wh.who(index), wh.lastEntry.bids[index], wh.lastEntry.won[index], modelData) } } }
            Btn { x: 40; y: 456; width: 772; filled: true; label: wh.phase === "gameover" ? root.t("New game") : wh.isWhist ? root.t("Next hand") : root.t("Next round"); onClicked: wh.phase === "gameover" ? wh.newGame() : wh.nextRound() }
        }
    }
    function gameOverText() {
        var w = winners
        if (w.length === 0) return ""
        if (isWhist) return w[0] === 0 ? root.t("You and Bram win the game!") : root.t("Ada and Cees win the game.")
        if (w.length === 1) return w[0] === 0 ? root.t("You win the game!") : root.t("%1 wins the game.", who(w[0]))
        if (w.indexOf(0) >= 0) return root.t("The game ends in a tie.")
        if (w.length === 2) return root.t("%1 and %2 share the win.", who(w[0]), who(w[1]))
        if (w.length === 3) return root.t("%1, %2 and %3 share the win.", who(w[0]), who(w[1]), who(w[2]))
        return root.t("%1, %2, %3 and %4 share the win.", who(w[0]), who(w[1]), who(w[2]), who(w[3]))
    }
    readonly property int hintBid: { hintLines; return phase === "bid" && bidSeat === 0 ? W.nearestBid(W.estimateTricks(st.hands[0], st.trump, st.hs, st.n, st.turned), st.hs, forbidNow) : -1 }

    Item { id: msgText; anchors.top: felt.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; width: 810; height: 100; clip: true
        Column { anchors.verticalCenter: parent.verticalCenter; width: 810
            Repeater { model: wh.hintLines.length ? wh.hintLines : wh.lines
                Serif { width: 810; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(25)
                        color: wh.hintLines.length ? root.accent : "black"; text: modelData } } }
    }

    // your hand
    Item { id: handBox; anchors.top: msgText.bottom; anchors.topMargin: 4; width: 858; height: wh.rules.sizes[0] > 8 ? 276 : 180        // fixed for the whole game, so the buttons below never jump
        Repeater { model: wh.myHand
            Card { x: wh.cardX(index, wh.myHand.length); y: 6 + wh.rowOf(index, wh.myHand.length) * 96; rank: modelData.r; suit: modelData.s
                   opacity: wh.dimIllegal && wh.phase === "play" && wh.turnNow === 0 && wh.trickNow.length < wh.rules.n && !wh.isLegal(modelData) ? 0.4 : 1
                   Rectangle { visible: wh.hintId === W.id(modelData); anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
                   MouseArea { anchors.fill: parent; onClicked: wh.tapCard(modelData) } } }
    }

    Row { id: tools; anchors.top: handBox.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        NewBtn { width: 198; size: 26; caption: root.t("New game"); busy: wh.phase !== "gameover" && (wh.sheet.length > 0 || wh.countNow > 0 || wh.trickNow.length > 0); onConfirmed: wh.newGame() }
        Btn { width: 198; size: 26; label: root.t("Options"); onClicked: wh.openOptions() }
        Btn { width: 198; size: 26; label: root.t("Hint"); visible: wh.hintsOn; dim: wh.phase === "roundover" || wh.phase === "gameover"; onClicked: wh.showHint() }
        Btn { width: 198; size: 26; label: root.t("Score"); onClicked: wh.sheetOpen = true }
    }

    // score sheet
    Rectangle { visible: wh.sheetOpen; x: 0; y: 120; width: 858; height: 1480; color: "white"
        MouseArea { anchors.fill: parent }
        Caps { x: 24; y: 10; text: root.t("SCORE SHEET"); font.pixelSize: root.fs(22) }
        // whist: the last 18 hands
        Item { visible: wh.isWhist; x: 24; y: 56; width: 810; height: 1260
            Row { height: 44
                Caps { width: 50; text: "#"; color: "#777"; font.pixelSize: root.fs(16) }
                Caps { width: 100; text: root.t("TRUMP"); color: "#777"; font.pixelSize: root.fs(16) }
                Caps { width: 110; text: root.t("TRICKS"); color: "#777"; font.pixelSize: root.fs(16) }
                Caps { width: 170; text: root.t("YOU & BRAM"); color: "#777"; font.pixelSize: root.fs(16) }
                Caps { width: 170; text: root.t("ADA & CEES"); color: "#777"; font.pixelSize: root.fs(16) }
                Caps { width: 210; visible: wh.rules.honours; text: root.t("HONOURS"); color: "#777"; font.pixelSize: root.fs(16) } }
            Repeater { model: wh.isWhist ? Math.min(18, wh.sheet.length) : 0
                Row { readonly property int hand: wh.sheet.length - Math.min(18, wh.sheet.length) + index
                      readonly property var e: wh.sheet[hand]
                      y: 44 + index * 50; height: 50
                      Serif { width: 50; height: 50; verticalAlignment: Text.AlignVCenter; text: parent.hand + 1; font.pixelSize: root.fs(26); color: "#777" }
                      Serif { width: 100; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(28); font.family: "DejaVu Sans"; text: wh.glyph(parent.e.trump)
                              color: parent.e.trump === 1 || parent.e.trump === 2 ? root.accent : "black" }
                      Serif { width: 110; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(26); text: root.t("%1 – %2", parent.e.tricks[0], parent.e.tricks[1]) }
                      Serif { width: 170; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: parent.e.pts[0] + parent.e.hon[0] }
                      Serif { width: 170; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: parent.e.pts[1] + parent.e.hon[1] }
                      Serif { width: 210; height: 50; visible: wh.rules.honours; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(24); color: "#444"; text: root.t("%1 – %2", parent.e.hon[0], parent.e.hon[1]) } } }
            Rectangle { y: 44 + Math.min(18, wh.sheet.length) * 50 + 6; width: 810; height: 3; color: "black" }
            Row { y: 44 + Math.min(18, wh.sheet.length) * 50 + 16; height: 56
                Caps { width: 260; height: 56; verticalAlignment: Text.AlignVCenter; text: root.t("TOTAL"); font.pixelSize: root.fs(22) }
                Serif { width: 170; height: 56; verticalAlignment: Text.AlignVCenter; text: wh.scores[0]; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Serif { width: 170; height: 56; verticalAlignment: Text.AlignVCenter; text: wh.scores[1]; font.pixelSize: root.fs(40); font.weight: Font.DemiBold } }
        }
        // Oh Hell: one row per round, bid / took and the points
        Item { visible: !wh.isWhist; x: 24; y: 56; width: 810; height: 1260
            Row { height: 44
                Caps { width: 50; text: "#"; color: "#777"; font.pixelSize: root.fs(16) }
                Caps { width: 90; text: root.t("HAND"); color: "#777"; font.pixelSize: root.fs(16) }
                Repeater { model: wh.isWhist ? 0 : wh.rules.n; Caps { width: 670 / wh.rules.n; text: wh.capsName(index); color: "#777"; font.pixelSize: root.fs(16); font.letterSpacing: 2 } } }
            Repeater { model: wh.isWhist ? 0 : wh.rules.sizes.length
                Row { readonly property var e: index < wh.sheet.length ? wh.sheet[index] : null
                      y: 44 + index * 50; height: 50
                      Serif { width: 50; height: 50; verticalAlignment: Text.AlignVCenter; text: index + 1; font.pixelSize: root.fs(26); color: "#777" }
                      Serif { width: 90; height: 50; verticalAlignment: Text.AlignVCenter; text: wh.rules.sizes[index]; font.pixelSize: root.fs(26); color: "#777" }
                      Repeater { model: wh.isWhist ? 0 : wh.rules.n
                          Item { readonly property int seat: index; width: 670 / wh.rules.n; height: 50
                              Serif { x: 0; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold
                                      text: parent.parent.e ? parent.parent.e.pts[parent.seat] : ""
                                      color: parent.parent.e && parent.parent.e.bids[parent.seat] === parent.parent.e.won[parent.seat] ? root.green : "black" }
                              Serif { x: 62; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(22); color: "#777"
                                      text: parent.parent.e ? root.t("%1/%2", parent.parent.e.bids[parent.seat], parent.parent.e.won[parent.seat]) : "" } } } } }
            Rectangle { y: 44 + wh.rules.sizes.length * 50 + 6; width: 810; height: 3; color: "black" }
            Row { y: 44 + wh.rules.sizes.length * 50 + 16; height: 56
                Caps { width: 140; height: 56; verticalAlignment: Text.AlignVCenter; text: root.t("TOTAL"); font.pixelSize: root.fs(22) }
                Repeater { model: wh.isWhist ? 0 : wh.rules.n
                    Item { width: 670 / wh.rules.n; height: 56
                        Serif { x: 0; height: 56; verticalAlignment: Text.AlignVCenter; text: wh.scores[index]; font.pixelSize: root.fs(40); font.weight: Font.DemiBold } } } }
        }
        Btn { x: 24; y: 1360; width: 810; filled: true; label: root.t("Done"); onClicked: wh.sheetOpen = false }
    }

    // options
    OptionsPanel { id: opts; y: hd.y + hd.height
        onClosed: { if (wh.phase === "collect") collect.restart(); else wh.schedule() }
        SetChoice { label: root.t("GAME"); path: "games.whist.mode"; dflt: "whist"
                    options: [["whist", root.t("Whist")], ["ohhell", root.t("Oh Hell")]]
                    note: root.t("Whist: you and Bram against Ada and Cees. Oh Hell: everyone for themselves, and everyone says how many tricks they will take. From the next game.") }
        SetChoice { label: root.t("GAME TO"); path: "games.whist.to"; dflt: 5
                    options: [[5, root.t("Short whist (5)")], [10, root.t("Long whist (10)")]]; note: root.t("Whist only: the points a side needs to win. From the next game.") }
        SetToggle { label: root.t("HONOURS"); path: "games.whist.honours"; dflt: false
                    note: root.t("Whist only: a side that was dealt all four top trumps (A K Q J) scores 4, three of them 2. From the next game.") }
        SetChoice { label: root.t("PLAYERS"); path: "games.whist.players"; dflt: 4
                    options: [[3, root.t("3 players")], [4, root.t("4 players")], [5, root.t("5 players")]]; note: root.t("Oh Hell only. From the next game.") }
        SetChoice { label: root.t("BIGGEST HAND"); path: "games.whist.handSize"; dflt: 7
                    options: [[7, root.t("7 cards")], [10, root.t("10 cards")]]; note: root.t("Oh Hell only: the first round deals this many cards each. From the next game.") }
        SetChoice { label: root.t("ROUNDS"); path: "games.whist.rounds"; dflt: "updown"
                    options: [["updown", root.t("Down and up")], ["down", root.t("Down only")]]
                    note: root.t("Oh Hell only: the hand size goes down to one card and then back up, or stops at one card. From the next game.") }
        SetToggle { label: root.t("HOOK RULE"); path: "games.whist.hook"; dflt: true
                    note: root.t("Oh Hell only: the dealer bids last and may not make the bids add up to the number of tricks. From the next game.") }
        SetToggle { label: root.t("NO TRUMP IN THE LAST ROUND"); path: "games.whist.noTrumpLast"; dflt: false
                    note: root.t("Oh Hell only: no card is turned in the last round, so there is no trump. From the next game.") }
        SetChoice { label: root.t("SCORING"); path: "games.whist.scoring"; dflt: "exact"
                    options: [["exact", root.t("Exact only")], ["minus", root.t("Minus the miss")]]
                    note: root.t("Oh Hell only: you score 10 plus your bid when you take exactly your bid. Otherwise nothing, or minus the difference. From the next game.") }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.whist.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]]
                    note: root.t("Hard counts the cards that have been played and tries each card on random deals of the hidden ones.") }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.whist.speed"; dflt: 600
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]]; note: root.t("How long the computer waits before a move and before a trick is cleared.") }
        SetToggle { label: root.t("PLAY A SINGLE LEGAL CARD FOR ME"); path: "games.whist.autoOnly"; dflt: true }
        SetToggle { label: root.t("SORT MY HAND, TRUMP FIRST"); path: "games.whist.autoSort"; dflt: true }
        SetToggle { label: root.t("SHOW THE LAST TRICK"); path: "games.whist.showLast"; dflt: true }
        SetToggle { label: root.t("DIM CARDS I CAN'T PLAY"); path: "games.whist.dim"; dflt: true }
    }
}
