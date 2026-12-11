import QtQuick
import Rmshell 1.0
import "TextAdventures.js" as TA
// Text adventures: classic Z-machine story files (.z3 .z5 .z8) run by dfrotz (Frotz, GPL-2.0-or-later).
// Files: <home>/if/dfrotz (the interpreter), <home>/if/games (story files), <home>/if/saves/<game>/ (saves).
Item {
    id: ta
    anchors.fill: parent
    readonly property string home: "/home/root/rmshell"
    readonly property string gamesDir: home + "/if/games"
    readonly property string interp: home + "/if/dfrotz"
    LineProcess { id: fs }                // file helpers: exists, listDir, removePath
    property string mode: "list"          // list | play
    property var games: []                // { id, file, title, author, resume }
    property int gpage: 0
    property string msg: ""               // one line of feedback on the list screen
    property var cur: null                // the game being played
    property var lines: []                // committed transcript lines (story text and our notes)
    property string raw: ""               // text of the unfinished line, as it came from dfrotz
    property string saving: ""            // "" | "save" | "auto"  (a save is in progress)
    property bool follow: true            // show the newest page
    property int backPage: 0             // page shown when not following
    property bool ended: false
    property var dlQueue: []
    property string dlName: ""

    readonly property var disp: TA.displayLines(lines, TA.cleanPartial(raw))
    readonly property int perPage: Math.max(6, Math.floor(transcript.height / 40))
    readonly property int curPage: follow ? TA.lastPage(disp, perPage) : Math.min(backPage, TA.lastPage(disp, perPage))
    readonly property string pageText: TA.pageOf(disp, curPage, perPage).join("\n")
    readonly property var freeMissing: TA.missingFreeGames(gamesFiles())
    readonly property int gcount: Math.max(1, Math.ceil(games.length / 4))
    readonly property var gshown: games.slice(gpage * 4, gpage * 4 + 4)

    // The quick buttons. Names starting with @ are actions, the rest are typed as commands.
    readonly property var quick: [[root.t("Look"), "look"], [root.t("Inventory"), "inventory"], [root.t("Wait"), "wait"], [root.t("Again"), "again"],
        [root.t("North"), "north"], [root.t("South"), "south"], [root.t("East"), "east"], [root.t("West"), "west"],
        [root.t("Up"), "up"], [root.t("Down"), "down"], [root.t("Save"), "@save"], [root.t("Restore"), "@restore"]]

    function gamesFiles() { return games.map(function (g) { return g.file }) }

    function refresh() {
        var files = fs.listDir(gamesDir, ["*.z3", "*.z5", "*.z8", "*.Z3", "*.Z5", "*.Z8"])
        var list = TA.gamesFrom(files)
        for (var i = 0; i < list.length; i++) list[i].resume = fs.exists(TA.savesFolder(home, list[i].id) + "/" + TA.autosaveName())
        games = list
        if (gpage >= gcount) gpage = gcount - 1
    }

    function loadTranscript(id) {
        try { var a = JSON.parse(sys.readData("textadv_" + id) || "[]"); return Array.isArray(a) ? a : [] } catch (e) { return [] }
    }
    function saveTranscript() {
        if (cur) sys.writeData("textadv_" + cur.id, JSON.stringify(TA.trimTranscript(lines, 300)))
    }

    function note(t) { lines = TA.trimTranscript(lines.concat([t]), 400) }
    // unfinished line: keep it as a line of its own (it is usually the prompt, which is dropped when empty)
    function commitRaw() { var p = TA.cleanPartial(raw); raw = ""; if (p !== "") note(p) }

    // Start dfrotz for a game. restore: "" (from the start), or the save file name in the game's folder.
    function startGame(g, restore, fresh, label) {
        if (!fs.exists(interp)) { msg = root.t("The story interpreter is missing on this tablet."); return }
        var same = cur !== null && cur.id === g.id
        cur = g; ended = false; saving = ""; raw = ""; kb.text = ""; follow = true; mode = "play"; pendingLeave = false
        if (fresh) lines = []
        else if (!same) lines = loadTranscript(g.id)
        var folder = TA.savesFolder(home, g.id)
        var args = TA.dfrotzArgs(gamesDir + "/" + g.file, folder, restore ? folder + "/" + restore : "")
        // make the save folder, go into it (dfrotz writes saves to the current folder), then run dfrotz
        var ok = proc.start("/bin/sh", ["-c", "mkdir -p \"$0\" && cd \"$0\" && exec \"$@\"", folder, interp].concat(args), "")
        if (!ok) { mode = "list"; msg = root.t("Could not start the game."); return }
        note(label || (fresh ? "[" + g.title + "]" : root.t("[Continued]")))
        saveTranscript()
    }
    function playGame(g) { if (g.resume) startGame(g, TA.autosaveName(), false, root.t("[Picked up where you left off]")); else startGame(g, "", true) }
    function newGame(g) {
        fs.removePath(TA.savesFolder(home, g.id) + "/" + TA.autosaveName())
        startGame(g, "", true)
    }

    // Save the game in a slot, or the automatic save used when you leave
    function doSave(kind) {
        if (!proc.running || saving !== "") return
        saving = kind; raw = ""
        proc.write("save")
        leaveTimer.restart()
    }
    function finishSave(ok) {
        note(ok ? root.t("[Game saved]") : root.t("[Could not save the game]"))
        saving = ""
        if (leaveTimer.running) leaveTimer.stop()
        if (pendingLeave) finishLeave()
    }
    property bool pendingLeave: false
    function leave() {
        if (!proc.running) { finishLeave(); return }
        pendingLeave = true
        if (saving === "") doSave("auto")
        else leaveTimer.restart()
    }
    function finishLeave() {
        pendingLeave = false
        if (leaveTimer.running) leaveTimer.stop()
        proc.stop()
        saveTranscript()
        mode = "list"; saving = ""; raw = ""; kb.text = ""
        refresh()
    }
    function restoreSave() {
        if (!cur) return
        var f = TA.savesFolder(home, cur.id) + "/" + TA.savefileName()
        if (!fs.exists(f)) { note(root.t("[No saved game to restore yet]")); return }
        startGame(cur, TA.savefileName(), false, root.t("[Restored your saved game]"))
    }

    function send(text) {
        if (mode !== "play" || !proc.running) return
        commitRaw()
        note("> " + text)
        proc.write(text)
        follow = true
        saveTranscript()
    }
    function quickTap(cmd) {
        if (cmd === "@save") { doSave("save"); return }
        if (cmd === "@restore") { restoreSave(); return }
        send(cmd)
    }

    // Output from dfrotz
    function gotPartial(t) {
        raw += t
        if (TA.isOverwritePrompt(raw)) { proc.write("y"); raw = ""; return }
        if (TA.isSavePrompt(raw)) { proc.write(saving === "auto" ? TA.autosaveName() : TA.savefileName()); raw = "" }
    }
    function gotLine(t) {
        var full = raw + t
        raw = ""
        if (saving !== "" && TA.isSaveResult(full)) { finishSave(TA.saveSucceeded(full)); return }
        var c = TA.stripStatus(full)
        if (c === "" && full !== "") return          // a status bar line
        note(c)
    }
    function gameEnded(code) {
        if (mode !== "play") return
        commitRaw()
        ended = true
        note(root.t("[The game has ended. Tap Games to choose another one.]"))
        saveTranscript()
        if (pendingLeave) finishLeave()
    }

    // Free games: downloaded one by one from the IF Archive, checked with SHA-256
    function startDownloads() {
        if (freeMissing.length === 0) return
        dlQueue = freeMissing.slice()
        nextDownload()
    }
    function nextDownload() {
        if (dlQueue.length === 0) { msg = root.t("Free games are ready."); refresh(); return }
        var g = dlQueue[0]
        dlName = g.title
        dlr.start(g.url, gamesDir + "/" + g.file, g.sha256)
    }

    Timer { id: leaveTimer; interval: 4000; repeat: false; onTriggered: { if (ta.pendingLeave) ta.finishLeave(); else ta.saving = "" } }

    LineProcess { id: proc
        onLine: (t) => ta.gotLine(t)
        onPartial: (t) => ta.gotPartial(t)
        onFinished: (code) => ta.gameEnded(code)
    }
    FileDownload { id: dlr
        onFinished: (ok, text) => {
            if (ok) { ta.dlQueue = ta.dlQueue.slice(1); ta.nextDownload() }
            else { ta.dlQueue = []; ta.msg = root.t("The download failed (%1). Check the Wi-Fi and try again.", text) }
            ta.refresh()
        } }

    Component.onCompleted: refresh()

    // ---------- list screen ----------
    AppHeader { id: hd; visible: ta.mode === "list"; title: root.t("Text Adventures"); note: root.t("INTERACTIVE FICTION") }

    Column {
        visible: ta.mode === "list"
        x: 0; y: 150; width: 858; spacing: 14

        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30)
            text: root.t("Solve puzzles by typing commands such as GO NORTH, TAKE LAMP or OPEN BOX. Your place is saved when you leave a game.") }

        Serif { visible: !fs.exists(ta.interp); width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.accent
            text: root.t("The story interpreter (dfrotz) is not on this tablet yet. It comes with the OpenMove update.") }

        Serif { visible: ta.games.length === 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#555"
            text: root.t("No games yet. Tap Get free games below, or copy your own story files (.z3, .z5 or .z8) to %1 on the tablet.", ta.gamesDir) }

        Repeater {
            model: ta.gshown
            Rectangle {
                readonly property var g: modelData
                width: 858; height: 196; radius: 14; border.width: 3; border.color: "black"; color: "white"
                Serif { x: 24; y: 14; width: 810; elide: Text.ElideRight; font.pixelSize: root.fs(44); font.weight: Font.DemiBold; text: g.title }
                Text { x: 24; y: 70; width: 810; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"
                       text: g.author !== "" ? g.author : g.file }
                Row { x: 24; y: 104; spacing: 16
                    Btn { width: g.resume ? 300 : 400; height: 80; size: 30; filled: true; label: g.resume ? root.t("Continue") : root.t("Play")
                          onClicked: ta.playGame(g) }
                    Btn { visible: g.resume; width: 300; height: 80; size: 30; label: root.t("New game"); onClicked: ta.newGame(g) }
                }
            }
        }

        Row { spacing: 20; visible: ta.games.length > 4
            Btn { width: 260; height: 80; size: 30; label: root.t("‹ Prev"); dim: ta.gpage === 0; onClicked: if (ta.gpage > 0) ta.gpage-- }
            Caps { width: 200; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: (ta.gpage + 1) + " / " + ta.gcount; font.pixelSize: root.fs(24); color: "#555" }
            Btn { width: 260; height: 80; size: 30; label: root.t("Next ›"); dim: ta.gpage >= ta.gcount - 1; onClicked: if (ta.gpage < ta.gcount - 1) ta.gpage++ }
        }

        Rectangle { visible: ta.freeMissing.length > 0; width: 858; height: 1; color: "#bbb" }

        Btn { visible: ta.freeMissing.length > 0 && dlr.running === false; width: 858; height: 96; label: root.t("Get free games"); filled: true
              onClicked: ta.startDownloads() }

        Serif { visible: ta.freeMissing.length > 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#444"
            text: root.t("Free from the IF Archive (ifarchive.org): %1", ta.freeMissing.map(function (g) { return root.t("%1 by %2.", g.title, g.author) + " " + g.licence + "." }).join("  ")) }

        Serif { visible: dlr.running; width: 858; font.pixelSize: root.fs(30)
            text: root.t("Downloading %1…", ta.dlName) + "  " + (dlr.total > 0 ? Math.floor(dlr.received * 100 / dlr.total) + "%" : "") }

        Serif { visible: ta.msg !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.accent; text: ta.msg }
    }

    // ---------- play screen ----------
    Rectangle {
        visible: ta.mode === "play"
        x: 0; y: 0; width: 858; height: 104; color: "white"
        Btn { x: 16; y: 10; width: 240; height: 84; size: 30; label: root.t("‹ Games"); onClicked: ta.leave() }
        Serif { x: 280; y: 22; width: 560; elide: Text.ElideRight; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                text: ta.cur ? ta.cur.title : "" }
    }

    Text {
        id: transcript
        visible: ta.mode === "play"
        x: 0; y: 118; width: 858; height: Math.max(0, navRow.y - 126)
        clip: true
        wrapMode: Text.NoWrap
        font.family: root.serif; font.pixelSize: root.fs(32); lineHeight: 1.25; color: "black"
        text: ta.pageText
    }

    Row {
        id: navRow
        visible: ta.mode === "play"
        anchors.bottom: qgrid.top; anchors.bottomMargin: 8
        width: 858; spacing: 10
        Btn { width: 250; height: 72; size: 28; label: root.t("‹ Earlier"); dim: ta.curPage <= 0
              onClicked: { if (ta.curPage > 0) { ta.backPage = ta.curPage - 1; ta.follow = false } } }
        Caps { width: 338; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               text: root.t("%1 of %2", ta.curPage + 1, TA.lastPage(ta.disp, ta.perPage) + 1); color: "#555" }
        Btn { width: 250; height: 72; size: 28; label: root.t("Later ›"); dim: ta.follow
              onClicked: { if (!ta.follow) { if (ta.curPage + 1 >= TA.lastPage(ta.disp, ta.perPage)) ta.follow = true; else ta.backPage = ta.curPage + 1 } } }
    }

    Grid {
        id: qgrid
        visible: ta.mode === "play"
        anchors.bottom: cmd.top; anchors.bottomMargin: 10
        columns: 4; spacing: 8
        Repeater {
            model: ta.quick
            Btn { width: 207; height: 72; size: 28; label: modelData[0]; dim: ta.ended && modelData[1].charAt(0) !== "@"
                  onClicked: ta.quickTap(modelData[1]) }
        }
    }

    Rectangle {
        id: cmd
        visible: ta.mode === "play"
        anchors.bottom: kb.top; anchors.bottomMargin: 10
        width: 858; height: 84; radius: 14; border.width: 3; border.color: "black"
        Text { x: 20; y: 18; width: 818; elide: Text.ElideLeft; font.family: root.sans; font.pixelSize: root.fs(32)
               text: kb.text.length ? kb.text + "▏" : (ta.ended ? root.t("The game has ended") : root.t("Type a command, then Enter"))
               color: kb.text.length ? "black" : "#999" }
    }

    Keyboard { id: kb
        visible: ta.mode === "play" && !ta.ended
        anchors.bottom: parent.bottom
        onEnter: { var t = kb.text.trim(); kb.text = ""; if (t !== "") ta.send(t); else ta.send("") } }
}
