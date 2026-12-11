import QtQuick
import Rmshell 1.0
import "NearbyLib.js" as NB
import "Cards.js" as C
import "Chess.js" as CH
import "Checkers.js" as CK
import "GoNine.js" as GO
// Play nearby: games between tablets on the same Wi-Fi. One tablet hosts a table, the others join it.
// The host runs the rules (NearbyLib.js) and sends each tablet only what it may see.
Item {
    id: nb
    readonly property var order: ["c4", "sea", "poker", "bj", "chess", "checkers", "go"]
    readonly property string myName: root.setting("games.nearby.name", "Tablet") || "Tablet"
    readonly property var gameUrls: ({ c4: Qt.resolvedUrl("NearbyC4.qml"), sea: Qt.resolvedUrl("NearbySea.qml"),
                                       poker: Qt.resolvedUrl("NearbyPoker.qml"), bj: Qt.resolvedUrl("NearbyBlackjack.qml"),
                                       chess: Qt.resolvedUrl("NearbyBoards.qml"), checkers: Qt.resolvedUrl("NearbyBoards.qml"),
                                       go: Qt.resolvedUrl("NearbyBoards.qml") })
    property string gid: ""
    property string screen: "pick"            // pick | menu | browse | address | lobby | table
    property string role: ""                  // host | client | ""
    property var eng: null                    // host only: the rules engine for the running game
    property var view: null                   // what this tablet sees of the table
    property var players: []                  // lobby list [{id, name}]
    property string note: ""
    property int page: 0
    property bool typing: false
    property string typingFor: ""
    property string addrValue: ""             // the address typed on the join-by-address screen

    LanLink {
        id: lan
        game: "nb-" + nb.gid
        onMessage: (from, d) => nb.onMsg(from, d)
        onJoined: (id, name) => nb.onJoined(id, name)
        onLeft: (id) => nb.onLeft(id)
        onDisconnected: (why) => nb.onDisc(why)
    }

    function info() { return NB.GAMES[gid] || { name: "", blurb: "", min: 2, max: 2 } }
    function seatsNow() {
        var list = [{ id: "host", name: nb.myName }]
        var cl = lan.clients
        for (var i = 0; i < cl.length; i++) list.push({ id: cl[i].id, name: cl[i].name })
        return list
    }
    function need() {
        var f = info()
        return f.min === f.max ? root.t("%1 tablets", f.min) : root.t("%1 to %2 tablets", f.min, f.max)
    }
    function pickGame(g) { lan.stop(); gid = g; role = ""; eng = null; view = null; note = ""; screen = "menu" }
    function backToPick() { lan.stop(); role = ""; eng = null; view = null; note = ""; screen = "pick" }
    function leaveTable() { lan.stop(); role = ""; eng = null; view = null; players = []; note = ""; screen = "menu" }

    function hostTable() {
        lan.info = info().name
        if (!lan.host(nb.myName + "'s table", info().max)) { note = root.t("Couldn't open a table. Check that Wi-Fi is on."); return }
        role = "host"; eng = null; view = null; note = ""; screen = "lobby"
        refresh()
    }
    function startGame() {
        var g = NB.newGame(gid, seatsNow(), { C: C, Chess: CH, Checkers: CK, Go: GO })
        if (!g) { note = root.t("This game needs %1. Wait for more tablets to join.", need()); return }
        eng = g; note = ""; screen = "table"
        refresh()
    }
    // host: send each tablet what it may see (or the lobby before the game starts)
    function refresh() {
        if (role !== "host") return
        if (!eng) { players = seatsNow(); lan.send({ k: "lobby", players: players }); return }
        view = eng.view("host")
        var cl = lan.clients
        for (var i = 0; i < cl.length; i++) lan.sendTo(cl[i].id, { k: "view", v: eng.view(cl[i].id) })
    }
    function joinAt(h, p) {
        lan.join(h, p, nb.myName)
        role = "client"; eng = null; view = null; players = []; note = root.t("Joining…"); screen = "lobby"
    }
    function browse() { lan.browse(); page = 0; note = ""; screen = "browse" }

    // screenshot hook, like the other apps' #hint: app:Nearby#demo-<game> shows a table with a few moves played
    function demo(g) {
        var names = g === "bj" ? ["Dealer", "Bo", "Cy"] : g === "poker" ? ["Ann", "Bo", "Cy", "Dee"] : ["Ann", "Bo"]
        var seats = names.map(function (n, i) { return { id: i === 0 ? "host" : "p" + i, name: n } })
        var e = NB.newGame(g, seats, { C: C, Chess: CH, Checkers: CK, Go: GO })
        if (!e) return
        gid = g
        if (g === "c4") { e.act("host", { type: "drop", col: 3 }); e.act("p1", { type: "drop", col: 2 }); e.act("host", { type: "drop", col: 3 }) }
        if (g === "sea") { e.act("host", { type: "auto" }); e.act("p1", { type: "auto" }); e.act("host", { type: "fire", cell: 44 }); e.act("p1", { type: "fire", cell: 45 }) }
        if (g === "bj") { e.act("p1", { type: "bet", amount: 50 }); e.act("p2", { type: "bet", amount: 100 }); e.act("host", { type: "deal" }) }
        if (g === "chess") { e.act("host", { type: "move", f: 52, t: 36 }); e.act("p1", { type: "move", f: 12, t: 28 }); e.act("host", { type: "move", f: 62, t: 45 }) }
        if (g === "go") { e.act("host", { type: "play", cell: 40 }); e.act("p1", { type: "play", cell: 41 }); e.act("host", { type: "play", cell: 31 }) }
        if (g === "checkers") {
            for (var m = 0; m < 2; m++) for (var s3 = 0; s3 < 2; s3++) {
                var who = seats[s3].id, mv = e.view(who).moves
                if (e.view(who).yourTurn && mv.length) { e.act(who, { type: "move", from: mv[0].from, to: mv[0].to }); break }
            }
        }
        if (g === "poker") {
            e.act("p1", { type: "deal" })
            for (var k = 0; k < 2; k++) for (var s2 = 0; s2 < seats.length; s2++) if (e.view(seats[s2].id).yourTurn) { e.act(seats[s2].id, { type: "call" }); break }
        }
        eng = e; role = "host"; screen = "table"; view = e.view("host")
    }
    Component.onCompleted: { if (root.page.indexOf("#demo-") > 0) demo(root.page.split("#demo-")[1].split("#")[0]) }
    // a table in progress (or waiting in a lobby) must not auto-sleep, or the other tablets lose the game
    onScreenChanged: root.appKeepAwake = screen === "table" || screen === "lobby"
    Component.onDestruction: root.appKeepAwake = false

    // what a tablet does with a move: the host applies it, a client sends it to the host
    function act(a) {
        if (role === "host") {
            if (!eng) return
            note = eng.act("host", a)
            refresh()
        } else if (role === "client") lan.send({ k: "act", a: a })
    }

    function onMsg(from, d) {
        if (!d) return
        if (role === "host") {
            if (d.k === "act" && eng) {
                var err = eng.act(from, d.a)
                if (err) lan.sendTo(from, { k: "err", m: err })
                refresh()
            }
            return
        }
        if (role !== "client") return
        if (d.k === "lobby") players = d.players
        else if (d.k === "view") { view = d.v; screen = "table"; note = "" }
        else if (d.k === "err") note = d.m
    }
    function onJoined(id, name) {
        if (role !== "host") return
        if (eng) { lan.kick(id); note = root.t("%1 tried to join, but the game has started.", name); return }
        refresh()
    }
    function onLeft(id) {
        if (role !== "host") return
        if (eng) eng.leave(id)
        refresh()
    }
    // why the link dropped (LanLink, C++) is shown through root.t(nb.note)
    // t: "The host closed the game."
    // t: "Couldn't connect: %1"
    // t: "That game is full."
    // t: "That's a different game."
    // t: "The host removed you from the game."
    function onDisc(why) {
        role = ""; eng = null; view = null; players = []
        note = why; screen = "menu"
    }

    function editName() { typingFor = "name"; kb.text = nb.myName; typing = true }
    function editAddress() { typingFor = "address"; kb.text = addrValue; typing = true }
    function finishTyping() {
        if (typingFor === "name") root.setSetting("games.nearby.name", kb.text.trim() || "Tablet")
        else addrValue = kb.text.trim()
        typing = false
    }
    function joinByAddress() {
        var a = NB.parseAddress(addrValue)
        if (!a) { note = root.t("Type the address as the host shows it, like 192.168.1.20:41585."); return }
        joinAt(a.host, a.port)
    }

    // a list of nearby tables, four to a page
    readonly property var tables: lan.peers
    readonly property int pages: Math.max(1, Math.ceil(tables.length / 4))
    onPagesChanged: if (page > pages - 1) page = pages - 1

    Loader {
        id: tbl
        active: nb.screen === "table"
        x: 0; y: 130; width: 858; height: 1330
        source: nb.screen === "table" && nb.gid !== "" ? nb.gameUrls[nb.gid] : ""
        onLoaded: { item.v = Qt.binding(function () { return nb.view }) }
    }
    Connections { target: tbl.item; ignoreUnknownSignals: true; function onAct(a) { nb.act(a) } }

    AppHeader {
        id: hd
        title: nb.screen === "pick" ? root.t("Play nearby") : root.t(nb.info().name)
        note: nb.screen === "pick" ? root.t("SAME WI-FI") : (nb.screen === "table" ? (nb.role === "host" ? root.t("HOSTING") : root.t("AT THE TABLE")) : "")
    }

    // ----- pick a game -----
    Column {
        visible: nb.screen === "pick"
        x: 0; y: hd.height + 20; width: 858; spacing: 20
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); text: root.t("Play with people on the same Wi-Fi. Each tablet needs this app open. One tablet hosts a table; the others join it.") }
        Btn { width: 858; height: 96; label: root.t("Your name: %1   (tap to change)", nb.myName); size: 30; onClicked: nb.editName() }
        Repeater {
            model: nb.order
            Rectangle {
                readonly property string key: modelData
                width: 858; height: 132; radius: 14; border.width: 3; border.color: "black"; color: "white"
                Column { anchors.left: parent.left; anchors.leftMargin: 30; anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Serif { text: root.t(NB.GAMES[parent.parent.key].name); font.pixelSize: root.fs(44); font.weight: Font.DemiBold }
                    Text { width: 798; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; text: root.t(NB.GAMES[parent.parent.key].blurb); font.family: root.sans; font.pixelSize: root.fs(26) }
                    Text { text: NB.GAMES[parent.parent.key].min === NB.GAMES[parent.parent.key].max ? root.t("For %1 tablets", NB.GAMES[parent.parent.key].min) : root.t("For %1 to %2 tablets", NB.GAMES[parent.parent.key].min, NB.GAMES[parent.parent.key].max); font.family: root.sans; font.pixelSize: root.fs(20); color: "#777" }
                }
                MouseArea { anchors.fill: parent; onClicked: nb.pickGame(parent.key) }
            }
        }
    }

    // ----- game menu: host or join -----
    Column {
        visible: nb.screen === "menu"
        x: 0; y: hd.height + 20; width: 858; spacing: 20
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); text: root.t(nb.info().blurb) }
        Btn { width: 858; height: 110; filled: true; size: 36; label: root.t("Host a table"); onClicked: nb.hostTable() }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"; text: root.t("Opens a table for %1. Others on the same Wi-Fi will see it in their list.", nb.need()) }
        Btn { width: 858; height: 110; size: 36; label: root.t("Join a table nearby"); onClicked: nb.browse() }
        Btn { width: 858; height: 110; size: 36; label: root.t("Join by address"); onClicked: { nb.addrValue = ""; nb.screen = "address" } }
        Serif { width: 858; wrapMode: Text.WordWrap; visible: nb.note !== ""; color: root.accent; font.pixelSize: root.fs(32); text: root.t(nb.note) }
        Btn { width: 300; height: 96; label: root.t("‹ Games"); onClicked: nb.backToPick() }
    }

    // ----- join: list of tables found on the network -----
    Column {
        visible: nb.screen === "browse"
        x: 0; y: hd.height + 20; width: 858; spacing: 18
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); text: nb.tables.length ? root.t("Tables nearby") : root.t("No tables yet") }
        Text {
            width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28)
            text: nb.tables.length ? root.t("Tap a table to join it. Page %1 of %2.", nb.page + 1, nb.pages)
                                   : root.t("Ask the host to open a table on the same Wi-Fi, then tap Refresh.")
        }
        Repeater {
            model: nb.tables.slice(nb.page * 4, nb.page * 4 + 4)
            Rectangle {
                readonly property var p: modelData
                width: 858; height: 128; radius: 14; border.width: 3; border.color: "black"; color: "white"
                Column { anchors.left: parent.left; anchors.leftMargin: 28; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Serif { text: parent.parent.p.name; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                    Text { font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"; text: root.t("%1 of %2 seats taken", parent.parent.p.players, parent.parent.p.max) }
                }
                Text { anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter; text: root.t("Join ›"); font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                MouseArea { anchors.fill: parent; onClicked: nb.joinAt(parent.p.host, parent.p.port) }
            }
        }
        Row { spacing: 18
            Btn { width: 260; height: 96; label: root.t("‹ Prev"); dim: nb.page === 0; onClicked: if (nb.page > 0) nb.page-- }
            Btn { width: 260; height: 96; label: root.t("Next ›"); dim: nb.page >= nb.pages - 1; onClicked: if (nb.page < nb.pages - 1) nb.page++ }
            Btn { width: 260; height: 96; label: root.t("Refresh"); onClicked: { lan.browse(); nb.page = 0 } }
        }
        Btn { width: 300; height: 96; label: root.t("‹ Back"); onClicked: { lan.stop(); nb.screen = "menu" } }
    }

    // ----- join by address -----
    Column {
        visible: nb.screen === "address"
        x: 0; y: hd.height + 20; width: 858; spacing: 18
        Serif { width: 858; font.pixelSize: root.fs(40); text: root.t("Join by address") }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); text: root.t("The host sees its address on the lobby screen. Type it here.") }
        Rectangle {
            width: 858; height: 110; radius: 14; border.width: 3; border.color: "black"
            Text { text: nb.addrValue || root.t("Tap to type the address"); anchors.left: parent.left; anchors.leftMargin: 24; anchors.verticalCenter: parent.verticalCenter
                   font.family: root.sans; font.pixelSize: root.fs(40); color: nb.addrValue ? "black" : "#999" }
            MouseArea { anchors.fill: parent; onClicked: nb.editAddress() }
        }
        Serif { width: 858; wrapMode: Text.WordWrap; visible: nb.note !== ""; color: root.accent; font.pixelSize: root.fs(32); text: root.t(nb.note) }
        Row { spacing: 18
            Btn { width: 400; height: 110; filled: true; label: root.t("Join"); onClicked: nb.joinByAddress() }
            Btn { width: 300; height: 110; label: root.t("‹ Back"); onClicked: nb.screen = "menu" }
        }
    }

    // ----- lobby: who is at the table -----
    Column {
        visible: nb.screen === "lobby"
        x: 0; y: hd.height + 20; width: 858; spacing: 18
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); text: nb.role === "host" ? root.t("Your table") : root.t("Waiting for the host") }
        Text {
            width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28)
            text: nb.role === "host"
                  ? root.t("Others on this Wi-Fi tap Join a table nearby. Or they type this address: %1. Needs %2.", (lan.ownAddress() || "?") + ":" + lan.port, nb.need())
                  : root.t("The host starts the game when everyone is here. Players at the table:")
        }
        Repeater {
            model: nb.players
            Rectangle {
                readonly property var p: modelData
                width: 858; height: 84; radius: 12; border.width: 2; border.color: "#777"; color: "white"
                Serif { anchors.left: parent.left; anchors.leftMargin: 26; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(36)
                        text: (index + 1) + ".  " + (parent.p.id === "host" ? root.t("%1  (host)", parent.p.name) : parent.p.name) }
            }
        }
        Serif { width: 858; wrapMode: Text.WordWrap; visible: nb.note !== ""; color: root.accent; font.pixelSize: root.fs(32); text: root.t(nb.note) }
        Btn {
            width: 858; height: 120; filled: true; size: 40; visible: nb.role === "host"
            dim: nb.players.length < nb.info().min || nb.players.length > nb.info().max
            label: root.t("Start the game")
            onClicked: nb.startGame()
        }
        Btn { width: 300; height: 96; label: root.t("‹ Leave"); onClicked: nb.leaveTable() }
    }

    // ----- playing: the game view is loaded into tbl; this row is the way out -----
    Serif {
        visible: nb.screen === "table" && !nb.view
        x: 0; y: 300; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(40); text: root.t("Setting up the table…")
    }
    Serif { visible: nb.screen === "table" && nb.note !== ""; x: 320; y: 1490; width: 538; height: 96; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignLeft; wrapMode: Text.WordWrap; color: root.accent; font.pixelSize: root.fs(30); text: root.t(nb.note) }
    Btn { visible: nb.screen === "table"; x: 0; y: 1490; width: 300; height: 96; label: root.t("‹ Leave"); onClicked: nb.leaveTable() }

    Keyboard {
        id: kb
        visible: nb.typing
        anchors.bottom: parent.bottom
        onEnter: nb.finishTyping()
        onHide: nb.typing = false
    }
}
