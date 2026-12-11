import QtQuick
import Rmshell 1.0
import "Emulator.js" as Emulator
// The shared screen of the NES and Game Gear apps (NES.qml, GameGear.qml set `kind`). The emulator programs
// (rmnes, rmgg) run as child processes through EmuView; the screen is drawn straight to the panel, the buttons below
// are multi-touch. Bluetooth keyboards and controllers work too. Picker first, the game after a tap.
Item {
    id: app
    width: 954; height: 1696
    property string kind: "nes"                       // "nes" or "gg"
    readonly property bool isGG: kind === "gg"
    readonly property string sysName: Emulator.systemLong(kind)
    readonly property bool playing: emu.running
    readonly property var pads: Emulator.padsFor(kind)
    readonly property var freeList: Emulator.freeGames(kind)
    readonly property var pg: Emulator.pageOf(emu.games.length, page, 8)
    readonly property var shown: emu.installed ? emu.games.slice(pg.start, pg.end) : []
    property var held: ({})
    property int page: 0

    // ── input ──
    function sync(points) {
        var now = Emulator.heldFrom(points, pads)
        for (var o in held) if (!now[o]) emu.key(parseInt(o), false)
        for (var n in now) if (!held[n]) emu.key(parseInt(n), true)
        held = now
    }
    // keyboards and controllers only report presses: press, then let go a moment later
    function tapKey(code) { var i = releaseTimer.codes.indexOf(code); if (i >= 0) { emu.key(code, false); releaseTimer.codes.splice(i, 1) }
        emu.key(code, true); releaseTimer.codes.push(code); releaseTimer.restart() }
    Timer { id: releaseTimer; interval: 140; property var codes: []
            onTriggered: { for (var i = 0; i < codes.length; i++) emu.key(codes[i], false); codes = [] } }
    Connections {
        target: keys; enabled: app.playing
        function onKey(name) { var c = Emulator.keyMapFor(app.kind)[name]; if (c !== undefined) app.tapKey(c) }
        function onText(ch) { var c = Emulator.textKeyCode(ch); if (c !== undefined) app.tapKey(c) }
    }
    Component.onDestruction: emu.stop()
    // screenshot/test hook: app:NES#play starts the first game
    Component.onCompleted: if (root.page.indexOf("#play") > 0 && emu.games.length) emu.start(emu.games[0].file)

    // ── the emulator ──
    EmuView {
        id: emu
        folder: app.kind === "nes" ? "nes" : "gg"
        program: app.kind === "nes" ? "rmnes" : "rmgg"
        romExt: app.kind === "nes" ? "nes" : "gg"
        hasSound: app.isGG
        x: (954 - width) / 2; y: 36
        width: app.isGG ? 800 : 768; height: 720          // 160x144 at 5x, 256x240 at 3x
        visible: running
        sound: app.isGG && soundOn && typeof bt !== "undefined" && bt.audio
        property bool soundOn: root.setting(app.kind + ".sound", true)
        mode: root.setting(app.kind + ".mode", 1)
        onFinished: app.held = ({})
    }
    Rectangle { visible: app.playing; x: emu.x - 4; y: 32; width: emu.width + 8; height: 728; color: "transparent"; border.width: 4 }
    Rectangle { visible: app.playing; anchors.fill: parent; color: "white"; z: -1 }
    Row {
        visible: app.playing; x: 40; y: 784; spacing: 10
        Repeater {
            // t: "‹ Games"
            // t: "Save"
            // t: "Load"
            model: [["‹ Games", "quit"], ["Save", "save"], ["Load", "load"], ["mode", "mode"], ["sound", "sound"]]
            Rectangle {
                visible: modelData[1] !== "sound" || (app.isGG && typeof bt !== "undefined" && bt.audio)
                width: 164; height: 80; radius: 14; border.width: 3
                color: modelData[1] === "sound" && emu.soundOn ? "black" : "white"
                Text { anchors.centerIn: parent; font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(26)
                       color: modelData[1] === "sound" && emu.soundOn ? "white" : "black"
                       text: modelData[1] === "mode" ? root.t(Emulator.modeName(emu.mode))
                           : modelData[1] === "sound" ? (emu.soundOn ? root.t("♪ On") : root.t("♪ Off")) : root.t(modelData[0]) }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.touch()
                        if (modelData[1] === "quit") { emu.stop(); app.held = ({}) }
                        else if (modelData[1] === "save") emu.saveState()
                        else if (modelData[1] === "load") emu.loadState()
                        else if (modelData[1] === "mode") { var m = (emu.mode + 1) % 3; root.setSetting(app.kind + ".mode", m); emu.mode = m }
                        else if (modelData[1] === "sound") { emu.soundOn = !emu.soundOn; root.setSetting(app.kind + ".sound", emu.soundOn) }
                    }
                }
            }
        }
    }
    Text { visible: app.playing; x: 40; y: 876; width: 874; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555"
           // emu.message (emuview.cpp):
           // t: "Saved."
           // t: "Nothing saved yet: tap Save first."
           // t: "Couldn't download the games. Check Wi-Fi and try again."
           // t: "Downloading… %1 left"
           text: emu.message !== "" ? root.t(emu.message).toUpperCase() : Emulator.romTitle(emu.rom).toUpperCase() }
    MultiPointTouchArea {
        visible: app.playing; enabled: app.playing
        x: 0; y: 900; width: 954; height: 796
        mouseEnabled: true; minimumTouchPoints: 1; maximumTouchPoints: 5
        touchPoints: [ TouchPoint { id: t1 }, TouchPoint { id: t2 }, TouchPoint { id: t3 }, TouchPoint { id: t4 }, TouchPoint { id: t5 } ]
        onPressed: { root.touch(); app.sync([t1, t2, t3, t4, t5]) }
        onUpdated: app.sync([t1, t2, t3, t4, t5])
        onReleased: app.sync([t1, t2, t3, t4, t5])
        onCanceled: app.sync([])
        Rectangle { x: 194; y: 294; width: 142; height: 142; color: "#ddd" }      // d-pad centre
        Repeater {
            model: app.pads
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
        visible: !app.playing; x: 48; y: 48; width: 858; height: 1600
        AppHeader { id: hd; title: app.isGG ? root.t("Game Gear") : root.t("NES"); note: emu.games.length ? (emu.games.length === 1 ? root.t("1 GAME") : root.t("%1 GAMES", emu.games.length)) : "" }
        Column {
            y: hd.height + 20; width: 858; spacing: 0
            Text { visible: !emu.installed; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#444"
                   text: root.t("The emulator isn't installed. Update OpenMove (Settings › About) to get it.") }
            Repeater {
                model: app.shown
                Item {
                    width: 858; height: 112
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                    Rectangle { x: 0; anchors.verticalCenter: parent.verticalCenter; width: 70; height: 62; radius: 8; border.width: 3
                                color: "white"
                                Text { anchors.centerIn: parent; text: app.isGG ? "GG" : "NES"; font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; color: "black" } }
                    Column {
                        x: 92; anchors.verticalCenter: parent.verticalCenter; width: 640
                        Text { width: parent.width; elide: Text.ElideRight; text: modelData.name; font.family: root.serif; font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
                        Text { text: modelData.saved ? root.t("%1  ·  saved game", app.sysName) : app.sysName; font.family: root.sans; font.pixelSize: root.fs(20); color: "#666" }
                    }
                    Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.t("PLAY ›")
                           font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 2 }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); emu.start(modelData.file) } }
                }
            }
            Row {
                visible: emu.installed && emu.games.length > 8; spacing: 18; topPadding: 20
                Btn { width: 200; height: 72; size: 24; label: root.t("‹ Prev"); dim: app.pg.page === 0; onClicked: if (app.pg.page > 0) app.page = app.pg.page - 1 }
                Text { width: 160; height: 72; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(24)
                       text: (app.pg.page + 1) + " / " + app.pg.pages }
                Btn { width: 200; height: 72; size: 24; label: root.t("Next ›"); dim: app.pg.page >= app.pg.pages - 1
                      onClicked: if (app.pg.page < app.pg.pages - 1) app.page = app.pg.page + 1 }
            }
            Item { width: 1; height: 36 }
            Text { visible: emu.installed && emu.games.length === 0; width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); color: "#777"
                   text: root.t("No games yet.") }
            Item { visible: emu.installed && emu.games.length === 0; width: 1; height: 20 }
            Row {
                visible: emu.installed && app.freeList.length > 0; spacing: 18
                Btn { width: 420; height: 88; size: 28; filled: true; dim: emu.downloading
                      label: emu.downloading ? root.t("Downloading…") : root.t("Get free games"); onClicked: if (!emu.downloading) emu.downloadGames(app.freeList) }
                Btn { width: 220; height: 88; size: 26; label: root.t("Rescan"); onClicked: emu.rescan() }
            }
            Row {
                visible: emu.installed && app.freeList.length === 0; spacing: 18
                Btn { width: 220; height: 88; size: 26; label: root.t("Rescan"); onClicked: emu.rescan() }
            }
            Item { width: 1; height: 18 }
            Text { visible: emu.installed; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"; lineHeight: 1.15
                   text: (emu.message !== "" ? root.t(emu.message) + "\n\n" : "")
                       + (app.freeList.length > 0
                          ? root.t("Free games: %1. Homebrew their authors share freely.", app.freeList.map(function (g) { return g.title + " (" + g.by + ", " + g.licence + ")" }).join(", ")) + "\n\n"
                          : root.t("No free %1 games are listed yet.", app.sysName) + "\n\n")
                       + root.t("Your own games: copy .%1 files to %2 (over USB or SSH), then tap Rescan.", emu.romExt, emu.romFolder) + " "
                       + root.t("Save and Load keep a snapshot at any moment; the game's own saves are kept automatically.") + "\n\n"
                       + root.t("E-ink shows about 5 to 10 pictures a second: slow-paced games (puzzles, card games, text adventures) play best.") }
        }
    }
}
