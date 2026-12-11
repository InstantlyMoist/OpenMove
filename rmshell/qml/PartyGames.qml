import QtQuick
import "PartyGames.js" as PG
// Party games for one tablet passed round the table. Each player taps "I'm <name>, show me" before
// their secret screen appears, and taps "Done" to pass the tablet on. Logic lives in PartyGames.js.
Item {
    id: pg
    property string scr: "menu"          // menu | setup | seat | card | seat-done | peek | reveal | grid | gridkey | tod
    property string pending: ""          // "roles" or "spy": the game waiting for the setup screen
    property string game: ""             // "roles" or "spy": the game being played
    property int nPlayers: 4
    property var names: ["Player 1", "Player 2", "Player 3", "Player 4", "Player 5",
                         "Player 6", "Player 7", "Player 8", "Player 9", "Player 10"]
    property int editing: -1             // player whose name is being typed (-1 none)
    property var deal: []                // roles: role ids per seat; spy: { place, spy }
    property var seen: []                // which seats have looked at their card
    property int cur: -1                 // seat whose card is on screen
    property int peekSeer: -1            // seer's seat during a peek
    property int peekOf: -1              // seat the seer peeks at
    property string peekMsg: ""
    property var gs: null                // word grid state (PartyGames.js)
    property var todUsed: ({ truth: [], dare: [] })
    property string todKind: ""
    property string todText: ""
    readonly property bool kbOpen: editing >= 0

    function saveNames() { sys.writeData("party", JSON.stringify({ names: names, n: nPlayers })) }
    function nameOf(i) { var m = /^Player (\d+)$/.exec(names[i] || ""); return names[i] && !m ? names[i] : root.t("Player %1", m ? m[1] : i + 1) }     // default names show translated
    function setCount(d) { nPlayers = Math.max(3, Math.min(10, nPlayers + d)); saveNames() }
    function editName(i) { kb.text = names[i]; editing = i }
    function commitName() {
        if (editing < 0) return
        var n = names.slice(); n[editing] = kb.text.trim().slice(0, 14) || ("Player " + (editing + 1))
        names = n; editing = -1; saveNames()
    }
    function closeName() { if (editing >= 0) { editing = -1 } }

    // ---- roles and spy: one secret card per player -------------------------------------------
    function startGame() {
        game = pending
        var all = []
        for (var i = 0; i < nPlayers; i++) all.push(false)
        seen = all; cur = -1; peekMsg = ""; peekSeer = -1; peekOf = -1
        deal = game === "roles" ? PG.dealRoles(nPlayers) : PG.dealSpy(nPlayers, PG.PLACES)
        scr = "seat"
    }
    function showCard(i) { cur = i; scr = "card" }
    function cardDone() {
        var s = seen.slice(); s[cur] = true; seen = s; cur = -1
        scr = seen.every(function (x) { return x }) ? "seat-done" : "seat"
    }
    function cardTitle() {
        if (game === "roles") return root.t(PG.ROLES[deal[cur]].title)
        return cur === deal.spy ? root.t("You are the SPY") : deal.place
    }
    function cardText() {
        if (game === "roles") return root.t(PG.ROLES[deal[cur]].text)
        return cur === deal.spy ? root.t("You don't know the place. Listen closely, ask careful questions and work out where everyone is.")
                                : root.t("Everyone except the spy sees this place. Don't say it out loud.")
    }
    function cardColour() { return (game === "roles" && deal[cur] === "shadow") || (game === "spy" && cur === deal.spy) ? root.accent : "black" }
    function pickSeer(i) {
        if (deal[i] !== "seer") { peekMsg = root.t("That is not the Seer. Pass the tablet to the Seer and try again."); return }
        peekSeer = i; peekMsg = ""
    }
    function peekAt(j) {
        if (j === peekSeer) return
        peekOf = j
        peekMsg = deal[j] === "shadow" ? root.t("%1 is a Shadow.", nameOf(j)) : root.t("%1 is part of the crew.", nameOf(j))
    }

    // ---- word grid ----------------------------------------------------------------------------
    function newGrid() { gs = PG.dealGrid(PG.WORDS); scr = "grid" }
    function teamColour(t) { return t === 1 ? root.accent : t === 2 ? root.blue : t === 3 ? "black" : "#e4e4e4" }
    function tapWord(i) { if (gs && !gs.over) gs = PG.guess(gs, i) }

    // ---- truth or dare ------------------------------------------------------------------------
    function draw(kind) {
        var r = PG.drawPrompt(kind, todUsed[kind], Math.random)
        var u = { truth: todUsed.truth, dare: todUsed.dare }
        u[kind] = r.used
        todUsed = u; todKind = kind; todText = r.text
    }

    Component.onCompleted: {
        try {
            var d = JSON.parse(sys.readData("party") || "{}")
            if (d.names && d.names.length === 10) names = d.names
            if (d.n) nPlayers = Math.max(3, Math.min(10, d.n))
        } catch (e) {}
        // screenshot hooks
        if (startPage.indexOf("#grid") >= 0) Qt.callLater(newGrid)
        else if (startPage.indexOf("#roles") >= 0) { pending = "roles"; Qt.callLater(startGame) }
        else if (startPage.indexOf("#spy") >= 0) { pending = "spy"; Qt.callLater(startGame) }
        else if (startPage.indexOf("#tod") >= 0) { scr = "tod"; Qt.callLater(function () { draw("truth") }) }
        else if (startPage.indexOf("#setup") >= 0) { pending = "roles"; scr = "setup" }
    }

    AppHeader {
        id: hd
        title: root.t("Party Games")
        note: pg.scr === "menu" ? "" : pg.scr === "grid" || pg.scr === "gridkey" ? root.t("WORD GRID") : pg.scr === "tod" ? root.t("TRUTH OR DARE")
              : pg.game === "roles" ? root.t("HIDDEN ROLES") : pg.game === "spy" ? root.t("FIND THE SPY") : ""
    }

    // ---- main menu --------------------------------------------------------------------------
    Column {
        id: menu
        visible: pg.scr === "menu"
        anchors.top: hd.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 22; width: 858
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(36)
               text: root.t("Games for a group on one tablet. Pass it round: each person taps their name to see their own secret.") }
        Repeater {
            model: [
                [root.t("Hidden roles"), root.t("Crew and Shadows. Each player sees a card in secret; the Seer may peek."), "roles"],
                [root.t("Find the spy"), root.t("Everyone sees the same place, except the spy. Can the spy blend in?"), "spy"],
                [root.t("Word grid"), root.t("Two teams, 25 words, one secret key for the clue givers."), "grid"],
                [root.t("Truth or dare"), root.t("Family-friendly prompts, drawn one at a time."), "tod"]
            ]
            Rectangle {
                width: 858; height: 168; radius: 14; color: "white"; border.width: 3; border.color: "black"
                Column {
                    anchors.left: parent.left; anchors.leftMargin: 28; anchors.right: parent.right; anchors.rightMargin: 28
                    anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Text { text: modelData[0]; font.family: root.serif; font.pixelSize: root.fs(52); font.weight: Font.DemiBold }
                    Text { width: 800; wrapMode: Text.WordWrap; text: modelData[1]; font.family: root.sans; font.pixelSize: root.fs(26); color: "#333" }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (modelData[2] === "grid") pg.newGrid()
                        else if (modelData[2] === "tod") { pg.scr = "tod"; pg.draw("truth") }
                        else { pg.pending = modelData[2]; pg.scr = "setup"; pg.peekMsg = "" }
                    }
                }
            }
        }
    }

    // ---- setup: who is playing (roles and spy) ----------------------------------------------
    Item {
        id: setup
        visible: pg.scr === "setup"
        anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1400
        Row {
            id: countRow; spacing: 18
            Btn { width: 200; height: 84; size: 30; label: root.t("‹ Fewer"); dim: pg.nPlayers <= 3; onClicked: pg.setCount(-1) }
            Text { width: 300; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                   text: root.t("%1 players", pg.nPlayers); font.family: root.sans; font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
            Btn { width: 200; height: 84; size: 30; label: root.t("More ›"); dim: pg.nPlayers >= 10; onClicked: pg.setCount(1) }
        }
        Text { id: setupHelp; anchors.top: countRow.bottom; anchors.topMargin: 14; width: 858; wrapMode: Text.WordWrap
               font.family: root.sans; font.pixelSize: root.fs(26); color: "#333"
               text: root.t("Tap a name to change it. Everyone's card is kept secret, so keep the tablet with the person whose turn it is.") }
        Column {
            id: setupCol
            anchors.top: setupHelp.bottom; anchors.topMargin: 18; spacing: 8; width: 858
            // keep the row being typed in above the keyboard
            transform: Translate { y: pg.kbOpen ? -Math.max(0, setup.y + setupCol.y + (pg.editing + 1) * 84 - kb.y + 12) : 0 }
            Repeater {
                model: 10
                Rectangle {
                    readonly property bool on: index < pg.nPlayers
                    visible: on
                    width: 858; height: 76; radius: 12; border.width: 3; border.color: pg.editing === index ? root.blue : "black"
                    color: on ? "white" : "#eee"
                    Text { anchors.verticalCenter: parent.verticalCenter; x: 26; width: parent.width - 52; elide: Text.ElideRight
                           text: (index + 1) + "   " + (pg.editing === index ? kb.text + "\u258F" : pg.nameOf(index))
                           font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; onClicked: pg.editName(index) }
                }
            }
        }
        Btn {
            anchors.top: parent.top; anchors.topMargin: 1030; anchors.horizontalCenter: parent.horizontalCenter
            width: 858; height: 110; label: root.t("Deal the cards"); filled: true; visible: !pg.kbOpen
            onClicked: pg.startGame()
        }
        Btn { anchors.top: parent.top; anchors.topMargin: 1155; anchors.horizontalCenter: parent.horizontalCenter
              width: 420; height: 84; label: root.t("‹ Menu"); visible: !pg.kbOpen; onClicked: pg.scr = "menu" }
    }
    Keyboard {
        id: kb
        visible: pg.kbOpen
        anchors.bottom: parent.bottom
        onEnter: pg.commitName()
        onHide: pg.closeName()
    }

    // ---- pass-the-tablet: the seat list -------------------------------------------------------
    Column {
        id: seatList
        visible: pg.scr === "seat"
        anchors.top: hd.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; spacing: 14
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: root.t("Pass the tablet. Each player taps their own name, looks at the screen alone, then taps Done.") }
        Repeater {
            model: pg.nPlayers
            Rectangle {
                readonly property bool done: pg.seen.length > index && pg.seen[index]
                width: 858; height: 96; radius: 14; border.width: 3; border.color: done ? "#bbb" : "black"
                color: done ? "#f2f2f2" : "white"
                Text { anchors.centerIn: parent; width: parent.width - 52; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                       text: done ? root.t("%1 has looked", pg.nameOf(index)) : root.t("I'm %1, show me", pg.nameOf(index))
                       font.family: root.sans; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; color: done ? "#666" : "black" }
                MouseArea { anchors.fill: parent; enabled: !done; onClicked: pg.showCard(index) }
            }
        }
    }
    Btn { visible: pg.scr === "seat"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
          width: 420; height: 84; label: root.t("‹ Menu"); onClicked: pg.scr = "menu" }

    // ---- one secret card -----------------------------------------------------------------------
    Rectangle {
        visible: pg.scr === "card"
        anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1260; radius: 18; border.width: 4; border.color: "black"
        color: "white"
        Text { id: forWho; anchors.top: parent.top; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
               font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
               text: pg.cur >= 0 ? root.t("%1, only you should see this", pg.nameOf(pg.cur)) : "" }
        Text { id: cardTitleText; anchors.top: forWho.bottom; anchors.topMargin: 60; width: 800; horizontalAlignment: Text.AlignHCenter
               wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(120); font.weight: Font.DemiBold
               color: pg.cur >= 0 ? pg.cardColour() : "black"; text: pg.cur >= 0 ? pg.cardTitle() : "" }
        Text { anchors.top: cardTitleText.bottom; anchors.topMargin: 60; anchors.horizontalCenter: parent.horizontalCenter
               width: 760; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
               font.family: root.serif; font.pixelSize: root.fs(42); lineHeight: 1.2; lineHeightMode: Text.ProportionalHeight
               text: pg.cur >= 0 ? pg.cardText() : "" }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
              width: 620; height: 110; filled: true; label: root.t("Done, pass it on"); onClicked: pg.cardDone() }
    }

    // ---- after everyone has looked ------------------------------------------------------------
    Column {
        id: seatDone
        visible: pg.scr === "seat-done"
        anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; spacing: 30
        Text { width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(60); font.weight: Font.DemiBold
               text: pg.game === "roles" ? root.t("Everyone has seen a card.") : root.t("Everyone has seen their card.") }
        Text { width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(34)
               text: pg.game === "roles" ? root.t("Talk it over and decide who the Shadows are. The Seer can peek at one player's card now.")
                                         : root.t("Now talk round the table. Ask about the place, but not too directly, so the spy can't work it out. When you're ready, vote on who the spy is.") }
        Btn { width: 620; height: 100; label: root.t("Seer: peek at a card"); visible: pg.game === "roles" && pg.deal.indexOf("seer") >= 0
              anchors.horizontalCenter: parent.horizontalCenter; onClicked: { pg.peekSeer = -1; pg.peekOf = -1; pg.peekMsg = ""; pg.scr = "peek" } }
        Btn { width: 620; height: 100; label: root.t("Show the place"); visible: pg.game === "spy"; anchors.horizontalCenter: parent.horizontalCenter
              onClicked: pg.scr = "reveal" }
        Btn { width: 620; height: 100; label: root.t("New round"); filled: true; anchors.horizontalCenter: parent.horizontalCenter; onClicked: pg.startGame() }
        Btn { width: 420; height: 84; label: root.t("‹ Menu"); anchors.horizontalCenter: parent.horizontalCenter; onClicked: pg.scr = "menu" }
    }

    // ---- seer peek ----------------------------------------------------------------------------
    Column {
        id: peek
        visible: pg.scr === "peek"
        anchors.top: hd.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; spacing: 12
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: pg.peekSeer < 0 ? root.t("Seer: tap your own name.") : pg.peekOf < 0 ? root.t("Seer: tap the player whose card you want to see.") : "" }
        Repeater {
            model: pg.nPlayers
            Rectangle {
                width: 858; height: 84; radius: 12; border.width: 3; border.color: "black"
                visible: pg.peekSeer < 0 || (pg.peekOf < 0 && index !== pg.peekSeer)
                Text { anchors.centerIn: parent; width: parent.width - 52; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: pg.nameOf(index); font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                MouseArea { anchors.fill: parent; onClicked: pg.peekSeer < 0 ? pg.pickSeer(index) : pg.peekAt(index) }
            }
        }
        Text { width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(56)
               font.weight: Font.DemiBold; color: root.accent; visible: pg.peekMsg !== ""; text: pg.peekMsg }
        Btn { width: 420; height: 90; label: root.t("Done"); filled: true; anchors.horizontalCenter: parent.horizontalCenter
              onClicked: { pg.peekSeer = -1; pg.peekOf = -1; pg.peekMsg = ""; pg.scr = "seat-done" } }
    }

    // ---- spy: the place, shown to everyone ----------------------------------------------------
    Column {
        visible: pg.scr === "reveal"
        anchors.top: hd.bottom; anchors.topMargin: 200; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; spacing: 40
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(34); text: root.t("The place was") }
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(110); font.weight: Font.DemiBold
               color: root.accent; text: pg.deal.place || "" }
        Btn { width: 420; height: 90; label: root.t("Back"); anchors.horizontalCenter: parent.horizontalCenter; onClicked: pg.scr = "seat-done" }
    }

    // ---- word grid ----------------------------------------------------------------------------
    Column {
        id: gridCol
        visible: pg.scr === "grid" && pg.gs !== null
        anchors.top: hd.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 858; spacing: 12
        Row {
            spacing: 0; anchors.horizontalCenter: parent.horizontalCenter
            Repeater { model: [1, 2]
                Column { width: 429
                    Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; font.letterSpacing: 3
                           color: pg.teamColour(modelData); text: modelData === 1 ? root.t("RED · %1 LEFT", pg.gs ? PG.wordsLeft(pg.gs, modelData) : 0) : root.t("BLUE · %1 LEFT", pg.gs ? PG.wordsLeft(pg.gs, modelData) : 0) }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                           color: pg.gs && pg.gs.turn === modelData && !pg.gs.over ? pg.teamColour(modelData) : "#777"
                           text: pg.gs && pg.gs.turn === modelData && !pg.gs.over ? root.t("Guessing") : root.t("Waiting") }
                }
            }
        }
        Text { width: 858; height: 96; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.DemiBold
               text: pg.gs ? (pg.gs.over ? root.t(pg.gs.msg) : (root.t(pg.gs.msg) || (pg.gs.turn === 1 ? root.t("Red team: tap a word that you think is theirs.") : root.t("Blue team: tap a word that you think is theirs.")))) : "" }
        Grid {
            columns: 5; spacing: 6; anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: 25
                Rectangle {
                    readonly property var c: pg.gs ? pg.gs.cells[index] : null
                    readonly property bool open: pg.gs ? pg.gs.revealed.indexOf(index) >= 0 : false
                    width: 164; height: 128; radius: 10; border.width: 3; border.color: "black"
                    color: open ? pg.teamColour(c.team) : "white"
                    Text { anchors.centerIn: parent; width: 156; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                           font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
                           color: open && (c.team === 1 || c.team === 2 || c.team === 3) ? "white" : "black"
                           text: c ? c.word : "" }
                    MouseArea { anchors.fill: parent; onClicked: pg.tapWord(index) }
                }
            }
        }
        Text { width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"
               text: root.t("Tap a word to guess it. Everyone sees the colour once it is tapped.") }
    }
    Row {
        visible: pg.scr === "grid"
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
        Btn { width: 200; height: 84; size: 26; label: root.t("‹ Menu"); onClicked: pg.scr = "menu" }
        Btn { width: 200; height: 84; size: 26; label: root.t("Clue key"); onClicked: pg.scr = "gridkey" }
        Btn { width: 200; height: 84; size: 26; label: root.t("Pass turn"); dim: !pg.gs || pg.gs.over; onClicked: if (pg.gs && !pg.gs.over) pg.gs = PG.endTurn(pg.gs) }
        Btn { width: 200; height: 84; size: 26; label: root.t("New grid"); filled: pg.gs && pg.gs.over; onClicked: pg.newGrid() }
    }

    // The key: only the clue givers look at this screen.
    Column {
        visible: pg.scr === "gridkey" && pg.gs !== null
        anchors.top: hd.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 858; spacing: 12
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: root.t("Clue givers only. Hide this before guessing.") }
        Grid {
            columns: 5; spacing: 6; anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: 25
                Rectangle {
                    readonly property var c: pg.gs ? pg.gs.cells[index] : null
                    width: 164; height: 128; radius: 10; border.width: 3; border.color: "black"
                    color: c ? pg.teamColour(c.team) : "white"
                    Text { anchors.centerIn: parent; width: 156; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                           font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
                           color: c && (c.team === 1 || c.team === 2 || c.team === 3) ? "white" : "black"
                           text: c ? c.word : "" }
                }
            }
        }
        Text { width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
               text: root.t("Red and Blue each have their own colour. Black is the shadow word: touching it loses. Grey words are neutral.") }
        Btn { width: 620; height: 100; label: root.t("Hide key, back to the board"); filled: true; anchors.horizontalCenter: parent.horizontalCenter
              onClicked: pg.scr = "grid" }
    }

    // ---- truth or dare -----------------------------------------------------------------------
    Column {
        visible: pg.scr === "tod"
        anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 858; spacing: 40
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Bold; font.letterSpacing: 3
               color: pg.todKind === "dare" ? root.accent : root.blue
               text: pg.todKind === "dare" ? root.t("DARE") : pg.todKind === "truth" ? root.t("TRUTH") : "" }
        Rectangle {
            width: 858; height: 620; radius: 18; border.width: 4; border.color: "black"; color: "white"
            Text { anchors.centerIn: parent; width: 780; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                   font.family: root.serif; font.pixelSize: root.fs(58); lineHeight: 1.15; lineHeightMode: Text.ProportionalHeight
                   text: pg.todText || root.t("Pick truth or dare.") }
        }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 24
            Btn { width: 400; height: 110; label: root.t("Truth"); onClicked: pg.draw("truth") }
            Btn { width: 400; height: 110; label: root.t("Dare"); filled: true; onClicked: pg.draw("dare") }
        }
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
               text: root.t("The player on the left answers first. Pass the tablet after each turn.") }
    }
    Btn { visible: pg.scr === "tod"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
          width: 420; height: 84; label: root.t("‹ Menu"); onClicked: pg.scr = "menu" }
}
