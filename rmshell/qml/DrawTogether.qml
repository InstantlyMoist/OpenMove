import QtQuick
import Rmshell 1.0
import "DrawTogetherLib.js" as DT
// Draw Together: tablets on the same Wi-Fi draw together. One tablet hosts, the others join.
// Modes: a shared whiteboard, Guess the doodle (host keeps the secret word and the scores),
// Telephone drawing (the host passes each chain on, step by step) and Handwritten notes (an inbox).
// Messages are JSON over LanLink. The host relays strokes to everyone; secrets go only to the player who needs them.
Item {
    id: dt
    width: 858; height: 1600

    readonly property string modeLabel: ({ board: root.t("Shared whiteboard"), guess: root.t("Guess the doodle"), phone: root.t("Telephone drawing"), notes: root.t("Handwritten notes") })[mode] || ""
    readonly property int roundSecs: 60
    readonly property var colours: [["#000000", "Black"], ["#d4141c", "Red"], ["#1f5fbf", "Blue"], ["#178a3c", "Green"]]

    // ---- who I am ----
    property string myName: "Tablet"
    property var inbox: []
    property string screen: "menu"          // menu | pick | browse | lobby | joining | play | reveal | inbox
    property string mode: ""                // board | guess | phone | notes  (the game being played)
    property string pickMode: ""            // what the host chose on the pick screen
    property string level: "easy"           // guess: easy | hard words
    property string status: ""
    property var players: []                // [{ id, name }], host first
    property string colour: "#000000"
    readonly property bool isHost: lan.isHost
    readonly property string myId: lan.myId

    // ---- shared drawing (board and guess) ----
    property var strokes: []
    property int seq: 0

    // ---- guess mode ----
    property int gRound: 0
    property string gDrawer: ""
    property string gWord: ""
    property var gUsed: []
    property var gGuessed: ({})
    property var gScores: ({})
    property bool roundOpen: false
    property string secret: ""
    property string drawerName: ""
    property int roundN: 0
    property int roundOf: 0
    property int roundLen: 0
    property int roundSecsGot: 60
    property double roundAt: 0
    property var guessLog: []
    property var endScores: []
    property string endWord: ""
    property string endPhase: ""            // "" | "round" | "over"
    property int tick: 0

    // ---- telephone ----
    property var ph: ({})                   // this tablet's current task { step, total, kind, prev }
    property string phText: ""
    property var phStrokes: []
    property bool phSent: false
    property int pStep: 0                   // host: current step
    property var pSubmitted: ({})           // host: who has sent this step
    property var chains: []                 // host: [{ owner, e: [entry per step] }]
    property var pOrder: []                 // host: the telephone players, fixed at the start (late joiners watch)
    property var revealList: []

    // ---- notes ----
    property var noteStrokes: []
    property int noteTo: 0                  // index into recipients
    property int inboxPage: 0

    // ============ helpers ============
    function nameOf(id) {
        for (var i = 0; i < players.length; i++) if (players[i].id === id) return players[i].name
        return id === "host" ? myName : "?"
    }
    function newId() { seq++; return (myId || "me") + "-" + seq + "-" + Date.now().toString(36) }
    function cleanList(l) {
        var o = []
        for (var i = 0; i < (l || []).length && o.length < 200; i++) { var c = DT.cleanStroke(l[i]); if (c) o.push(c) }
        return o
    }
    function secsLeft() { tick; return Math.max(0, roundSecsGot - Math.floor((Date.now() - roundAt) / 1000)) }
    function clock(s) { var m = Math.floor(s / 60), r = s % 60; return m + ":" + (r < 10 ? "0" : "") + r }
    function saveData() { sys.writeData("drawtogether", JSON.stringify({ name: myName, inbox: inbox })) }
    function logLine(t) { guessLog = [t].concat(guessLog).slice(0, 6) }
    function ownStroke(pts) { return { id: newId(), by: myId || "me", col: colour, pts: pts } }
    function playersOrder() { return players.map(function (p) { return p.id }) }

    // Send from this tablet: the host handles it itself, a joined tablet sends it to the host.
    function act(m) {
        if (isHost) { hostHandle("host", m); return }
        if (m.t === "stroke" || m.t === "undo" || m.t === "wipe") strokes = DT.applyShared(strokes, m, myId)
        lan.send(m)
    }
    // Everything the host tells the group, including its own screen.
    function broadcast(m) { lan.send(m); clientMsg("host", m) }
    function toPlayer(id, m) { if (id === "host") clientMsg("host", m); else lan.sendTo(id, m) }

    // ============ incoming ============
    function onMsg(from, m) {
        if (!m || !m.t) return
        if (isHost) hostHandle(from, m)
        else clientMsg(from, m)
    }

    // What a joined tablet does with a message from the host.
    function clientMsg(from, m) {
        var t = m.t
        if (t === "stroke" || t === "undo" || t === "wipe") { strokes = DT.applyShared(strokes, m, from); return }
        if (t === "players") { players = m.list || []; return }
        if (t === "sync") { strokes = cleanList(m.strokes); return }
        if (t === "start") { kb.visible = false; kb.text = ""; mode = m.mode; level = m.level || "easy"; strokes = []; endPhase = ""; guessLog = []; screen = "play"; status = ""; return }
        if (t === "round") {
            roundOpen = true; endPhase = ""; secret = ""; strokes = []; guessLog = []
            roundN = m.n; roundOf = m.of; drawerName = m.drawerName; gDrawer = m.drawer
            roundLen = m.len; roundSecsGot = m.secs; roundAt = Date.now()
            return
        }
        if (t === "secret") { secret = m.word; return }
        if (t === "guessed") { logLine(m.name + ": " + m.text); return }
        if (t === "correct") { logLine(m.name + " got it! +" + m.pts); return }     // English: shown through root.t, tested for "got it"
            // t: "%1 got it! +%2"
        if (t === "roundEnd") { kb.visible = false; kb.text = ""; roundOpen = false; endPhase = "round"; endWord = m.word; endScores = m.scores; return }
        if (t === "gameOver") { kb.visible = false; kb.text = ""; roundOpen = false; endPhase = "over"; endScores = m.scores; return }
        if (t === "task") { ph = m; phText = ""; kb.text = ""; kb.visible = false; phStrokes = []; phSent = false; screen = "play"; return }
        if (t === "reveal") { kb.visible = false; kb.text = ""; revealList = DT.revealPages(m.chains || []); inboxPage = 0; screen = "reveal"; return }
        if (t === "note") {
            if ((m.to === "all" || m.to === myId) && m.from !== myId) {
                inbox = DT.inboxAdd(inbox, { from: m.fromName || root.t("Someone"), strokes: cleanList(m.strokes), at: Date.now() }, 20)
                saveData()
                status = root.t("New note from %1.", m.fromName || root.t("someone"))
            }
            return
        }
    }

    // What the host does with a message from a joined tablet (or from itself, with from === "host").
    function hostHandle(from, m) {
        var t = m.t
        if (t === "stroke" || t === "undo" || t === "wipe") {
            var before = strokes
            strokes = DT.applyShared(strokes, m, from)
            if (strokes !== before) lan.send(m)   // only relay what was allowed (relayed messages are trusted as the host's)
            return
        }
        if (t === "guess") { hostGuess(from, m.text); return }
        if (t === "submit") { hostSubmit(from, m); return }
        if (t === "note") { hostNote(from, m); return }
    }

    // ============ host: lobby ============
    function refreshPlayers() {
        var l = [{ id: "host", name: myName }]
        for (var i = 0; i < lan.clients.length; i++) l.push({ id: lan.clients[i].id, name: lan.clients[i].name })
        players = l
        broadcast({ t: "players", list: l })
    }
    function hostGame(pick) {
        pickMode = pick
        lan.info = modeLabelOf(pick)
        if (!lan.host(root.t("%1's table", myName), 8)) { status = root.t("Could not open a table. Check the Wi-Fi is on."); return }
        players = [{ id: "host", name: myName }]
        screen = "lobby"
        status = ""
    }
    function modeLabelOf(k) { return ({ board: root.t("Shared whiteboard"), guess: root.t("Guess the doodle"), phone: root.t("Telephone drawing"), notes: root.t("Handwritten notes") })[k] || "" }
    function needs() { return pickMode === "guess" || pickMode === "phone" ? 2 : 1 }
    function startGame() {
        if (!isHost) return
        if (players.length < needs()) { status = root.t("This game needs at least %1 tablets.", needs()); return }
        var order = playersOrder()
        mode = pickMode
        lan.info = root.t("%1 · %2 playing", modeLabelOf(mode), order.length)
        strokes = []
        broadcast({ t: "start", mode: mode, level: level })
        if (mode === "guess") { gRound = 0; gUsed = []; gScores = ({}); startRound() }
        if (mode === "phone") {
            pOrder = order
            chains = order.map(function (id) { return { owner: nameOf(id), e: [] } })
            pStep = 0; pSubmitted = ({})
            sendTasks()
        }
    }
    function stopGame() {
        lan.stop(); kb.visible = false; kb.text = ""
        screen = "menu"; mode = ""; strokes = []; players = []; status = ""; roundOpen = false
    }
    function onJoinedHost(id, name) {
        refreshPlayers()
        if (screen === "play" && mode !== "") {
            lan.sendTo(id, { t: "start", mode: mode, level: level })
            if (mode === "board" || mode === "guess") lan.sendTo(id, { t: "sync", strokes: strokes })
            if (mode === "guess" && roundOpen)
                lan.sendTo(id, { t: "round", n: gRound + 1, of: playersOrder().length, drawer: gDrawer, drawerName: nameOf(gDrawer), len: gWord.length, secs: secsLeft() })
        }
    }

    // ============ guess the doodle (host) ============
    function startRound() {
        var order = playersOrder()
        gDrawer = order[gRound % order.length]
        gWord = DT.randomWord(level, gUsed)
        gUsed = gUsed.concat([gWord])
        gGuessed = ({})
        broadcast({ t: "round", n: gRound + 1, of: order.length, drawer: gDrawer, drawerName: nameOf(gDrawer), len: gWord.length, secs: roundSecs })
        toPlayer(gDrawer, { t: "secret", word: gWord })
    }
    function hostGuess(from, text) {
        if (!roundOpen || from === gDrawer || gGuessed[from]) return
        var t = String(text || "").slice(0, 40)
        if (DT.norm(t) === "") return
        if (DT.matches(t, gWord)) {
            var pts = DT.guessPoints(secsLeft())
            var sc = Object.assign({}, gScores)
            sc[from] = (sc[from] || 0) + pts
            sc[gDrawer] = (sc[gDrawer] || 0) + DT.DRAWER_POINTS
            gScores = sc
            var g = Object.assign({}, gGuessed); g[from] = true; gGuessed = g
            broadcast({ t: "correct", who: from, name: nameOf(from), pts: pts })
            var guessers = playersOrder().filter(function (id) { return id !== gDrawer })
            if (guessers.every(function (id) { return gGuessed[id] })) endRound()
        } else {
            broadcast({ t: "guessed", who: from, name: nameOf(from), text: t })
        }
    }
    function scoreList() {
        var l = playersOrder().map(function (id) { return { name: nameOf(id), pts: gScores[id] || 0 } })
        return l.sort(function (a, b) { return b.pts - a.pts })
    }
    function endRound() {
        if (!roundOpen) return
        roundOpen = false
        broadcast({ t: "roundEnd", word: gWord, scores: scoreList() })
    }
    function nextRound() {
        if (!isHost || roundOpen) return
        gRound++
        if (gRound >= playersOrder().length) broadcast({ t: "gameOver", scores: scoreList() })
        else startRound()
    }

    // ============ telephone (host) ============
    function sendTasks() {
        var order = pOrder, n = order.length
        for (var p = 0; p < n; p++) {
            var c = DT.chainFor(p, pStep, n)
            var prev = pStep > 0 ? chains[c].e[pStep - 1] : null
            toPlayer(order[p], { t: "task", step: pStep, total: n, kind: DT.kindAt(pStep),
                                 prev: prev ? { by: prev.by, text: prev.text || "", strokes: prev.strokes || [] } : null })
        }
    }
    function hostSubmit(from, m) {
        if (m.step !== pStep || pSubmitted[from]) return
        takeEntry(from, m, pStep)
    }
    function takeEntry(id, m, step) {
        if (step !== pStep || pSubmitted[id]) return
        var order = pOrder, n = order.length
        var c = DT.chainFor(order.indexOf(id), pStep, n)
        if (c < 0 || order.indexOf(id) < 0) return
        chains[c].e[pStep] = m.kind === "draw"
            ? { kind: "draw", by: nameOf(id), strokes: cleanList(m.strokes) }
            : { kind: "text", by: nameOf(id), text: String(m.text || "").replace(/\s+/g, " ").trim().slice(0, 120) }
        var s = Object.assign({}, pSubmitted); s[id] = true; pSubmitted = s
        if (DT.missing(order, pSubmitted).length === 0) advance()
    }
    function moveOn() {
        if (!isHost || mode !== "phone") return
        var s = pStep, kind = DT.kindAt(pStep)
        DT.missing(pOrder, pSubmitted).forEach(function (id) {
            takeEntry(id, { kind: kind, text: root.t("(no answer)"), strokes: [] }, s)
        })
    }
    function advance() {
        var n = pOrder.length
        pStep++; pSubmitted = ({})
        if (pStep >= n) {
            var out = chains.map(function (c) {
                var e = []
                for (var i = 0; i < n; i++) e.push(c.e[i] || null)
                return { owner: c.owner, e: e }
            })
            broadcast({ t: "reveal", chains: out })
        } else sendTasks()
    }

    // ============ notes (host relays) ============
    function hostNote(from, m) {
        var note = { t: "note", to: m.to || "all", from: from, fromName: nameOf(from), strokes: cleanList(m.strokes) }
        if (note.to === "all") { lan.send(note); clientMsg("host", note) }
        else if (note.to === "host") { if (from !== "host") clientMsg("host", note) }
        else if (note.to !== from && note.to !== "host") lan.sendTo(note.to, note)
    }
    function recipients() {
        var r = [{ id: "all", name: root.t("Everyone") }]
        players.forEach(function (p) { if (p.id !== myId) r.push(p) })
        return r
    }
    function sendNote() {
        var r = recipients()
        var to = r[noteTo % r.length]
        if (noteStrokes.length === 0) { status = root.t("Write something first."); return }
        act({ t: "note", to: to.id, strokes: noteStrokes })
        status = root.t("Sent to %1.", to.name)
        noteStrokes = []
    }

    // ============ timers ============
    Timer {
        id: clk
        interval: 1000; repeat: true
        running: dt.screen === "play" && dt.mode === "guess" && dt.roundOpen
        onTriggered: dt.tick++
    }
    Timer {                                                  // the host ends a round when the minute is up
        id: roundTimer
        interval: 1000; repeat: true
        running: dt.isHost && dt.roundOpen && dt.mode === "guess"
        onTriggered: if (dt.secsLeft() <= 0) dt.endRound()
    }

    // ============ network ============
    LanLink {
        id: lan
        game: "drawtogether"
        onMessage: (from, data) => dt.onMsg(from, data)
        onJoined: (id, name) => { if (dt.isHost) dt.onJoinedHost(id, name) }
        onLeft: (id) => { if (dt.isHost) dt.refreshPlayers() }
        onStateChanged: { if (lan.connected && !lan.isHost) { dt.screen = "joining"; dt.status = root.t("Joined. Waiting for the host to start.") } }
        onDisconnected: (why) => { kb.visible = false; kb.text = ""; dt.status = why ? root.t("Disconnected: %1", why) : root.t("Disconnected."); dt.screen = "menu"; dt.mode = ""; dt.players = [] }
    }

    Component.onCompleted: {
        var d = {}
        try { d = JSON.parse(sys.readData("drawtogether") || "{}") } catch (e) { d = {} }
        myName = d.name || root.t("Tablet %1", 10 + Math.floor(Math.random() * 90))
        inbox = d.inbox || []
        saveData()
    }

    // ============ header ============
    AppHeader {
        id: hd
        title: root.t("Draw Together")
        note: dt.screen === "play" ? dt.modeLabel.toUpperCase() : dt.screen === "inbox" ? root.t("%1 NOTES", dt.inbox.length) : ""
    }
    Text {
        id: statusLine
        anchors.top: hd.bottom; anchors.topMargin: 6; x: 20; width: 818; wrapMode: Text.WordWrap
        font.family: root.sans; font.pixelSize: root.fs(26); color: "#333"
        text: dt.status
    }

    // ============ menu ============
    Item {
        id: menuView
        anchors.top: statusLine.bottom; anchors.topMargin: 16; anchors.left: parent.left; width: parent.width
        visible: dt.screen === "menu"
        Text {
            x: 20; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(34)
            text: root.t("Draw on one page with friends on other tablets on the same Wi-Fi. One tablet hosts, the others join.")
        }
        Btn { x: 20; y: 180; width: 818; height: 96; size: 34; label: root.t("Host a game"); filled: true; onClicked: { dt.status = ""; dt.screen = "pick" } }
        Btn { x: 20; y: 300; width: 818; height: 96; size: 34; label: root.t("Join a game"); onClicked: { dt.status = ""; lan.browse(); dt.screen = "browse" } }
        Btn { x: 20; y: 420; width: 818; height: 96; size: 34; label: root.t("My notes (%1)", dt.inbox.length); onClicked: { dt.inboxPage = 0; dt.screen = "inbox" } }
        Text {
            x: 20; y: 560; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
            text: root.t("You are shown as “%1” to the others. Every tablet needs the same version of this app.", dt.myName)
        }
    }

    // ============ pick a game (host) ============
    Item {
        id: pickView
        anchors.top: statusLine.bottom; anchors.topMargin: 16; anchors.left: parent.left; width: parent.width
        visible: dt.screen === "pick"
        Text { x: 20; width: 818; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: root.t("Pick a game") }
        Repeater {
            model: [["board", root.t("Shared whiteboard"), root.t("Everyone draws on one page at the same time. Strokes show on every tablet. Undo your own.")],
                    ["guess", root.t("Guess the doodle"), root.t("One player draws a secret word, the others guess it. Quick guesses score more. Needs 2 or more tablets.")],
                    ["phone", root.t("Telephone drawing"), root.t("Write a sentence, the next tablet draws it, the next writes what it sees. Needs 2 or more tablets.")],
                    ["notes", root.t("Handwritten notes"), root.t("Write a short note by hand and send it to everyone, or to one tablet. Notes arrive in your inbox.")]]
            Rectangle {
                x: 20; y: 80 + index * 250; width: 818; height: 226; radius: 14; color: "white"; border.width: 3; border.color: "black"
                Text { x: 28; y: 20; width: 802; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: modelData[1] }
                Text { x: 28; y: 84; width: 802; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#333"; text: modelData[2] }
                MouseArea { anchors.fill: parent; onClicked: dt.hostGame(modelData[0]) }
            }
        }
        Btn { x: 20; y: 1090; width: 818; height: 96; size: 30; label: root.t("‹ Back"); dim: false; onClicked: dt.screen = "menu" }
    }

    // ============ browse and join ============
    Item {
        id: browseView
        anchors.top: statusLine.bottom; anchors.topMargin: 16; anchors.left: parent.left; width: parent.width
        visible: dt.screen === "browse"
        property int pg: 0
        readonly property var found: lan.peers
        readonly property int pages: DT.pageCount(found.length, 5)
        onPagesChanged: if (pg > pages - 1) pg = Math.max(0, pages - 1)
        Text { x: 20; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
               text: browseView.found.length ? root.t("Tables nearby") : root.t("Looking for tables nearby...") }
        Text { x: 20; y: 56; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
               text: browseView.found.length ? root.t("Tap a table to join it.") : root.t("Ask the host to start a game on the same Wi-Fi. This list refreshes by itself.") }
        Repeater {
            model: browseView.found.slice(browseView.pg * 5, browseView.pg * 5 + 5)
            Btn {
                x: 20; y: 140 + index * 112; width: 818; height: 100; size: 28
                label: modelData.name + "  ·  " + root.t(modelData.info || "") + "  ·  " + root.t("%1 here", modelData.players)
                onClicked: { lan.join(modelData.host, modelData.port, dt.myName); dt.status = root.t("Joining..."); dt.screen = "joining" }
            }
        }
        Btn { x: 20; y: 1000; width: 260; height: 90; size: 28; label: root.t("‹ Prev"); dim: browseView.pg === 0; onClicked: if (browseView.pg > 0) browseView.pg-- }
        Btn { x: 299; y: 1000; width: 260; height: 90; size: 28; label: root.t("Refresh"); onClicked: lan.browse() }
        Btn { x: 578; y: 1000; width: 260; height: 90; size: 28; label: root.t("Next ›"); dim: browseView.pg >= browseView.pages - 1; onClicked: if (browseView.pg < browseView.pages - 1) browseView.pg++ }
        Btn { x: 20; y: 1120; width: 818; height: 96; size: 30; label: root.t("‹ Back"); onClicked: { lan.stop(); dt.screen = "menu" } }
    }

    // ============ host lobby ============
    Item {
        id: lobbyView
        anchors.top: statusLine.bottom; anchors.topMargin: 16; anchors.left: parent.left; width: parent.width
        visible: dt.screen === "lobby"
        Text { x: 20; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: dt.modeLabelOf(dt.pickMode) }
        Text { x: 20; y: 60; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: root.t("Waiting for the others to join. Tablets on this Wi-Fi can see your table in Join a game.") }
        Column {
            x: 20; y: 180; width: 818; spacing: 12
            Repeater {
                model: dt.players
                Text { font.family: root.sans; font.pixelSize: root.fs(32); color: "black"
                       text: (index + 1) + ".  " + modelData.name + (modelData.id === "host" ? "  " + root.t("(host)") : "") }
            }
        }
        Btn { visible: dt.pickMode === "guess"; x: 20; y: 760; width: 818; height: 96; size: 30
              label: dt.level === "hard" ? root.t("Words: Hard (long words)") : root.t("Words: Easy"); onClicked: dt.level = dt.level === "hard" ? "easy" : "hard" }
        Btn { x: 20; y: 880; width: 818; height: 120; size: 38; filled: true; label: root.t("Start"); onClicked: dt.startGame() }
        Text { x: 20; y: 1020; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: dt.status ? "#d4141c" : "#555"
               text: dt.status || root.t("Needs %1 or more tablets to start.", dt.needs()) }
        Btn { x: 20; y: 1140; width: 818; height: 96; size: 30; label: root.t("Close the table"); onClicked: dt.stopGame() }
    }

    // ============ joined, waiting ============
    Item {
        id: joinView
        anchors.top: statusLine.bottom; anchors.topMargin: 16; anchors.left: parent.left; width: parent.width
        visible: dt.screen === "joining"
        Text { x: 20; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: lan.connected ? root.t("Joining the table") : root.t("Joining ...") }
        Text { x: 20; y: 80; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#555"
               text: root.t("When the host starts a game, it opens here. Nothing to do until then.") }
        Column {
            x: 20; y: 220; width: 818; spacing: 12
            Repeater { model: dt.players; Text { font.family: root.sans; font.pixelSize: root.fs(30); text: "•  " + modelData.name } }
        }
        Btn { x: 20; y: 1140; width: 818; height: 96; size: 30; label: root.t("Leave"); onClicked: dt.stopGame() }
    }

    // ============ playing ============
    Item {
        id: playView
        anchors.top: statusLine.bottom; anchors.topMargin: 0; anchors.left: parent.left; width: parent.width; height: 1480
        visible: dt.screen === "play"

        // --- shared whiteboard ---
        DrawTogetherPad {
            id: boardPad
            visible: dt.mode === "board"
            x: 20; y: 16; width: 818; height: 880
            strokes: dt.strokes; col: dt.colour; live: true
            active: dt.screen === "play" && dt.mode === "board"
            onFinished: (pts) => dt.act({ t: "stroke", s: dt.ownStroke(pts) })
        }

        // --- guess the doodle ---
        Text {
            id: guessInfo
            visible: dt.mode === "guess"
            x: 20; y: 16; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#333"
            text: root.t("Round %1 of %2", dt.roundN, dt.roundOf) + "  ·  " + (dt.gDrawer === dt.myId ? root.t("you are drawing") : root.t("%1 is drawing", dt.drawerName))
                  + (dt.roundOpen ? "  ·  " + root.t("%1 left", dt.clock(dt.secsLeft())) : "")
        }
        Text {
            visible: dt.mode === "guess" && dt.gDrawer === dt.myId && dt.roundOpen
            x: 20; y: 80; width: 818; font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
            text: root.t("Draw: %1", dt.secret)
        }
        Text {
            visible: dt.mode === "guess" && dt.gDrawer !== dt.myId && dt.roundOpen
            x: 20; y: 80; width: 818; font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold; wrapMode: Text.WordWrap
            text: root.t("Guess the word: %1", Array(dt.roundLen + 1).join("_ "))
        }
        DrawTogetherPad {
            id: guessPad
            visible: dt.mode === "guess"
            x: 20; y: 150; width: 818; height: 700
            strokes: dt.strokes; col: dt.colour
            live: dt.mode === "guess" && dt.roundOpen && dt.gDrawer === dt.myId
            active: dt.screen === "play" && dt.mode === "guess"
            onFinished: (pts) => dt.act({ t: "stroke", s: dt.ownStroke(pts) })
        }
        Text {
            visible: dt.mode === "guess" && dt.endPhase !== ""
            x: 20; y: 880; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(36)
            text: dt.endPhase === "round" ? root.t("The word was %1.  Scores:", dt.endWord) : root.t("Game over. Final scores:")
        }
        Column {
            visible: dt.mode === "guess" && dt.endPhase !== ""
            x: 20; y: 940; width: 818; spacing: 8
            Repeater { model: dt.endScores; Text { font.family: root.sans; font.pixelSize: root.fs(28); text: modelData.name + "  " + root.t("%1 points", modelData.pts) } }
        }
        Column {
            visible: dt.mode === "guess" && dt.endPhase === "" && dt.roundOpen && dt.gDrawer !== dt.myId
            x: 20; y: 880; width: 818; spacing: 6
            Repeater {
                model: dt.guessLog
                Text { font.family: root.sans; font.pixelSize: root.fs(26); color: modelData.indexOf("got it") >= 0 ? "#178a3c" : "#333"; text: modelData.indexOf("got it") >= 0 ? root.t(modelData) : modelData }
            }
        }
        Btn {
            visible: dt.mode === "guess" && dt.gDrawer !== dt.myId && dt.roundOpen && !kb.visible
            x: 20; y: 1040; width: 818; height: 96; size: 30; filled: true; label: root.t("Type a guess")
            onClicked: kb.visible = true
        }
        Btn {
            visible: dt.mode === "guess" && dt.isHost && dt.endPhase === "round"
            x: 20; y: 1300; width: 818; height: 96; size: 30; filled: true
            label: dt.gRound + 1 >= dt.playersOrder().length ? root.t("Finish the game") : root.t("Next round")
            onClicked: dt.nextRound()
        }
        Text {
            visible: dt.mode === "guess" && dt.isHost && dt.endPhase === "round"
            x: 20; y: 1220; width: 818; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"; wrapMode: Text.WordWrap
            text: root.t("Tap Next round when everyone is ready.")
        }

        // --- telephone drawing ---
        Text {
            id: phPrompt
            visible: dt.mode === "phone" && !dt.phSent
            x: 20; y: 16; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
            text: dt.ph.kind === "draw" ? root.t("Draw this:  “%1”", (dt.ph.prev && dt.ph.prev.text) || "")
                  : dt.ph.step === 0 ? root.t("Write a sentence. Anything you like.") : root.t("Write what this picture shows.")
        }
        Text {
            visible: dt.mode === "phone" && !dt.phSent
            anchors.top: phPrompt.bottom; anchors.topMargin: 4; anchors.left: phPrompt.left; width: 818
            font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"
            text: root.t("Step %1 of %2", (dt.ph.step || 0) + 1, dt.ph.total || 0)
        }
        DrawTogetherPad {
            id: phDrawPad
            visible: dt.mode === "phone" && !dt.phSent && dt.ph.kind === "draw"
            x: 20; y: 170; width: 818; height: 760
            strokes: dt.phStrokes; col: dt.colour; live: true
            active: dt.screen === "play" && dt.mode === "phone" && !dt.phSent
            onFinished: (pts) => dt.phStrokes = dt.phStrokes.concat([dt.ownStroke(pts)])
        }
        DrawTogetherPad {
            id: phSeePad
            visible: dt.mode === "phone" && !dt.phSent && dt.ph.kind !== "draw" && dt.ph.step > 0
            x: 20; y: 170; width: 818; height: 760
            strokes: dt.ph.prev ? dt.cleanList(dt.ph.prev.strokes) : []; live: false
        }
        Rectangle {
            id: phBox
            visible: dt.mode === "phone" && !dt.phSent && dt.ph.kind !== "draw"
            x: 20; y: dt.ph.step > 0 ? 960 : 170; width: 818; height: 120; radius: 14; border.width: 3
            border.color: kb.visible ? "black" : "#bbb"
            Text { x: 20; y: 30; width: 778; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(32)
                   text: dt.phText.length ? dt.phText + (kb.visible ? "▏" : "") : root.t("Tap here to type"); color: dt.phText.length ? "black" : "#999" }
            MouseArea { anchors.fill: parent; onClicked: kb.visible = true }
        }
        Btn {
            visible: dt.mode === "phone" && !dt.phSent && !kb.visible
            x: 20; y: 1110; width: 818; height: 96; size: 30; filled: true
            label: root.t("Send"); dim: (dt.ph.kind === "draw" ? dt.phStrokes.length === 0 : dt.phText.trim() === "")
            onClicked: {
                var m
                if (dt.ph.kind === "draw") { if (dt.phStrokes.length === 0) return; m = { t: "submit", step: dt.ph.step, kind: "draw", strokes: dt.phStrokes } }
                else { if (dt.phText.trim() === "") return; m = { t: "submit", step: dt.ph.step, kind: "text", text: dt.phText } }
                dt.phSent = true
                dt.act(m)
            }
        }
        Text {
            visible: dt.mode === "phone" && dt.phSent
            x: 20; y: 300; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(44); text: root.t("Sent!")
        }
        Text {
            visible: dt.mode === "phone" && dt.phSent
            x: 20; y: 380; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#555"
            text: root.t("Waiting for the others to finish this step. The host can move on without them.")
        }
        Btn {
            visible: dt.mode === "phone" && dt.isHost && !kb.visible
            x: 20; y: 1260; width: 818; height: 90; size: 28; label: root.t("Move on without the others"); onClicked: dt.moveOn()
        }

        // --- handwritten notes ---
        Item {
            visible: dt.mode === "notes"
            anchors.fill: parent
            Text { x: 20; y: 16; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#333"
                   text: root.t("Write a note. Send it to everyone, or to one tablet.") }
            DrawTogetherPad {
                id: notePad
                x: 20; y: 90; width: 818; height: 640
                strokes: dt.noteStrokes; col: dt.colour; live: true
                active: dt.screen === "play" && dt.mode === "notes"
                onFinished: (pts) => dt.noteStrokes = dt.noteStrokes.concat([dt.ownStroke(pts)])
            }
            Btn {
                x: 20; y: 760; width: 818; height: 96; size: 30
                label: root.t("Send to: %1", dt.recipients()[dt.noteTo % dt.recipients().length].name)
                onClicked: dt.noteTo = dt.noteTo + 1
            }
            Btn { x: 20; y: 880; width: 400; height: 96; size: 30; filled: true; label: root.t("Send note"); onClicked: dt.sendNote() }
            Btn { x: 438; y: 880; width: 400; height: 96; size: 30; label: root.t("Clear"); onClicked: dt.noteStrokes = [] }
            Btn { x: 20; y: 1000; width: 400; height: 96; size: 30; label: root.t("Undo")
                  onClicked: { var a = dt.noteStrokes.slice(); a.pop(); dt.noteStrokes = a } }
            Btn { x: 438; y: 1000; width: 400; height: 96; size: 30; label: root.t("Inbox (%1)", dt.inbox.length); onClicked: { dt.inboxPage = 0; dt.screen = "inbox" } }
        }

        // --- shared colour and tools (board, guess drawer, telephone drawing) ---
        Row {
            id: toolRow
            visible: (dt.mode === "board") || (dt.mode === "guess" && dt.gDrawer === dt.myId && dt.roundOpen) || (dt.mode === "phone" && !dt.phSent && dt.ph.kind === "draw")
            x: 20; y: dt.mode === "board" ? 920 : (dt.mode === "guess" ? 870 : 940)
            width: 818; spacing: 12
            Repeater {
                model: dt.colours
                Rectangle {
                    width: 88; height: 88; radius: 44; color: modelData[0]
                    border.width: dt.colour === modelData[0] ? 8 : 2; border.color: dt.colour === modelData[0] ? "#777" : "black"
                    MouseArea { anchors.fill: parent; onClicked: dt.colour = modelData[0] }
                }
            }
            Btn { width: 150; height: 88; size: 26; label: root.t("Undo")
                  onClicked: {
                      if (dt.mode === "phone") { var a = dt.phStrokes.slice(); a.pop(); dt.phStrokes = a; return }
                      for (var i = dt.strokes.length - 1; i >= 0; i--) if (dt.strokes[i].by === dt.myId) { dt.act({ t: "undo", id: dt.strokes[i].id }); return }
                  } }
            Btn { width: 150; height: 88; size: 26; label: root.t("Clear mine")
                  onClicked: { if (dt.mode === "phone") dt.phStrokes = []; else dt.act({ t: "wipe", by: dt.myId }) } }
        }
        Btn {
            x: 20; y: 1400; width: 818; height: 90; size: 28; label: root.t("Leave the game")
            onClicked: dt.stopGame()
        }
    }

    // ============ reveal (telephone) ============
    Item {
        id: revealView
        anchors.top: statusLine.bottom; anchors.topMargin: 0; anchors.left: parent.left; width: parent.width; height: 1480
        visible: dt.screen === "reveal"
        readonly property var page: dt.revealList.length ? dt.revealList[dt.inboxPage % dt.revealList.length] : null
        Text { x: 20; y: 16; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: revealView.page ? root.t("Chain by %1", revealView.page.owner) : "" }
        Text { x: 20; y: 70; width: 818; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: revealView.page ? root.t("Step %1 of %2", revealView.page.step + 1, revealView.page.of) + (revealView.page.entry ? "  ·  " + root.t("by %1", revealView.page.entry.by) : "") : root.t("Nothing to show.") }
        Text {
            visible: revealView.page && revealView.page.entry && revealView.page.entry.kind !== "draw"
            x: 20; y: 200; width: 818; height: 800; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(56)
            verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
            text: revealView.page && revealView.page.entry ? "“" + (revealView.page.entry.text || "") + "”" : ""
        }
        DrawTogetherPad {
            visible: revealView.page && revealView.page.entry && revealView.page.entry.kind === "draw"
            x: 20; y: 150; width: 818; height: 860
            strokes: revealView.page && revealView.page.entry ? dt.cleanList(revealView.page.entry.strokes) : []; live: false
        }
        Btn { x: 20; y: 1060; width: 260; height: 90; size: 28; label: root.t("‹ Prev"); dim: dt.inboxPage === 0; onClicked: if (dt.inboxPage > 0) dt.inboxPage-- }
        Btn { x: 299; y: 1060; width: 260; height: 90; size: 28; label: root.t("Next ›"); dim: dt.inboxPage >= dt.revealList.length - 1
              onClicked: if (dt.inboxPage < dt.revealList.length - 1) dt.inboxPage++ }
        Text { x: 20; y: 1170; width: 818; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"; wrapMode: Text.WordWrap
               text: root.t("%1 of %2", dt.inboxPage + 1, dt.revealList.length) + "  ·  " + root.t("Each chain starts with a sentence, then a picture, then a guess at the picture.") }
        Btn { x: 20; y: 1300; width: 818; height: 96; size: 30; filled: true; label: root.t("Back to the table")
              onClicked: dt.screen = dt.isHost || lan.connected ? "play" : "menu" }
        Btn { x: 20; y: 1420; width: 818; height: 90; size: 28; label: root.t("Leave the game"); onClicked: dt.stopGame() }
    }

    // ============ notes inbox ============
    Item {
        id: inboxView
        anchors.top: statusLine.bottom; anchors.topMargin: 0; anchors.left: parent.left; width: parent.width; height: 1480
        visible: dt.screen === "inbox"
        readonly property var note: dt.inbox.length ? dt.inbox[dt.inboxPage % dt.inbox.length] : null
        Text { x: 20; y: 16; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: inboxView.note ? root.t("From %1", inboxView.note.from) : root.t("Your inbox is empty") }
        Text { x: 20; y: 70; width: 818; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: inboxView.note ? root.t("%1 of %2", dt.inboxPage + 1, dt.inbox.length) : root.t("Notes sent to you appear here.") }
        DrawTogetherPad {
            visible: !!inboxView.note
            x: 20; y: 130; width: 818; height: 860
            strokes: inboxView.note ? inboxView.note.strokes : []; live: false
        }
        Btn { x: 20; y: 1020; width: 260; height: 90; size: 28; label: root.t("‹ Prev"); dim: dt.inboxPage === 0; onClicked: if (dt.inboxPage > 0) dt.inboxPage-- }
        Btn { x: 299; y: 1020; width: 260; height: 90; size: 28; label: root.t("Next ›"); dim: dt.inboxPage >= dt.inbox.length - 1
              onClicked: if (dt.inboxPage < dt.inbox.length - 1) dt.inboxPage++ }
        Btn { x: 578; y: 1020; width: 260; height: 90; size: 28; label: root.t("Delete"); visible: !!inboxView.note
              onClicked: { var a = dt.inbox.slice(); a.splice(dt.inboxPage, 1); dt.inbox = a; dt.saveData(); if (dt.inboxPage >= a.length) dt.inboxPage = Math.max(0, a.length - 1) } }
        Btn { x: 20; y: 1160; width: 818; height: 96; size: 30; filled: true; label: root.t("‹ Back"); onClicked: dt.screen = lan.connected || dt.isHost ? "play" : "menu" }
    }

    Keyboard {
        id: kb
        anchors.bottom: parent.bottom
        visible: false
        onEnter: {
            if (dt.mode === "guess") { dt.act({ t: "guess", text: kb.text }); kb.text = "" }
            else if (dt.mode === "phone") { dt.phText = kb.text }
        }
        onTextChanged: if (dt.mode === "phone") dt.phText = kb.text
        onHide: kb.visible = false
    }
}
