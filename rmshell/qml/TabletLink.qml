import QtQuick
import Rmshell 1.0
import "TabletLinkLib.js" as TL
// Tablet Link: several reMarkable tablets on the same Wi-Fi can
//  - send a file (a Game Boy game, music, a picture, a book, a comic) to another tablet, which saves it in the right folder,
//  - share a scoreboard with a turn timer for a board game,
//  - show the same slides (pictures in the Slides folder) on every tablet, with one tablet turning the pages.
// One tablet hosts ("Host a game here"), the others find it and join. The host passes messages on.
// The pure logic (routing, chunks, scoreboard) is in TabletLinkLib.js.
Item {
    id: tk
    property string mode: "menu"          // menu | connect | cats | files | to | confirm | sending | scores | present
    property string myName: "Tablet"
    property var roster: []               // [{id, name}]: every tablet in the link (sent by the host)
    property string note: ""
    property int pg: 0
    property var cat: null                // category being browsed for sending
    property var files: []                // file names in that folder
    property string pick: ""              // file chosen to send
    property int pickSize: 0
    property var recip: null              // {id, name} chosen to receive it
    property var out: null                // sending: {id, name, path, size, n, i, recip, cat, state, msg}
    property var inc: null                // receiving: {id, from, fromName, name, size, cat, n, i, part, dest, state, msg}
    property var board: null              // scoreboard (see TabletLinkLib.js)
    property int nPlayers: 2
    property int nTimer: 0                // seconds per turn, 0 = no timer
    property var deck: null               // presenter slides: {names, slide}
    property bool presenting: false       // this tablet is the presenter
    property int slideCount: 0
    property int tick: 0
    readonly property bool timing: board !== null && board.running === true && (tick, TL.remainingNow(board, Date.now())) > 0
    readonly property bool busy: out !== null || inc !== null || timing

    LanLink {
        id: lan
        game: "tabletlink"
        info: "Tablet Link"
        onMessage: (from, data) => tk.receive(from, data)
        onJoined: (id, name) => tk.updateRoster()
        onLeft: (id) => tk.updateRoster()
        onDisconnected: (why) => { tk.note = root.t(why); tk.roster = []; tk.dropTransfers() }
    }
    Timer { id: outWatch; interval: 30000; repeat: false
            running: tk.out !== null && (tk.out.state === "waiting" || tk.out.state === "sending")
            onTriggered: tk.failOut(root.t("The other tablet stopped answering.")) }
    TabletFiles { id: tf }
    LineProcess { id: lp }
    Timer { id: ticker; interval: 1000; repeat: true; running: tk.mode === "scores" && tk.timing
            onTriggered: tk.tick++ }

    onBusyChanged: root.appKeepAwake = busy
    Component.onCompleted: {
        var ip = lan.ownAddress()
        myName = ip ? "Tablet " + ip.split(".").pop() : "Tablet"
    }

    function patchOut(p) { var c = {}; for (var k in out) c[k] = out[k]; for (var j in p) c[j] = p[j]; out = c; if (out.state === "waiting" || out.state === "sending") outWatch.restart() }
    function failOut(msg) {
        if (!out || (out.state !== "waiting" && out.state !== "sending")) return
        sendEnv(out.recip.id, "cancel", { id: out.id })
        patchOut({ state: "failed", msg: msg })
    }
    function checkRecip() {
        if (!out || (out.state !== "waiting" && out.state !== "sending") || !roster.length) return
        for (var i = 0; i < roster.length; i++) if (roster[i].id === out.recip.id) return
        failOut(root.t("The other tablet left the link."))
    }
    function patchInc(p) { var c = {}; for (var k in inc) c[k] = inc[k]; for (var j in p) c[j] = p[j]; inc = c }
    function newId() { return Date.now().toString(36) + Math.floor(Math.random() * 1000000).toString(36) }
    function shortName(s) { return s.length > 44 ? s.slice(0, 41) + "…" : s }
    function catLabel(id) { var c = TL.category(id); return c ? root.t(c.label) : root.t("Received files") }
    function hostName() { for (var i = 0; i < roster.length; i++) if (roster[i].id === "host") return roster[i].name; return root.t("the host") }
    function others() { var l = []; for (var i = 0; i < roster.length; i++) if (roster[i].id !== lan.myId) l.push(roster[i]); return l }
    function peerIds() { var ids = [], cl = lan.clients; for (var i = 0; i < cl.length; i++) ids.push(cl[i].id); return ids }
    function timerLabel(v) { return v ? root.t("%1 seconds per turn", v) : root.t("off") }
    function clockText() { tk.tick; return tk.board ? (tk.board.on ? TL.clock(TL.remainingNow(tk.board, Date.now())) : root.t("No timer")) : "" }
    Connections {
        target: lan
        function onPeersChanged() { tk.pg = Math.min(tk.pg, Math.max(0, Math.ceil(lan.peers.length / 4) - 1)) }
    }
    function pageOf(list, size) { return list.slice(pg * size, pg * size + size) }
    function screenTitle() {
        return { connect: root.t("Connect tablets"), cats: root.t("Send a file"), files: root.t("Choose a file"), to: root.t("Send to"),
                 confirm: root.t("Send this file?"), sending: root.t("Sending"), scores: root.t("Scoreboard & timer"), present: root.t("Presenter mode") }[mode] || ""
    }
    function goMenu() { mode = "menu"; pg = 0 }

    // ── messages: a tablet sends everything to the host; the host passes it on ──
    function sendEnv(to, k, p) {
        if (!lan.connected) return false
        var e = TL.envelope(lan.myId, to, k, p)
        if (!lan.isHost) { lan.send(e); return true }
        if (to === "all") { var cl = lan.clients; for (var i = 0; i < cl.length; i++) lan.sendTo(cl[i].id, e) }
        else if (to !== "host") lan.sendTo(to, e)
        return true
    }
    function receive(from, env) {
        if (!env || env.v !== 1) return
        if (lan.isHost) {
            var r = TL.routeAtHost(env, from, "host", peerIds())
            for (var i = 0; i < r.forward.length; i++) lan.sendTo(r.forward[i], env)
            if (!r.local) return
        } else if (!TL.forTablet(env, lan.myId)) return
        handle(env)
    }
    function handle(env) {
        var p = env.p || {}
        switch (env.k) {
        case "roster": roster = p.list || []; checkRecip(); break
        case "board": if (lan.isHost) applyBoard(p); break
        case "boardState": board = TL.adopt(p, Date.now()); break
        case "deck":
            if (!p.names || !p.names.length) { if (deck && !presenting) { deck = null; if (mode === "present") mode = "menu" } break }
            deck = { names: p.names, slide: p.slide || 0 }
            presenting = false
            mode = "present"
            break
        case "slide": if (deck) deck = TL.goSlide(deck, p.n); break
        case "offer": onOffer(env); break
        case "accept": if (out && out.id === p.id && out.state === "waiting") { patchOut({ state: "sending" }); sendChunk(0) } break
        case "decline": if (out && out.id === p.id) patchOut({ state: "declined" }); break
        case "chunk": onChunk(env); break
        case "ack": if (out && out.id === p.id && out.state === "sending") sendChunk(p.i + 1); break
        case "done": onDone(env); break
        case "cancel": onCancel(env); break
        }
    }

    // ── link ──
    function rosterList() {
        var l = [{ id: "host", name: myName }], cl = lan.clients
        for (var i = 0; i < cl.length; i++) l.push({ id: cl[i].id, name: cl[i].name })
        return l
    }
    function updateRoster() {
        if (!lan.isHost) return
        roster = rosterList()
        sendEnv("all", "roster", { list: roster })
        checkRecip()
    }
    function hostGame() {
        if (lan.host(myName, 6)) { roster = rosterList(); note = "" }
        else note = root.t("Couldn't start a game here. Check the Wi-Fi and try again.")
    }
    function browse() { lan.browse(); pg = 0 }
    function join(p) { note = root.t("Connecting to %1…", p.name); lan.join(p.host, p.port, myName) }
    function leave() { lan.stop(); roster = []; dropTransfers(); note = root.t("Disconnected.") }
    function dropTransfers() {
        if (inc && inc.part) tf.removeFile(inc.part)
        inc = null
        if (out && (out.state === "waiting" || out.state === "sending")) patchOut({ state: "failed", msg: root.t("The link was lost.") })
    }

    // ── sending a file ──
    function openCat(c) { cat = c; files = lp.listDir(tf.home + "/" + c.rel, TL.listPatterns(c)); pg = 0; mode = "files" }
    function chooseFile(name) {
        pick = name
        pickSize = tf.size(tf.home + "/" + cat.rel + "/" + name)
        mode = "to"
    }
    function startSend() {
        if (out && (out.state === "waiting" || out.state === "sending")) { mode = "sending"; return }
        if (!lan.connected) { note = root.t("Connect to another tablet first."); mode = "connect"; return }
        var path = tf.home + "/" + cat.rel + "/" + pick
        var size = tf.size(path)
        if (size <= 0) { note = root.t("That file is empty or can't be read."); mode = "menu"; return }
        out = { id: newId(), name: TL.safeName(pick), path: path, size: size, n: TL.chunkCount(size), i: 0,
                recip: recip, cat: cat.id, state: "waiting", msg: "" }
        sendEnv(recip.id, "offer", { id: out.id, name: out.name, size: size, cat: cat.id, fromName: myName })
        mode = "sending"
    }
    function sendChunk(i) {
        if (!out) return
        if (i >= out.n) { sendEnv(out.recip.id, "done", { id: out.id }); patchOut({ i: i, state: "done" }); return }
        var d = tf.readB64(out.path, TL.chunkOffset(i), TL.CHUNK)
        if (d === "") { sendEnv(out.recip.id, "cancel", { id: out.id }); patchOut({ state: "failed", msg: root.t("The file could not be read.") }); return }
        patchOut({ i: i })
        sendEnv(out.recip.id, "chunk", { id: out.id, i: i, d: d })
    }
    function cancelOut() {
        if (out && (out.state === "waiting" || out.state === "sending")) sendEnv(out.recip.id, "cancel", { id: out.id })
        if (out) patchOut({ state: "cancelled" })
    }
    function outPct() { return out ? TL.percent(Math.min(out.size, out.i * TL.CHUNK), out.size) : 0 }
    function outText() {
        if (!out) return ""
        var who = out.recip.name
        switch (out.state) {
        case "waiting": return root.t("Waiting for %1 to tap Accept on their tablet. Keep Tablet Link open here.", who)
        case "sending": return root.t("Sending “%1” to %2: %3%", out.name, who, outPct())
        case "done": return root.t("Sent “%1” to %2. It is saved in their %3 folder.", out.name, who, catLabel(out.cat))
        case "declined": return root.t("%1 said no thanks.", who)
        case "cancelled": return root.t("Cancelled.")
        case "failed": return out.msg || root.t("The file didn't get there.")
        }
        return ""
    }

    // ── receiving a file ──
    function onOffer(env) {
        var p = env.p
        if (inc || out) { sendEnv(env.from, "decline", { id: p.id }); return }
        if (lp.freeBytes(tf.home) < p.size + TL.MIN_FREE) {
            sendEnv(env.from, "decline", { id: p.id })
            note = root.t("Not enough free space here for “%1”.", p.name)
            return
        }
        inc = { id: p.id, from: env.from, fromName: p.fromName || root.t("Another tablet"), name: TL.safeName(p.name), size: p.size,
                cat: p.cat, n: TL.chunkCount(p.size), i: 0, part: "", dest: "", state: "offer", msg: "" }
    }
    function acceptIn() {
        if (!inc || inc.state !== "offer") return
        var dir = tf.home + "/" + TL.destRel(inc.cat)
        tf.mkpath(dir)
        var name = TL.uniqueName(inc.name, function (n) { return lp.exists(dir + "/" + n) })
        var dest = dir + "/" + name
        tf.removeFile(dest + ".part")
        patchInc({ dest: dest, part: dest + ".part", state: "receiving" })
        sendEnv(inc.from, "accept", { id: inc.id })
    }
    function declineIn() { if (inc) sendEnv(inc.from, "decline", { id: inc.id }); inc = null }
    function endIn(state, msg, tell) {
        if (!inc) return
        if (inc.part) tf.removeFile(inc.part)
        if (tell) sendEnv(inc.from, "cancel", { id: inc.id })
        patchInc({ state: state, msg: msg })
    }
    function onChunk(env) {
        var p = env.p
        if (!inc || inc.state !== "receiving" || inc.id !== p.id || p.i !== inc.i) return
        if (!tf.appendB64(inc.part, p.d)) { endIn("failed", root.t("The file could not be written. Is there room on this tablet?"), true); return }
        patchInc({ i: inc.i + 1 })
        sendEnv(inc.from, "ack", { id: inc.id, i: p.i })
    }
    function onDone(env) {
        if (!inc || inc.state !== "receiving" || inc.id !== env.p.id) return
        if (inc.i !== inc.n || tf.size(inc.part) !== inc.size) { endIn("failed", root.t("The file arrived incomplete."), true); return }
        if (!tf.moveFile(inc.part, inc.dest)) { endIn("failed", root.t("The file could not be saved."), true); return }
        patchInc({ state: "saved" })
    }
    function onCancel(env) {
        if (inc && inc.id === env.p.id && inc.state !== "saved") endIn("cancelled", root.t("The other tablet cancelled."), false)
        if (out && out.id === env.p.id) patchOut({ state: "cancelled" })
    }
    function inPct() { return inc ? TL.percent(Math.min(inc.size, inc.i * TL.CHUNK), inc.size) : 0 }

    // ── scoreboard ──
    function applyBoard(op) {
        board = TL.reduceBoard(board, op, Date.now())
        if (lan.isHost) sendEnv("all", "boardState", TL.snapshot(board, Date.now()))
    }
    function boardOp(op) {
        if (lan.connected && !lan.isHost) sendEnv("host", "board", op)
        else applyBoard(op)
    }
    function newGame() {
        var names = []
        for (var i = 0; i < nPlayers; i++) names.push(root.t("Player %1", i + 1))
        boardOp({ op: "newGame", names: names, secs: nTimer || 60, on: nTimer > 0 })
    }

    // ── presenter mode ──
    function slideNames() { var c = TL.category("slides"); return lp.listDir(tf.home + "/" + c.rel, TL.listPatterns(c)) }
    function openPresenter() { slideCount = slideNames().length; mode = "present" }
    function startDeck() {
        var names = slideNames()
        if (!names.length) return
        deck = TL.newDeck(names)
        presenting = true
        sendEnv("all", "deck", { names: names, slide: 0 })
    }
    function stopDeck() {
        if (presenting) sendEnv("all", "deck", { names: [] })
        deck = null; presenting = false; goMenu()
    }
    function turnSlide(n) {
        if (!deck || !presenting) return
        deck = TL.goSlide(deck, n)
        sendEnv("all", "slide", { n: deck.slide })
    }

    // ── screens ──
    AppHeader { id: hd; title: root.t("Tablet Link"); note: lan.connected ? (lan.isHost ? root.t("HOSTING") : root.t("LINKED")) : root.t("NOT LINKED") }

    Btn { id: backBtn; visible: tk.mode !== "menu" && !tk.inc && !(tk.mode === "sending" && tk.out !== null && (tk.out.state === "waiting" || tk.out.state === "sending")); x: 0; y: 140; label: root.t("‹ Menu"); width: 220; height: 96
          onClicked: tk.goMenu() }
    Text { visible: tk.mode !== "menu"; x: 250; y: 150; width: 600; elide: Text.ElideRight; text: tk.screenTitle()
           font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold }

    // menu
    Column {
        visible: tk.mode === "menu"
        x: 0; y: 150; width: 858; spacing: 18
        Text {
            width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30); lineHeight: 1.2
            text: lan.connected
                  ? (lan.isHost ? root.t("You are hosting. Tablets linked: %1. The others find this tablet under Connect tablets.", Math.max(0, tk.roster.length - 1))
                                : root.t("Linked to %1 as %2.", tk.hostName(), tk.myName))
                  : root.t("Not linked yet. Put two tablets on the same Wi-Fi. On one, tap Host a game here. On the other, tap Find games nearby.")
        }
        Text { width: 858; wrapMode: Text.Wrap; visible: tk.note !== ""; text: tk.note; font.family: root.sans; font.pixelSize: root.fs(28); color: root.accent }
        Item { width: 1; height: 12 }
        Btn { width: 858; height: 120; label: root.t("Connect tablets"); size: 38; onClicked: { tk.mode = "connect"; tk.pg = 0 } }
        Btn { width: 858; height: 120; label: root.t("Send a file to a tablet"); size: 38; onClicked: { tk.mode = "cats" } }
        Btn { width: 858; height: 120; label: root.t("Scoreboard & turn timer"); size: 38; onClicked: { tk.mode = "scores" } }
        Btn { width: 858; height: 120; label: root.t("Presenter mode (slides)"); size: 38; onClicked: tk.openPresenter() }
        Btn { width: 858; height: 100; visible: lan.connected; dim: true; label: root.t("Disconnect"); size: 32; onClicked: tk.leave() }
    }

    // connect
    Column {
        visible: tk.mode === "connect"
        x: 0; y: 250; width: 858; spacing: 18
        Text {
            width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30)
            text: lan.connected ? (lan.isHost ? root.t("Hosting here. Waiting for other tablets to join. Joined: %1.",
                                                tk.roster.length > 1 ? tk.others().map(function (o) { return o.name }).join(", ") : root.t("nobody yet"))
                                              : root.t("Linked to %1.", tk.hostName()))
                                : root.t("Pick one tablet to host. The others tap Find games nearby, then tap the game.")
        }
        Text { width: 858; wrapMode: Text.Wrap; visible: tk.note !== ""; text: tk.note; font.family: root.sans; font.pixelSize: root.fs(28); color: root.accent }
        Btn { visible: !lan.connected; width: 858; height: 110; filled: true; label: root.t("Host a game here"); size: 36; onClicked: tk.hostGame() }
        Btn { visible: !lan.connected; width: 858; height: 110; label: root.t("Find games nearby"); size: 36; onClicked: tk.browse() }
        Btn { visible: lan.connected; width: 858; height: 110; dim: lan.isHost === false; label: root.t("Leave the link"); size: 36; onClicked: tk.leave() }
        Text { visible: !lan.connected && lan.peers.length === 0; width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#666"
               text: root.t("No games found yet. Tap Find games nearby, and check that both tablets are on the same Wi-Fi.") }
        Repeater {
            model: lan.connected ? [] : tk.pageOf(lan.peers, 4)
            Btn { width: 858; height: 110; label: modelData.name + "   " + root.t("(%1 of %2)", modelData.players, modelData.max)
                  size: 32; onClicked: tk.join(modelData) }
        }
        Row {
            spacing: 18; visible: !lan.connected && lan.peers.length > 4
            Btn { width: 420; height: 96; label: root.t("‹ Prev"); size: 30; dim: tk.pg === 0; onClicked: if (tk.pg > 0) tk.pg-- }
            Btn { width: 420; height: 96; label: root.t("Next ›"); size: 30; dim: (tk.pg + 1) * 4 >= lan.peers.length; onClicked: if ((tk.pg + 1) * 4 < lan.peers.length) tk.pg++ }
        }
    }

    // send: categories
    Column {
        visible: tk.mode === "cats"
        x: 0; y: 250; width: 858; spacing: 16
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30); text: root.t("What kind of file? It will be saved in the same kind of folder on the other tablet.") }
        Repeater {
            model: TL.CATS
            Btn { width: 858; height: 110; label: root.t(modelData.label); size: 36; onClicked: tk.openCat(modelData) }
        }
    }

    // send: files
    Column {
        visible: tk.mode === "files"
        x: 0; y: 250; width: 858; spacing: 16
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(28)
               text: tk.files.length ? root.t("Tap the file to send.") : root.t("No %1 here yet. Copy files into %2 under %3 (over USB or SSH), or send some from another tablet.", tk.cat ? root.t(tk.cat.label).toLowerCase() : root.t("files"), tk.cat ? tk.cat.rel : "", tf.home) }
        Repeater {
            model: tk.pageOf(tk.files, 5)
            Btn { width: 858; height: 100; label: tk.shortName(modelData); size: 30; onClicked: tk.chooseFile(modelData) }
        }
        Row {
            spacing: 18; visible: tk.files.length > 5
            Btn { width: 420; height: 96; label: root.t("‹ Prev"); size: 30; dim: tk.pg === 0; onClicked: if (tk.pg > 0) tk.pg-- }
            Btn { width: 420; height: 96; label: root.t("Next ›"); size: 30; dim: (tk.pg + 1) * 5 >= tk.files.length; onClicked: if ((tk.pg + 1) * 5 < tk.files.length) tk.pg++ }
        }
    }

    // send: recipient
    Column {
        visible: tk.mode === "to"
        x: 0; y: 250; width: 858; spacing: 16
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30)
               text: tk.others().length ? root.t("Send “%1” to which tablet?", tk.shortName(tk.pick))
                                        : root.t("No other tablets are linked. Go to Connect tablets first.") }
        Repeater {
            model: tk.others()
            Btn { width: 858; height: 110; label: modelData.name; size: 36; onClicked: { tk.recip = modelData; tk.mode = "confirm" } }
        }
    }

    // send: confirm
    Column {
        visible: tk.mode === "confirm"
        x: 0; y: 250; width: 858; spacing: 24
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.serif; font.pixelSize: root.fs(44)
               text: "“" + tk.pick + "”" }
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30)
               text: root.t("Size: %1", TL.formatSize(tk.pickSize)) + "\n" + root.t("To: %1", tk.recip ? tk.recip.name : "") + "\n" + root.t("It is saved on their tablet after they tap Accept.") }
        Text { width: 858; wrapMode: Text.Wrap; visible: TL.sizeWarning(tk.pickSize) !== ""; text: root.t(TL.sizeWarning(tk.pickSize))
               font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; color: root.accent }
        Row {
            spacing: 18
            Btn { width: 420; height: 120; filled: true; label: root.t("Send"); size: 40; onClicked: tk.startSend() }
            Btn { width: 420; height: 120; label: root.t("Back"); size: 40; onClicked: tk.mode = "to" }
        }
    }

    // send: progress
    Column {
        visible: tk.mode === "sending" && tk.out !== null
        x: 0; y: 250; width: 858; spacing: 24
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(34); text: tk.outText() }
        Rectangle {
            visible: tk.out !== null && tk.out.state === "sending"
            width: 858; height: 60; border.width: 3; border.color: "black"; color: "white"
            Rectangle { x: 0; y: 0; height: parent.height; width: parent.width * tk.outPct() / 100; color: root.green }
        }
        Btn {
            visible: tk.out !== null && (tk.out.state === "waiting" || tk.out.state === "sending")
            width: 420; height: 120; label: root.t("Cancel"); size: 40; onClicked: tk.cancelOut()
        }
        Btn {
            visible: tk.out !== null && !(tk.out.state === "waiting" || tk.out.state === "sending")
            width: 420; height: 120; filled: true; label: root.t("Done"); size: 40
            onClicked: { tk.out = null; tk.goMenu() }
        }
    }

    // scoreboard
    Item {
        visible: tk.mode === "scores" && tk.board === null
        x: 0; y: 250; width: 858; height: 1200
        Text { id: intro; width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30)
               text: root.t("Start a new game for a board game with turns. Every linked tablet shows the same scores and the same turn timer. Tap a button to change a setting.") }
        Btn { y: 220; width: 858; height: 110; label: root.t("Players: %1", tk.nPlayers) + "  ›"; size: 36; onClicked: tk.nPlayers = tk.nPlayers >= 6 ? 2 : tk.nPlayers + 1 }
        Btn { y: 350; width: 858; height: 110; label: root.t("Turn timer: %1", tk.timerLabel(tk.nTimer)) + "  ›"; size: 36
              onClicked: tk.nTimer = TL.nextTimerChoice(tk.nTimer) }
        Btn { y: 500; width: 858; height: 130; filled: true; label: root.t("Start the game"); size: 44; onClicked: tk.newGame() }
        Text { y: 680; width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#666"
               text: tk.others().length ? root.t("Linked tablets see this board too.") : root.t("Alone on this tablet. Connect tablets to share it.") }
    }
    Item {
        visible: tk.mode === "scores" && tk.board !== null
        x: 0; y: 250; width: 858; height: 1360
        Repeater {
            model: tk.board ? tk.board.players : []
            Rectangle {
                y: index * 160; width: 858; height: 150; border.width: 3; border.color: "black"
                color: tk.board && index === tk.board.turn ? "#d6eedc" : "white"
                Text { x: 24; y: 12; width: 800; elide: Text.ElideRight; text: (tk.board && index === tk.board.turn ? "▶ " : "") + modelData.name
                       font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                Text { x: 330; y: 40; width: 200; horizontalAlignment: Text.AlignHCenter; text: modelData.score
                       font.family: root.serif; font.pixelSize: root.fs(80); font.weight: Font.DemiBold }
                Btn { x: 24; y: 62; width: 200; height: 80; label: "−1"; size: 40; onClicked: tk.boardOp({ op: "score", i: index, d: -1 }) }
                Btn { x: 634; y: 62; width: 200; height: 80; label: "+1"; size: 40; filled: true; onClicked: tk.boardOp({ op: "score", i: index, d: 1 }) }
            }
        }
        Text { y: 975; width: 858; horizontalAlignment: Text.AlignHCenter
               text: tk.board && tk.board.on ? (tk.clockText() === "0:00" ? root.t("TIME'S UP") : tk.clockText()) : root.t("No turn timer")
               font.family: root.serif; font.pixelSize: root.fs(110); font.weight: Font.DemiBold
               color: tk.board && tk.board.on && tk.clockText() === "0:00" ? root.accent : "black" }
        Text { y: 1110; width: 858; horizontalAlignment: Text.AlignHCenter; visible: tk.board !== null
               text: root.t("Turn: %1", tk.board ? tk.board.players[tk.board.turn].name : "")
               font.family: root.sans; font.pixelSize: root.fs(28); color: "#555" }
        Row {
            y: 1160; spacing: 18
            Btn { width: 420; height: 110; filled: true; label: root.t("Next turn"); size: 38; onClicked: tk.boardOp({ op: "next" }) }
            Btn { width: 420; height: 110; visible: tk.board && tk.board.on; label: tk.board && tk.board.running ? root.t("Pause") : root.t("Start timer"); size: 36
                  onClicked: tk.boardOp({ op: tk.board && tk.board.running ? "pause" : "resume" }) }
        }
        Row {
            y: 1290; spacing: 18
            Btn { width: 420; height: 96; label: root.t("Reset scores"); size: 34; onClicked: tk.boardOp({ op: "reset" }) }
            Btn { width: 420; height: 96; label: root.t("New game"); size: 34; onClicked: tk.boardOp({ op: "newGame", names: tk.board.players.map(function (p) { return p.name }), secs: tk.board.secs, on: tk.board.on }) }
        }
    }

    // presenter
    Column {
        visible: tk.mode === "present" && tk.deck === null
        x: 0; y: 250; width: 858; spacing: 22
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(30)
               text: root.t("Shows the pictures in your Slides folder, one at a time, on every linked tablet. The tablet that starts it turns the pages.") }
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: tk.slideCount ? "" : root.t("No slides yet. Copy .png or .jpg files into %1/slides (over USB or SSH), or send them from another tablet with Send a file, choosing Slides.", tf.home) }
        Btn { visible: tk.slideCount > 0; width: 858; height: 120; filled: true; label: root.t("Start with %1 slides", tk.slideCount); size: 38
              onClicked: tk.startDeck() }
        Btn { visible: !tk.slideCount; width: 858; height: 110; label: root.t("Look again"); size: 36; onClicked: tk.openPresenter() }
        Text { width: 858; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               visible: lan.connected; text: root.t("Linked tablets will switch to the slides when you start.") }
    }
    Item {
        visible: tk.mode === "present" && tk.deck !== null
        x: 0; y: 250; width: 858; height: 1330
        Rectangle {
            width: 858; height: 1020; border.width: 3; border.color: "black"; color: "white"
            Image {
                id: slideImg
                anchors.fill: parent; anchors.margins: 8; fillMode: Image.PreserveAspectFit; cache: false; asynchronous: true
                sourceSize.width: 850; sourceSize.height: 1010
                source: tk.deck ? "file://" + tf.home + "/slides/" + encodeURIComponent(tk.deck.names[tk.deck.slide]) : ""
            }
            Text {
                anchors.centerIn: parent; width: 760; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                visible: slideImg.status === Image.Error
                text: tk.deck ? root.t("This slide isn't on this tablet: %1. Send it from the presenter with Send a file (choose Slides).", tk.deck.names[tk.deck.slide]) : ""
                font.family: root.sans; font.pixelSize: root.fs(30)
            }
        }
        Text { y: 1040; width: 858; horizontalAlignment: Text.AlignHCenter
               text: tk.deck ? root.t("Slide %1 of %2", tk.deck.slide + 1, tk.deck.names.length) + "  ·  " + (tk.presenting ? root.t("You are presenting") : root.t("Following the presenter"))
                             : ""
               font.family: root.sans; font.pixelSize: root.fs(28); color: "#555" }
        Row {
            y: 1110; spacing: 18; visible: tk.presenting
            Btn { width: 420; height: 110; label: root.t("‹ Prev"); size: 36; dim: !tk.deck || tk.deck.slide === 0; onClicked: tk.turnSlide(tk.deck.slide - 1) }
            Btn { width: 420; height: 110; filled: true; label: root.t("Next ›"); size: 36; dim: !tk.deck || tk.deck.slide >= tk.deck.names.length - 1
                  onClicked: tk.turnSlide(tk.deck.slide + 1) }
        }
        Btn { y: 1250; width: 858; height: 96; label: tk.presenting ? root.t("Stop presenting") : root.t("Stop following"); size: 34; dim: true; onClicked: tk.stopDeck() }
    }

    // incoming file offer, progress, result: covers the page
    Rectangle {
        visible: tk.inc !== null
        anchors.fill: parent; color: "white"; z: 100
        Column {
            x: 0; y: 300; width: 858; spacing: 30
            Text { width: 858; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(28); color: "#555"
                   text: tk.inc ? (tk.inc.state === "offer" ? root.t("A FILE IS COMING IN") : tk.inc.state === "receiving" ? root.t("RECEIVING") : tk.inc.state === "saved" ? root.t("SAVED") : root.t("NOT SAVED")) : "" }
            Text { width: 858; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(48); font.weight: Font.DemiBold
                   text: tk.inc ? "“" + tk.inc.name + "”" : "" }
            Text { width: 858; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(30)
                   text: tk.inc ? (tk.inc.state === "offer"
                         ? root.t("%1 wants to send you this (%2). It will go to %3 here.", tk.inc.fromName, TL.formatSize(tk.inc.size), tk.catLabel(tk.inc.cat))
                         : tk.inc.state === "receiving" ? root.t("From %1: %2%", tk.inc.fromName, tk.inPct())
                         : tk.inc.state === "saved" ? root.t("Saved to %1 on this tablet.", tk.catLabel(tk.inc.cat))
                         : tk.inc.msg) : "" }
            Item {
                width: 858; height: 50
                visible: tk.inc !== null && tk.inc.state === "receiving"
                Rectangle {
                    x: 79; width: 700; height: 50; border.width: 3; border.color: "black"; color: "white"
                    Rectangle { x: 0; y: 0; height: parent.height; width: parent.width * tk.inPct() / 100; color: root.green }
                }
            }
            Item {
                width: 858; height: 120
                Row {
                    x: 79; spacing: 18
                    Btn { visible: tk.inc !== null && tk.inc.state === "offer"; width: 340; height: 120; filled: true; label: root.t("Accept"); size: 40; onClicked: tk.acceptIn() }
                    Btn { visible: tk.inc !== null && tk.inc.state === "offer"; width: 340; height: 120; label: root.t("No thanks"); size: 40; onClicked: tk.declineIn() }
                    Btn { visible: tk.inc !== null && tk.inc.state === "receiving"; width: 340; height: 120; label: root.t("Cancel"); size: 40
                          onClicked: tk.endIn("cancelled", root.t("You cancelled."), true) }
                    Btn { visible: tk.inc !== null && tk.inc.state !== "offer" && tk.inc.state !== "receiving"; width: 700; height: 120; filled: true; label: root.t("OK"); size: 40
                          onClicked: tk.inc = null }
                }
            }
        }
    }
}
