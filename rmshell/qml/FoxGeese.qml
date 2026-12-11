import QtQuick
import "FoxGeese.js" as F
Item {
    id: fg
    readonly property real pitch: 858 / 7
    property var s: F.start()
    property bool foxTurn: false          // geese move first
    property bool meFox: false
    property int sel: -1
    property int result: 0                // 0 playing, 1 geese win, 2 fox win
    property int level: 2
    property var last: [-1, -1]
    property var hist: []
    property int moves: 0
    property string msg: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    function showHint() {
        if (!myTurn) return
        var r = F.hint(s, meFox); if (!r) return
        if (!hintMv) hints++
        hintMv = { from: meFox ? s.f : r.m.from, to: r.m.to }
        hintText = meFox ? root.t("Hint: move the fox to the ringed point. %1", root.t(r.why)) : root.t("Hint: move the dark-ringed goose to the red-ringed point. %1", root.t(r.why))
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: fg.clearHint() }
    onSChanged: clearHint()
    onSelChanged: clearHint()
    property var rec: ({ gw: 0, gl: 0, fw: 0, fl: 0 })
    readonly property bool myTurn: result === 0 && (foxTurn === meFox)
    readonly property var foxList: s && foxTurn && result === 0 ? F.foxMoves(s) : []
    readonly property var gooseList: s && !foxTurn && result === 0 ? F.gooseMoves(s) : []
    // squares to highlight for the human
    readonly property var targets: {
        var t = []
        if (!myTurn) return t
        var i
        if (meFox) { for (i = 0; i < foxList.length; i++) t.push({ to: foxList[i].to, cap: foxList[i].caps.length }) }
        else if (sel >= 0) { for (i = 0; i < gooseList.length; i++) if (gooseList[i].from === sel) t.push({ to: gooseList[i].to, cap: 0 }) }
        return t
    }
    function targetOf(i) { for (var k = 0; k < targets.length; k++) if (targets[k].to === i) return targets[k]; return null }
    function save() { sys.writeData("foxgeese", JSON.stringify({ s: s, foxTurn: foxTurn, meFox: meFox, result: result, level: level, last: last, moves: moves, rec: rec })) }
    function snap() { var h = hist.slice(); h.push({ s: s, foxTurn: foxTurn, last: last, moves: moves }); if (h.length > 60) h.shift(); hist = h }
    function reset(fox) {
        meFox = fox; s = F.start(); foxTurn = false; sel = -1; result = 0; last = [-1, -1]; hist = []; moves = 0; msg = ""; hints = 0; clearHint()
        save(); if (!myTurn) ai.start()
    }
    function endCheck() {
        var st = F.status(s, foxTurn)
        if (st) {
            result = st
            var iWin = (st === 2) === meFox, r = { gw: rec.gw, gl: rec.gl, fw: rec.fw, fl: rec.fl }
            if (meFox) { if (iWin) r.fw++; else r.fl++ } else { if (iWin) r.gw++; else r.gl++ }
            rec = r
        }
    }
    function doFox(m) {
        snap(); last = [s.f, m.to]; s = F.applyFox(s, m); foxTurn = false; moves++; sel = -1; msg = m.caps.length ? (m.caps.length > 1 ? root.t("Fox captured %1 geese!", m.caps.length) : root.t("Fox captured 1 goose.")) : ""
        endCheck(); save()
    }
    function doGoose(m) {
        snap(); last = [m.from, m.to]; s = F.applyGoose(s, m); foxTurn = true; moves++; sel = -1; msg = ""
        endCheck(); save()
    }
    function tap(i) {
        if (!myTurn) return
        if (meFox) {
            var best = null
            for (var k = 0; k < foxList.length; k++) if (foxList[k].to === i && (!best || foxList[k].caps.length > best.caps.length)) best = foxList[k]
            if (best) { doFox(best); if (result === 0) ai.start() }
        } else {
            if (s.g[i]) { sel = (sel === i ? -1 : i); msg = ""; return }
            if (sel >= 0) for (var j = 0; j < gooseList.length; j++) if (gooseList[j].from === sel && gooseList[j].to === i) { doGoose(gooseList[j]); if (result === 0) ai.start(); return }
        }
    }
    function aiTurn() {
        if (result !== 0 || myTurn) return
        var hard = level === 2
        var m = F.aiMove(s, foxTurn, hard ? 1000 : 250, hard ? 8 : 2)
        if (!m) { endCheck(); return }
        if (foxTurn) doFox(m); else doGoose(m)
    }
    function undo() {
        if (!hist.length || result !== 0) return
        var h = hist.slice(), p
        while (h.length) { p = h.pop(); if (p.foxTurn === meFox) break }
        s = p.s; foxTurn = p.foxTurn; last = p.last; moves = p.moves; hist = h; result = 0; sel = -1; msg = ""; save()
        if (!myTurn) ai.start()
    }
    function resign() { if (result) return; result = meFox ? 1 : 2; var r = { gw: rec.gw, gl: rec.gl, fw: rec.fw, fl: rec.fl }; if (meFox) r.fl++; else r.gl++; rec = r; save() }
    Timer { id: ai; interval: 500; onTriggered: fg.aiTurn() }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try {
            var o = JSON.parse(sys.readData("foxgeese") || "null")
            if (o && o.s && o.s.g) { s = o.s; foxTurn = o.foxTurn; meFox = o.meFox; result = o.result; level = o.level || 2; last = o.last || [-1, -1]; moves = o.moves || 0; rec = o.rec || rec
                if (result === 0 && !myTurn) ai.start() }
        } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Fox & Geese"); note: root.t("G %1–%2 · F %3–%4", fg.rec.gw, fg.rec.gl, fg.rec.fw, fg.rec.fl) + (fg.hints > 0 && fg.result !== 0 && (fg.result === 2) === fg.meFox ? " · " + (fg.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", fg.hints)) : "") }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 4; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(30); color: "#777"
            text: fg.meFox ? (fg.level === 2 ? root.t("You play the fox · hard") : root.t("You play the fox · easy")) : (fg.level === 2 ? root.t("You play the geese · hard") : root.t("You play the geese · easy")) }
    Rectangle {
        id: board; anchors.top: sub.bottom; anchors.topMargin: 12; width: 858; height: 858; color: "white"
        Repeater { model: 49
            Rectangle { readonly property int r: Math.floor(index / 7); readonly property int c: index % 7
                visible: F.valid(r, c); x: c * fg.pitch + 4; y: r * fg.pitch + 4; width: fg.pitch - 8; height: fg.pitch - 8; radius: 10; color: "#f1ece0" } }
        Repeater { model: 49
            Rectangle { readonly property int r: Math.floor(index / 7); readonly property int c: index % 7
                visible: F.valid(r, c) && F.valid(r, c + 1); x: (c + 0.5) * fg.pitch; y: (r + 0.5) * fg.pitch - 1.5; width: fg.pitch; height: 3; color: "#777" } }
        Repeater { model: 49
            Rectangle { readonly property int r: Math.floor(index / 7); readonly property int c: index % 7
                visible: F.valid(r, c) && F.valid(r + 1, c); x: (c + 0.5) * fg.pitch - 1.5; y: (r + 0.5) * fg.pitch; width: 3; height: fg.pitch; color: "#777" } }
        Repeater { model: 49
            Item {
                id: pt
                readonly property int r: Math.floor(index / 7); readonly property int c: index % 7
                readonly property bool ok: F.valid(r, c)
                readonly property bool goose: fg.s.g[index] === 1
                readonly property bool fox: fg.s.f === index
                readonly property var tg: fg.targetOf(index)
                visible: ok
                x: c * fg.pitch; y: r * fg.pitch; width: fg.pitch; height: fg.pitch
                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "white"; border.width: 3; border.color: "#777"; visible: !pt.goose && !pt.fox }
                Rectangle { visible: !!pt.tg; anchors.centerIn: parent; width: 56; height: 56; radius: 28
                            color: pt.tg && pt.tg.cap > 0 ? "#f7d0d2" : "#d6eedc"; border.width: 4; border.color: pt.tg && pt.tg.cap > 0 ? root.accent : root.green }
                Rectangle { visible: fg.last[0] === index || fg.last[1] === index && !pt.goose && !pt.fox; anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: "transparent"; border.width: 3; border.color: root.amber }
                Rectangle { visible: pt.goose; anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: "#111"
                            border.width: fg.sel === index ? 8 : 3; border.color: fg.sel === index ? root.amber : "black"
                            Text { anchors.centerIn: parent; text: "G"; color: "white"; font.family: root.sans; font.pixelSize: root.fs(38); font.weight: Font.Bold } }
                Rectangle { visible: pt.fox; anchors.centerIn: parent; width: 92; height: 92; radius: 46; color: root.accent; border.width: 4; border.color: fg.result === 1 ? "#111" : "white"
                            Text { anchors.centerIn: parent; text: "F"; color: "white"; font.family: root.sans; font.pixelSize: root.fs(44); font.weight: Font.Bold } }
                Rectangle { visible: fg.hintMv !== null && (fg.hintMv.from === index || fg.hintMv.to === index); anchors.centerIn: parent; width: 100; height: 100; radius: 50; color: "transparent"; border.width: 8
                            border.color: fg.hintMv !== null && fg.hintMv.from === index ? "black" : root.accent }
                MouseArea { anchors.fill: parent; onClicked: fg.tap(index) }
            } }
    }
    Serif { id: st; anchors.top: board.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(46); font.weight: Font.DemiBold
            color: fg.result ? ((fg.result === 2) === fg.meFox ? root.green : root.accent) : "black"
            text: fg.result === 1 ? (fg.meFox ? root.t("The fox is trapped. Geese win.") : root.t("Fox trapped. You win!")) : fg.result === 2 ? (fg.meFox ? root.t("The geese are broken. You win!") : root.t("The fox wins."))
                  : fg.myTurn ? (fg.meFox ? root.t("Your move, fox") : (fg.sel >= 0 ? root.t("Tap where to move") : root.t("Tap a goose, then a point"))) : root.t("Tablet is thinking…") }
    Serif { anchors.top: st.bottom; anchors.topMargin: 2; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(30); color: fg.msg ? root.accent : "#555"; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: fg.hintText ? fg.hintText : fg.msg ? fg.msg : root.t("Geese left %1 · fox needs %2 more captures", fg.s.n, Math.max(0, fg.s.n - F.MINGEESE + 1)) }
    Column {
        anchors.bottom: parent.bottom; spacing: 14
        Row { spacing: fg.hintOn ? 12 : 18
            Btn { width: fg.hintOn ? 205 : 274; label: root.t("Undo"); dim: fg.hist.length === 0 || fg.result !== 0; onClicked: fg.undo() }
            Btn { width: 205; visible: fg.hintOn; label: root.t("Hint"); dim: !fg.myTurn; onClicked: fg.showHint() }
            Btn { width: fg.hintOn ? 205 : 274; label: fg.hintOn ? (fg.level === 2 ? root.t("Hard") : root.t("Easy")) : (fg.level === 2 ? root.t("Level: hard") : root.t("Level: easy")); size: fg.hintOn ? 32 : 30; onClicked: { fg.level = fg.level === 2 ? 1 : 2; fg.save() } }
            Btn { width: fg.hintOn ? 205 : 274; label: root.t("Resign"); dim: fg.result !== 0; onClicked: fg.resign() } }
        Row { spacing: 18
            Btn { width: 420; label: root.t("New: I am Geese"); filled: fg.result !== 0 && fg.meFox; onClicked: fg.reset(false) }
            Btn { width: 420; label: root.t("New: I am Fox"); filled: fg.result !== 0 && !fg.meFox; onClicked: fg.reset(true) } }
    }
}
