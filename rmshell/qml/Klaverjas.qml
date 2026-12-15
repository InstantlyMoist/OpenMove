import QtQuick
import "Klaverjas.js" as K
import "GameSave.js" as GS
Item {
    id: kj
    width: 858; height: 1600
    // seats: 0 you (bottom), 1 Ada (left), 2 Bram (across, your partner), 3 Cees (right). Teams: you + Bram = wij, Ada + Cees = zij.
    // phases: bid (choosing the trump), play, collect (the full trick lies there a moment), claim (you may claim roem),
    //         dealover (score of the deal), gameover
    readonly property var names: ["You", "Ada", "Bram", "Cees"]   // t: "You"
    readonly property var suitNames: ["Spades", "Hearts", "Diamonds", "Clubs"]   // t: "Spades"  // t: "Hearts"  // t: "Diamonds"  // t: "Clubs"
    readonly property var suitLow: ["spades", "hearts", "diamonds", "clubs"]   // t: "spades"  // t: "hearts"  // t: "diamonds"  // t: "clubs"
    function say() { lines = Array.prototype.slice.call(arguments).filter(function(x) { return x !== "" }) }
    property var st: K.newState([[], [], [], []], 0, "rotterdam")
    property int rev: 0                       // bumped when st changes inside (the arrays are edited in place)
    property string phase: "bid"
    property string stage: "choose"           // bidding: "propose" the turned suit one by one (Vrij) or "choose" a suit
    property int bidSeat: 1
    property int passes: 0
    property var turned: ({ r: 1, s: 0 })
    property int dealer: 0
    property int gameLen: 16
    property string trumpMode: "verplicht"
    property var sheet: []                    // one entry per finished deal: {team, trump, score, pts, roem, nat, pit}
    property var rec: [0, 0, 0]               // games won, lost, drawn
    property var lines: []                    // the message under the table, one sentence per line
    property string hintText: ""
    property int hintId: -1
    property int hintSuit: -1
    property bool sheetOpen: false

    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property string level: root.setting("games.klaverjas.level", "normal")
    readonly property int speed: { var v = root.setting("games.klaverjas.speed", 600); return typeof v === "number" && v >= 0 ? v : 600 }
    readonly property bool autoOnly: root.setting("games.klaverjas.autoOnly", true) !== false
    readonly property bool autoSort: root.setting("games.klaverjas.autoSort", true) !== false
    readonly property bool autoRoem: root.setting("games.klaverjas.autoRoem", true) !== false
    readonly property bool showLast: root.setting("games.klaverjas.showLast", true) !== false
    readonly property bool dimIllegal: root.setting("games.klaverjas.dim", true) !== false
    readonly property int botMs: Math.max(30, speed)
    readonly property int collectMs: speed === 0 ? 150 : speed <= 600 ? 1000 : 1800

    readonly property var trickNow: { rev; return st.trick.slice() }
    readonly property int trumpNow: { rev; return st.trump }
    readonly property int playNow: { rev; return st.playTeam }
    readonly property int turnNow: { rev; return st.turn }
    readonly property int countNow: { rev; return st.count }
    readonly property var counts: { rev; return st.hands.map(function(h) { return h.length }) }
    readonly property var lastRec: { rev; return st.hist.length ? st.hist[st.hist.length - 1] : null }
    readonly property var legalNow: { rev; return phase === "play" && st.turn === 0 && st.trick.length < 4 ? K.legal(st) : [] }
    readonly property var myHand: { rev; return sortHand(st.hands[0]) }
    readonly property var totals: { var a = 0, b = 0; sheet.forEach(function(e) { a += e.score[0]; b += e.score[1] }); return [a, b] }
    readonly property var lastDeal: sheet.length ? sheet[sheet.length - 1] : null

    function glyph(s) { return ["♠", "♥", "♦", "♣"][s] || "" }
    function nm(c) { return ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][c.r] + glyph(c.s) }
    function who(p) { return root.t(names[p]) }
    function act(p, you, them) { return p === 0 ? you : them }
    function teamName(t) { return t === 0 ? root.t("Wij") : root.t("Zij") }
    function sortHand(h) {
        if (!autoSort) return h
        var order = [0, 1, 3, 2]                                  // ♠ ♥ ♣ ♦ keeps red and black suits apart
        if (st.trump >= 0) order = [st.trump].concat(order.filter(function(s) { return s !== st.trump }))
        var T = st.trump
        return h.slice().sort(function(a, b) { return order.indexOf(a.s) - order.indexOf(b.s) || K.power(b, T) - K.power(a, T) })
    }
    function isLegal(c) { return legalNow.some(function(x) { return K.same(x, c) }) }
    function cardX(i, n) { var step = n > 1 ? Math.min(104, 738 / (n - 1)) : 0; return (858 - ((n - 1) * step + 120)) / 2 + i * step }
    function seatLine(p) {
        var caps = p === 0 ? root.t("YOU") : ["ADA", "BRAM", "CEES"][p - 1]
        if (p === 0) return p === dealer ? root.t("YOU · DEALER") : root.t("YOU")
        return p === dealer ? root.t("%1 · DEALER · %2", caps, counts[p]) : root.t("%1 · %2", caps, counts[p])
    }
    function teamPlay(t) { return t === 0 ? root.t("WIJ PLAY") : root.t("ZIJ PLAY") }
    function sheetNote(e) {
        var a = e.pts[0], b = e.roem[0], c = e.pts[1], d = e.roem[1]
        if (e.nat && e.pit >= 0) return root.t("%1+%2 · %3+%4  NAT  PIT", a, b, c, d)
        if (e.nat) return root.t("%1+%2 · %3+%4  NAT", a, b, c, d)
        if (e.pit >= 0) return root.t("%1+%2 · %3+%4  PIT", a, b, c, d)
        return root.t("%1+%2 · %3+%4", a, b, c, d)
    }
    function clearHint() { hintText = ""; hintId = -1; hintSuit = -1; hintT.stop() }

    // ---- saving
    function save() {
        var game = phase === "gameover" ? null : { dealer: dealer, stage: stage, bidSeat: bidSeat, passes: passes, turned: turned, gameLen: gameLen,
            trumpMode: trumpMode, phase: phase, sheet: sheet, st: K.dump(st) }
        sys.writeData("klaverjas_game", JSON.stringify({ rec: rec, game: game }))
    }
    function load() {
        var d = GS.parse(sys.readData("klaverjas_game"), function(o) { return GS.isArr(o.rec, 3) && o.rec.every(function(v) { return GS.isInt(v, 0, 1000000) }) })
        if (d) rec = d.rec
        if (!d || !K.validGame(d.game)) return false
        var g = d.game
        dealer = g.dealer; stage = g.stage; bidSeat = g.bidSeat; passes = g.passes; turned = g.turned; gameLen = g.gameLen; trumpMode = g.trumpMode
        sheet = g.sheet; st = K.restore(g.st); phase = g.phase; rev++
        say(root.t("Welcome back. The game goes on."))
        if (phase === "collect") collect.restart(); else schedule()
        return true
    }

    // ---- a game and its deals
    function newGame() {
        bot.stop(); collect.stop(); clearHint()
        sheet = []; gameLen = root.setting("games.klaverjas.length", 16) === 8 ? 8 : 16
        dealer = Math.floor(Math.random() * 4)
        startDeal()
    }
    function nextDeal() { dealer = (dealer + 1) % 4; startDeal() }
    function startDeal() {
        clearHint()
        var d = K.deal(dealer)
        st = K.newState(d.hands, dealer, root.setting("games.klaverjas.rules", "rotterdam") === "amsterdam" ? "amsterdam" : "rotterdam")
        turned = d.turned; passes = 0; bidSeat = (dealer + 1) % 4; phase = "bid"
        trumpMode = root.setting("games.klaverjas.trump", "verplicht") === "vrij" ? "vrij" : "verplicht"
        stage = trumpMode === "vrij" ? "propose" : "choose"
        rev++
        say(bidPrompt())
        save(); schedule()
    }
    function bidPrompt() {
        if (bidSeat !== 0) return root.t("%1 is deciding…", who(bidSeat))
        if (stage === "propose") return root.t("The turned card is %1. Play with %2 as trump, or pass.", nm(turned), root.t(suitLow[turned.s]))
        return passes >= 4 ? root.t("Everyone passed, so you must choose the trump.") : root.t("Choose the trump suit.")
    }
    function choose(seat, suit) {
        st.trump = suit; st.playTeam = seat % 2; st.turn = (dealer + 1) % 4
        phase = "play"; rev++; clearHint()
        say(act(seat, root.t("You choose %1 as trump.", root.t(suitNames[suit])), root.t("%1 chooses %2 as trump.", who(seat), root.t(suitNames[suit]))), turnPrompt())
        save(); schedule()
    }
    function passBid() {
        var p = bidSeat, said = act(p, root.t("You pass."), root.t("%1 passes.", who(p)))
        passes++; clearHint()
        if (passes >= 4) { stage = "choose"; bidSeat = (dealer + 1) % 4 }
        else bidSeat = (bidSeat + 1) % 4
        say(said, bidPrompt())
        save(); schedule()
    }
    function botBid() {
        var h = st.hands[bidSeat]
        if (stage === "propose") { if (K.wantsToPlay(h, turned.s, level)) choose(bidSeat, turned.s); else passBid() }
        else choose(bidSeat, K.chooseSuit(h, level))
    }
    function turnPrompt() { return st.turn === 0 ? root.t("Your lead.") : root.t("%1 leads.", who(st.turn)) }

    // ---- playing
    function needStep() {
        if (phase === "bid") return bidSeat !== 0
        return phase === "play" && st.trick.length < 4 && (st.turn !== 0 || (autoOnly && legalNow.length === 1))
    }
    function schedule() { if (needStep()) bot.restart() }
    function step() {
        if (opts.shown) return
        if (phase === "bid") { if (bidSeat !== 0) botBid(); return }
        if (phase !== "play" || st.trick.length >= 4) return
        if (st.turn !== 0) put(K.choosePlay(st, level))
        else if (autoOnly && legalNow.length === 1) put(legalNow[0])
    }
    function put(c) {
        clearHint()
        var full = K.playCard(st, c)
        rev++
        if (full) {
            var w = K.trickWinner(st.trick, st.trump)
            if (w === 0 && !autoRoem) { phase = "claim"; say(root.t("You won the trick. Claim your roem if the cards have any.")) }
            else { phase = "collect"; say(act(w, root.t("You take the trick."), root.t("%1 takes the trick.", who(w)))); collect.restart() }
        } else { say(st.turn === 0 ? root.t("Your turn.") : root.t("%1 is thinking…", who(st.turn))) }
        save()
        if (!full) schedule()
    }
    function whyNot(c) {
        var led = st.trick[0].c.s
        if (led !== st.trump && st.hands[0].some(function(x) { return x.s === led })) return root.t("Follow suit: play a card of the suit that was led.")
        if (led === st.trump && st.hands[0].some(function(x) { return x.s === led })) return root.t("Trump was led: play a higher trump if you have one.")
        return root.t("You can't follow suit: the rules make you trump, and overtrump an opponent's trump.")
    }
    function tapCard(c) {
        if (phase !== "play" || st.turn !== 0 || st.trick.length >= 4) return
        if (!isLegal(c)) { say(whyNot(c)); return }
        put(c)
    }
    function roemWords(cards) {
        var r = K.roemOf(cards, st.trump), parts = []
        if (r.seq === 3) parts.push(root.t("three in sequence"))
        if (r.seq === 4) parts.push(root.t("four in sequence"))
        if (r.stuk) parts.push(root.t("stuk"))
        if (r.four === 200) parts.push(root.t("four jacks"))
        else if (r.four) parts.push(root.t("four of a kind"))
        return parts.join(", ")
    }
    function finishTrick(award) {
        var cards = st.trick.map(function(x) { return x.c })
        var words = roemWords(cards)
        var rec2 = K.resolveTrick(st, award)
        rev++
        var line = act(rec2.winner, root.t("You win the trick: %1 points.", rec2.pts), root.t("%1 wins the trick: %2 points.", who(rec2.winner), rec2.pts))
        var extra = rec2.roem > 0 ? root.t("Roem %1 (%2).", rec2.roem, words) : rec2.avail > 0 ? root.t("%1 roem was not claimed.", rec2.avail) : ""
        phase = "play"
        if (st.count >= 8) { say(line, extra); endDeal(); return }
        say(line, extra, st.turn === 0 ? root.t("Your lead.") : "")
        save(); schedule()
    }
    function endDeal() {
        var r = K.result(st)
        sheet = sheet.concat([{ team: st.playTeam, trump: st.trump, score: r.score, pts: r.pts, roem: r.roem, nat: r.nat, pit: r.pit }])
        if (sheet.length >= gameLen) {
            var a = totals[0], b = totals[1], nr = rec.slice()
            if (a > b) nr[0]++; else if (a < b) nr[1]++; else nr[2]++
            rec = nr; phase = "gameover"
        } else phase = "dealover"
        save()
    }

    // ---- hints
    function hintWhy(r) {
        var n = nm(r.c)
        if (r.why === "only") return root.t("Play the %1: it is the only card you may play.", n)
        if (r.why === "lead_trump") return root.t("Lead the %1: the top trump draws the other trumps out.", n)
        if (r.why === "lead_master") return root.t("Lead the %1: no higher card of that suit is left, so it wins the trick.", n)
        if (r.why === "lead_low") return root.t("Lead the %1: a low card gives little away.", n)
        if (r.why === "win") return root.t("Play the %1: the cheapest card that wins the trick.", n)
        if (r.why === "smear") return root.t("Play the %1: your side is winning, so give it the points.", n)
        return root.t("Play the %1: you can't win, so give away as little as you can.", n)
    }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (phase === "bid" && bidSeat === 0) {
            var h = st.hands[0]
            if (stage === "propose") hintText = K.wantsToPlay(h, turned.s, "normal") ? root.t("Play: with %1 as trump your hand has enough strong trumps and aces.", root.t(suitLow[turned.s]))
                                                                                      : root.t("Pass: your hand is too weak with %1 as trump.", root.t(suitLow[turned.s]))
            else { hintSuit = K.chooseSuit(h, "normal"); hintText = root.t("Choose %1: it is your strongest suit.", root.t(suitLow[hintSuit])) }
        } else if (phase === "play" && st.turn === 0 && st.trick.length < 4) {
            var r = K.heuristic(st)
            hintId = K.id(r.c); hintText = hintWhy(r)
        } else if (phase === "claim") hintText = root.t("Look at the four cards: a sequence of three or four, king and queen of trump, or four of a kind is roem.")
        else hintText = root.t("No hint right now.")
        hintT.restart()
    }
    function openOptions() { bot.stop(); collect.stop(); opts.show() }
    Timer { id: hintT; interval: 8000; onTriggered: kj.clearHint() }
    Timer { id: bot; interval: kj.botMs; onTriggered: kj.step() }
    Timer { id: collect; interval: kj.collectMs; onTriggered: if (!opts.shown) kj.finishTrick(true) }
    Component.onCompleted: {
        if (!load()) newGame()
        if (root.page.indexOf("#hint") > 0) Qt.callLater(showHint)
        if (root.page.indexOf("#score") > 0) sheetOpen = true
        if (root.page.indexOf("#options") > 0) kj.openOptions()
    }

    AppHeader { id: hd; title: root.t("Klaverjas"); note: root.t("W %1 · L %2", kj.rec[0], kj.rec[1]) }

    // score board
    Row { id: board; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 0
        Column { width: 286
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("WIJ · YOU & BRAM"); color: kj.playNow === 0 ? root.accent : "#777"; font.pixelSize: root.fs(18) }
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: kj.totals[0]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold } }
        Column { width: 286
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("DEAL %1 OF %2", Math.min(kj.sheet.length + (kj.phase === "dealover" || kj.phase === "gameover" ? 0 : 1), kj.gameLen), kj.gameLen); color: "#555"; font.pixelSize: root.fs(18) }
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: kj.trumpNow >= 0 ? kj.glyph(kj.trumpNow) : "–"; font.family: "DejaVu Sans"; font.pixelSize: root.fs(54)
                    color: kj.trumpNow === 1 || kj.trumpNow === 2 ? root.accent : "black" } }
        Column { width: 286
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("ZIJ · ADA & CEES"); color: kj.playNow === 1 ? root.accent : "#777"; font.pixelSize: root.fs(18) }
            Serif { anchors.horizontalCenter: parent.horizontalCenter; text: kj.totals[1]; font.pixelSize: root.fs(54); font.weight: Font.DemiBold } }
    }

    // the table
    Rectangle {
        id: felt; anchors.top: board.bottom; anchors.topMargin: 8; width: 858; height: 640; radius: 30; color: "#d3e9d8"; border.color: "#0f5c2a"; border.width: 3
        Caps { x: 16; y: 14; width: 260; visible: kj.trumpNow >= 0; text: root.t("TRUMP %1", kj.glyph(kj.trumpNow)); color: root.accent; font.pixelSize: root.fs(20) }
        Caps { x: 16; y: 14 + root.fs(26); width: 260; visible: kj.trumpNow >= 0; text: kj.teamPlay(kj.playNow); color: root.accent; font.pixelSize: root.fs(20) }
        Repeater { model: kj.trickNow
            Card { rank: modelData.c.r; suit: modelData.c.s; s: 1.1
                   x: [363, 50, 363, 676][modelData.p]; y: [400, 215, 36, 215][modelData.p] } }
        // the turned card while the trump is chosen
        Card { visible: kj.phase === "bid"; x: 363; y: 215; s: 1.1; rank: kj.turned.r; suit: kj.turned.s }
        Caps { visible: kj.phase === "bid"; x: 229; y: 410; width: 400; horizontalAlignment: Text.AlignHCenter; text: root.t("TURNED UP"); color: "#555" }
        // the last trick, the winning card ringed
        Item { visible: kj.showLast && kj.lastRec !== null && kj.phase !== "dealover" && kj.phase !== "gameover"; x: 630; y: 10; width: 216; height: 100
            Caps { text: root.t("LAST TRICK"); color: "#555"; font.pixelSize: root.fs(16) }
            Repeater { model: kj.lastRec ? kj.lastRec.cards : []
                Card { x: index * 54; y: 26; s: 0.42; rank: modelData.c.r; suit: modelData.c.s; picked: kj.lastRec !== null && modelData.p === kj.lastRec.winner } } }
        Caps { x: 229; y: 8; width: 400; horizontalAlignment: Text.AlignHCenter; text: kj.seatLine(2); color: kj.turnNow === 2 && kj.phase === "play" || kj.bidSeat === 2 && kj.phase === "bid" ? root.accent : "#333" }
        Caps { x: 0; y: 410; width: 232; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: kj.seatLine(1); color: kj.turnNow === 1 && kj.phase === "play" || kj.bidSeat === 1 && kj.phase === "bid" ? root.accent : "#333" }
        Caps { x: 626; y: 410; width: 232; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: kj.seatLine(3); color: kj.turnNow === 3 && kj.phase === "play" || kj.bidSeat === 3 && kj.phase === "bid" ? root.accent : "#333" }
        Caps { x: 229; y: 604; width: 400; horizontalAlignment: Text.AlignHCenter; text: kj.seatLine(0); color: kj.turnNow === 0 && kj.phase === "play" || kj.bidSeat === 0 && kj.phase === "bid" ? root.accent : "#333" }

        // score of the deal
        Rectangle { visible: kj.phase === "dealover" || kj.phase === "gameover"; x: 3; y: 3; width: 852; height: 634; radius: 28; color: "white"
            border.width: 3; border.color: kj.lastDeal && kj.lastDeal.nat ? root.accent : "black"
            Column { x: 40; y: 30; width: 770; spacing: 10
                Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                        color: kj.phase === "gameover" ? (kj.totals[0] > kj.totals[1] ? root.green : kj.totals[0] < kj.totals[1] ? root.accent : "black") : "black"
                        text: kj.phase !== "gameover" ? root.t("Deal %1 is over", kj.sheet.length) : kj.totals[0] > kj.totals[1] ? root.t("You win the game!") : kj.totals[0] < kj.totals[1] ? root.t("Ada and Cees win the game.") : root.t("The game is a draw.") }
                Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(27); color: "#222"
                        text: kj.lastDeal ? root.t("%1 played with %2 as trump.", kj.teamName(kj.lastDeal.team), kj.glyph(kj.lastDeal.trump)) : "" }
                Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(27); color: "#222"
                        text: kj.lastDeal ? root.t("Points %1 – %2 · roem %3 – %4", kj.lastDeal.pts[0], kj.lastDeal.pts[1], kj.lastDeal.roem[0], kj.lastDeal.roem[1]) : "" }
                Serif { visible: kj.lastDeal !== null && kj.lastDeal.nat; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; color: root.accent
                        text: kj.lastDeal ? root.t("NAT! %1 did not get more than half: the other team scores everything.", kj.teamName(kj.lastDeal.team)) : "" }
                Serif { visible: kj.lastDeal !== null && kj.lastDeal.pit >= 0; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; color: root.green
                        text: kj.lastDeal ? root.t("PIT! %1 took all eight tricks: 100 extra.", kj.teamName(kj.lastDeal.pit)) : "" }
                Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                        text: kj.lastDeal ? root.t("Deal score: wij %1 · zij %2", kj.lastDeal.score[0], kj.lastDeal.score[1]) : "" }
                Serif { visible: kj.phase === "gameover"; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                        text: root.t("Final: wij %1 · zij %2", kj.totals[0], kj.totals[1]) } } }
    }
    Item { id: msgText; anchors.top: felt.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; width: 810; height: 96; clip: true
        Column { anchors.verticalCenter: parent.verticalCenter; width: 810
            Repeater { model: kj.hintText !== "" ? [kj.hintText] : kj.lines
                Serif { width: 810; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26)
                        color: kj.hintText !== "" ? root.accent : "black"; text: modelData } } }
    }

    // your hand
    Item { id: handBox; anchors.top: msgText.bottom; anchors.topMargin: 6; width: 858; height: 180
        Repeater { model: kj.myHand
            Card { x: kj.cardX(index, kj.myHand.length); y: 6; rank: modelData.r; suit: modelData.s
                   opacity: kj.dimIllegal && kj.phase === "play" && kj.turnNow === 0 && kj.trickNow.length < 4 && !kj.isLegal(modelData) ? 0.4 : 1
                   Rectangle { visible: kj.hintId === K.id(modelData); anchors.fill: parent; anchors.margins: -8; radius: 18; color: "transparent"; border.width: 6; border.color: "black" }
                   MouseArea { anchors.fill: parent; onClicked: kj.tapCard(modelData) } } }
    }

    // buttons for the moment
    Row { id: bar; anchors.top: handBox.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; height: 96
        Btn { visible: kj.phase === "bid" && kj.bidSeat === 0 && kj.stage === "propose"; width: 399; filled: true; label: root.t("Play %1", kj.glyph(kj.turned.s) + " " + root.t(kj.suitNames[kj.turned.s])); onClicked: kj.choose(0, kj.turned.s) }
        Btn { visible: kj.phase === "bid" && kj.bidSeat === 0 && kj.stage === "propose"; width: 399; label: root.t("Pass"); onClicked: kj.passBid() }
        Repeater { model: kj.phase === "bid" && kj.bidSeat === 0 && kj.stage === "choose" ? [0, 1, 2, 3] : []
            Btn { width: 195; size: 26; label: kj.glyph(modelData) + " " + root.t(kj.suitNames[modelData]); filled: kj.hintSuit === modelData; onClicked: kj.choose(0, modelData) } }
        Btn { visible: kj.phase === "claim"; width: 399; filled: true; label: root.t("Claim roem"); onClicked: kj.finishTrick(true) }
        Btn { visible: kj.phase === "claim"; width: 399; label: root.t("No roem"); onClicked: kj.finishTrick(false) }
        Btn { visible: kj.phase === "dealover"; width: 810; filled: true; label: root.t("Next deal"); onClicked: kj.nextDeal() }
        Btn { visible: kj.phase === "gameover"; width: 810; filled: true; label: root.t("New game"); onClicked: kj.newGame() }
    }
    Row { id: tools; anchors.top: bar.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        NewBtn { width: 198; size: 26; caption: root.t("New game"); busy: kj.sheet.length > 0 || kj.countNow > 0; onConfirmed: kj.newGame() }
        Btn { width: 198; size: 26; label: root.t("Options"); onClicked: kj.openOptions() }
        Btn { width: 198; size: 26; label: root.t("Hint"); visible: kj.hintsOn; dim: kj.phase === "dealover" || kj.phase === "gameover"; onClicked: kj.showHint() }
        Btn { width: 198; size: 26; label: root.t("Score"); onClicked: kj.sheetOpen = true }
    }
    Serif { anchors.top: tools.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(26); color: "#555"
            text: root.t("Games: %1 won, %2 lost, %3 drawn", kj.rec[0], kj.rec[1], kj.rec[2]) }

    // score sheet
    Rectangle { visible: kj.sheetOpen; x: 0; y: 120; width: 858; height: 1480; color: "white"
        MouseArea { anchors.fill: parent }
        Caps { x: 24; y: 10; text: root.t("SCORE SHEET"); font.pixelSize: root.fs(22) }
        Row { x: 24; y: 56; height: 44
            Caps { width: 50; text: "#"; color: "#777"; font.pixelSize: root.fs(18) }
            Caps { width: 130; text: root.t("TRUMP"); color: "#777"; font.pixelSize: root.fs(18) }
            Caps { width: 130; text: root.t("WIJ"); color: "#777"; font.pixelSize: root.fs(18) }
            Caps { width: 130; text: root.t("ZIJ"); color: "#777"; font.pixelSize: root.fs(18) }
            Caps { width: 360; text: root.t("POINTS + ROEM"); color: "#777"; font.pixelSize: root.fs(18) } }
        Repeater { model: kj.gameLen
            Row { readonly property var e: index < kj.sheet.length ? kj.sheet[index] : null
                  x: 24; y: 100 + index * 50; height: 50
                  Serif { width: 50; height: 50; verticalAlignment: Text.AlignVCenter; text: index + 1; font.pixelSize: root.fs(26); color: "#777" }
                  Serif { width: 130; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(26); font.family: "DejaVu Sans"
                          text: parent.e ? kj.glyph(parent.e.trump) + " " + kj.teamName(parent.e.team).charAt(0) : "" }
                  Serif { width: 130; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: parent.e ? parent.e.score[0] : ""
                          color: parent.e && parent.e.nat && parent.e.team === 0 ? root.accent : "black" }
                  Serif { width: 130; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; text: parent.e ? parent.e.score[1] : ""
                          color: parent.e && parent.e.nat && parent.e.team === 1 ? root.accent : "black" }
                  Serif { width: 360; height: 50; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(24); color: "#444"
                          text: parent.e ? kj.sheetNote(parent.e) : "" } } }
        Rectangle { x: 24; y: 100 + kj.gameLen * 50 + 6; width: 810; height: 3; color: "black" }
        Row { x: 24; y: 100 + kj.gameLen * 50 + 16; height: 56
            Caps { width: 180; height: 56; verticalAlignment: Text.AlignVCenter; text: root.t("TOTAL"); font.pixelSize: root.fs(22) }
            Serif { width: 130; height: 56; verticalAlignment: Text.AlignVCenter; text: kj.totals[0]; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
            Serif { width: 130; height: 56; verticalAlignment: Text.AlignVCenter; text: kj.totals[1]; font.pixelSize: root.fs(40); font.weight: Font.DemiBold } }
        Btn { x: 24; y: 1360; width: 810; filled: true; label: root.t("Done"); onClicked: kj.sheetOpen = false }
    }

    // options
    OptionsPanel { id: opts; y: hd.y + hd.height
        onClosed: { if (kj.phase === "collect") collect.restart(); else kj.schedule() }
        SetChoice { label: root.t("RULES"); path: "games.klaverjas.rules"; dflt: "rotterdam"
                    options: [["rotterdam", root.t("Rotterdam")], ["amsterdam", root.t("Amsterdam")]]
                    note: root.t("Rotterdam: when you can't follow suit you must trump, and you must overtrump. Amsterdam: you need not when your partner is winning the trick; if trump is led you must still go higher. From the next deal.") }
        SetChoice { label: root.t("CHOOSING THE TRUMP"); path: "games.klaverjas.trump"; dflt: "verplicht"
                    options: [["verplicht", root.t("Verplicht")], ["vrij", root.t("Vrij")]]
                    note: root.t("Verplicht: the player left of the dealer must choose the trump. Vrij: in turn each player may play the turned card's suit or pass; if all pass, the first player must choose. From the next deal.") }
        SetChoice { label: root.t("GAME LENGTH"); path: "games.klaverjas.length"; dflt: 16
                    options: [[16, root.t("16 deals")], [8, root.t("8 deals")]]; note: root.t("From the next game.") }
        SetChoice { label: root.t("COMPUTER LEVEL"); path: "games.klaverjas.level"; dflt: "normal"
                    options: [["easy", root.t("Easy")], ["normal", root.t("Normal")], ["hard", root.t("Hard")]] }
        SetChoice { label: root.t("COMPUTER SPEED"); path: "games.klaverjas.speed"; dflt: 600
                    options: [[0, root.t("Instant")], [600, root.t("Short pause")], [1500, root.t("Slow")]]; note: root.t("How long the computer waits before a move and before a trick is cleared.") }
        SetToggle { label: root.t("PLAY A SINGLE LEGAL CARD FOR ME"); path: "games.klaverjas.autoOnly"; dflt: true }
        SetToggle { label: root.t("SORT MY HAND, TRUMP FIRST"); path: "games.klaverjas.autoSort"; dflt: true }
        SetToggle { label: root.t("COUNT ROEM AUTOMATICALLY"); path: "games.klaverjas.autoRoem"; dflt: true
                    note: root.t("Off: when you win a trick you must claim its roem yourself, or it is lost.") }
        SetToggle { label: root.t("SHOW THE LAST TRICK"); path: "games.klaverjas.showLast"; dflt: true }
        SetToggle { label: root.t("DIM CARDS I CAN'T PLAY"); path: "games.klaverjas.dim"; dflt: true }
    }
}
