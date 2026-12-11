import QtQuick
import Rmshell 1.0
// Game Boy: the SameBoy core (rmgb) plays .gb/.gbc games from <home>/gb/roms; the screen is drawn straight to the
// panel by GbView, the buttons below are multi-touch. Bluetooth keyboards and controllers work too (arrows, Enter = Start,
// Space/Backspace... see keyMap). Picker first, the game after a tap.
Item {
    id: gbp
    width: 954; height: 1696
    property var held: ({})
    readonly property bool playing: game.running
    // Game Boy buttons: 0 right, 1 left, 2 up, 3 down, 4 A, 5 B, 6 Select, 7 Start
    readonly property var pads: [
        { x: 40,  y: 140, w: 150, h: 150, keys: [2, 1] },           { x: 190, y: 140, w: 150, h: 150, keys: [2], label: "▲" },
        { x: 340, y: 140, w: 150, h: 150, keys: [2, 0] },           { x: 40,  y: 290, w: 150, h: 150, keys: [1], label: "◀" },
        { x: 340, y: 290, w: 150, h: 150, keys: [0], label: "▶" },  { x: 40,  y: 440, w: 150, h: 150, keys: [3, 1] },
        { x: 190, y: 440, w: 150, h: 150, keys: [3], label: "▼" },  { x: 340, y: 440, w: 150, h: 150, keys: [3, 0] },
        { x: 720, y: 170, w: 200, h: 200, keys: [4], label: "A", round: true },
        { x: 520, y: 310, w: 200, h: 200, keys: [5], label: "B", round: true },
        { x: 250, y: 660, w: 200, h: 90,  keys: [6], label: root.t("SELECT"), small: true },
        { x: 504, y: 660, w: 200, h: 90,  keys: [7], label: root.t("START"), small: true } ]
    function sync(points) {
        var now = {}
        for (var i = 0; i < points.length; i++) {
            var p = points[i]; if (!p.pressed) continue
            for (var j = 0; j < pads.length; j++) { var b = pads[j]
                if (p.x >= b.x && p.x < b.x + b.w && p.y >= b.y && p.y < b.y + b.h) { for (var k = 0; k < b.keys.length; k++) now[b.keys[k]] = true; break } }
        }
        for (var o in held) if (!now[o]) game.key(parseInt(o), false)
        for (var n in now) if (!held[n]) game.key(parseInt(n), true)
        held = now
    }
    // keyboards and controllers only report presses: press, then let go a moment later
    function tapKey(code) { game.key(code, true); releaseTimer.codes.push(code); releaseTimer.restart() }
    Timer { id: releaseTimer; interval: 140; property var codes: []
            onTriggered: { for (var i = 0; i < codes.length; i++) game.key(codes[i], false); codes = [] } }
    readonly property var keyMap: ({ right: 0, left: 1, up: 2, down: 3, next: 4, enter: 7, tab: 6, prev: 5, backspace: 5, pagedown: 4, pageup: 5 })
    Connections {
        target: keys; enabled: gbp.playing
        function onKey(name) { if (gbp.keyMap[name] !== undefined) gbp.tapKey(gbp.keyMap[name]) }
        function onText(ch) { var m = { " ": 4, "x": 4, "z": 5, "a": 4, "b": 5 }; if (m[ch.toLowerCase()] !== undefined) gbp.tapKey(m[ch.toLowerCase()]) }
    }
    Component.onDestruction: game.stop()
    // screenshot/test hook: app:Gameboy#play starts the first game
    Component.onCompleted: if (root.page.indexOf("#play") > 0 && game.games.length) game.start(game.games[0].file)

    // ── the game ──
    Rectangle { visible: gbp.playing; anchors.fill: parent; color: "white" }
    GbView {
        id: game
        x: 77; y: 36; width: 800; height: 720           // 160x144 at 5x
        visible: running
        sound: soundOn && typeof bt !== "undefined" && bt.audio
        property bool soundOn: root.setting("gb.sound", true)
        mode: root.setting("gb.mode", 1)
        onFinished: gbp.held = ({})
    }
    Rectangle { visible: gbp.playing; x: 73; y: 32; width: 808; height: 728; color: "transparent"; border.width: 4 }
    Row {
        visible: gbp.playing; x: 40; y: 784; spacing: 10
        Repeater {
            model: [[root.t("‹ Games"), "quit"], [root.t("Save"), "save"], [root.t("Load"), "load"], ["mode", "mode"], ["sound", "sound"]]
            Rectangle {
                visible: modelData[1] !== "sound" || (typeof bt !== "undefined" && bt.audio)
                width: 164; height: 80; radius: 14; border.width: 3
                color: modelData[1] === "sound" && game.soundOn ? "black" : "white"
                Text { anchors.centerIn: parent; font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(26)
                       color: modelData[1] === "sound" && game.soundOn ? "white" : "black"
                       text: modelData[1] === "mode" ? [root.t("B/W"), root.t("Grey"), root.t("Colour")][game.mode]
                           : modelData[1] === "sound" ? (game.soundOn ? root.t("♪ On") : root.t("♪ Off")) : modelData[0] }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.touch()
                        if (modelData[1] === "quit") { game.stop(); gbp.held = ({}) }
                        else if (modelData[1] === "save") game.saveState()
                        else if (modelData[1] === "load") game.loadState()
                        else if (modelData[1] === "mode") { var m = (game.mode + 1) % 3; root.setSetting("gb.mode", m); game.mode = m }
                        else if (modelData[1] === "sound") { game.soundOn = !game.soundOn; root.setSetting("gb.sound", game.soundOn) }
                    }
                }
            }
        }
    }
    Text { visible: gbp.playing; x: 40; y: 876; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555"
           text: root.t("%1  ·  %2 FPS", game.message !== "" ? root.t(game.message).toUpperCase() : game.rom.replace(/\.(gbc?|GBC?)$/, "").toUpperCase(), game.fps) }
    // messages from GbView (C++):
    // t: "Saved."
    // t: "Nothing saved yet: tap Save first."
    // t: "Couldn't download the games. Check Wi-Fi and try again."
    // t: "Downloading… %1 left"
    MultiPointTouchArea {
        visible: gbp.playing; enabled: gbp.playing
        x: 0; y: 900; width: 954; height: 796
        mouseEnabled: true; minimumTouchPoints: 1; maximumTouchPoints: 5
        touchPoints: [ TouchPoint { id: t1 }, TouchPoint { id: t2 }, TouchPoint { id: t3 }, TouchPoint { id: t4 }, TouchPoint { id: t5 } ]
        onPressed: { root.touch(); gbp.sync([t1, t2, t3, t4, t5]) }
        onUpdated: gbp.sync([t1, t2, t3, t4, t5])
        onReleased: gbp.sync([t1, t2, t3, t4, t5])
        onCanceled: gbp.sync([])
        Rectangle { x: 194; y: 294; width: 142; height: 142; color: "#ddd" }      // d-pad centre
        Repeater {
            model: gbp.pads
            Rectangle {
                visible: modelData.label !== undefined
                x: modelData.x + 6; y: modelData.y + 6; width: modelData.w - 12; height: modelData.h - 12
                radius: modelData.round ? width / 2 : modelData.small ? 40 : 16
                color: modelData.round ? "black" : "white"; border.width: 4
                Text { anchors.centerIn: parent; text: modelData.label || ""; font.family: modelData.round ? root.serif : root.sans
                       font.weight: Font.Bold; font.pixelSize: root.fs(modelData.round ? 76 : modelData.small ? 24 : 54)
                       font.letterSpacing: modelData.small ? 3 : 0; color: modelData.round ? "white" : "black" }
            }
        }
    }

    // ── picker ──
    Item {
        visible: !gbp.playing; x: 48; y: 48; width: 858; height: 1600
        AppHeader { id: hd; title: root.t("Game Boy"); note: game.games.length ? (game.games.length === 1 ? root.t("1 GAME") : root.t("%1 GAMES", game.games.length)) : "" }
        Column {
            y: hd.height + 20; width: 858; spacing: 0
            Text { visible: !game.installed; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#444"
                   text: root.t("The emulator isn't installed. Update OpenMove (Settings › Data & about) to get it.") }
            Repeater {
                model: game.installed ? game.games.slice(gbp.page * 8, gbp.page * 8 + 8) : []
                Item {
                    width: 858; height: 112
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                    Rectangle { x: 0; anchors.verticalCenter: parent.verticalCenter; width: 70; height: 62; radius: 8; border.width: 3
                                color: modelData.color ? "black" : "white"
                                Text { anchors.centerIn: parent; text: modelData.color ? "GBC" : "GB"; font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold
                                       color: modelData.color ? "white" : "black" } }
                    Column {
                        x: 92; anchors.verticalCenter: parent.verticalCenter; width: 640
                        Text { width: parent.width; elide: Text.ElideRight; text: modelData.name; font.family: root.serif; font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
                        Text { text: modelData.saved ? root.t("%1  ·  saved game", modelData.color ? root.t("Game Boy Color") : root.t("Game Boy")) : (modelData.color ? root.t("Game Boy Color") : root.t("Game Boy")); font.family: root.sans; font.pixelSize: root.fs(20); color: "#666" }
                    }
                    Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.t("PLAY ›")
                           font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 2 }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); game.start(modelData.file) } }
                }
            }
            Row {
                visible: game.games.length > 8; spacing: 18; topPadding: 20
                Btn { width: 200; height: 72; size: 24; label: root.t("‹ Prev"); dim: gbp.page === 0; onClicked: if (gbp.page > 0) gbp.page-- }
                Text { width: 160; height: 72; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(24)
                       text: (gbp.page + 1) + " / " + Math.ceil(game.games.length / 8) }
                Btn { width: 200; height: 72; size: 24; label: root.t("Next ›"); dim: (gbp.page + 1) * 8 >= game.games.length
                      onClicked: if ((gbp.page + 1) * 8 < game.games.length) gbp.page++ }
            }
            Item { width: 1; height: 36 }
            Text { visible: game.installed && game.games.length === 0; width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); color: "#777"
                   text: root.t("No games yet.") }
            Item { visible: game.installed && game.games.length === 0; width: 1; height: 20 }
            Row {
                visible: game.installed; spacing: 18
                Btn { width: 420; height: 88; size: 28; filled: true; dim: game.downloading
                      label: game.downloading ? root.t("Downloading…") : root.t("Get free games"); onClicked: if (!game.downloading) game.downloadFreeGames() }
                Btn { width: 220; height: 88; size: 26; label: root.t("Rescan"); onClicked: game.rescan() }
            }
            Item { width: 1; height: 18 }
            Text { visible: game.installed; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"; lineHeight: 1.15
                   text: (game.message !== "" ? root.t(game.message) + "\n\n" : "")
                       + root.t("Free games: Libbet and the Magic Floor (puzzle) and µCity (city builder), homebrew their authors share freely.") + "\n\n"
                       + root.t("Your own games: copy .gb or .gbc files to %1 (over USB or SSH), then tap Rescan.", game.romFolder) + " "
                       + root.t("The game's own saves are kept automatically; Save and Load keep a snapshot at any moment.") + "\n\n"
                       + root.t("E-ink shows about 5 to 10 pictures a second: slow-paced games (puzzles, RPGs, card games) play best.") }
        }
    }
    property int page: 0
    Connections { target: game; function onGamesChanged() { gbp.page = Math.max(0, Math.min(gbp.page, Math.ceil(game.games.length / 8) - 1)) } }
}
