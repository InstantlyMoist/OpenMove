import QtQuick
import "MillAI.js" as M
Item {
    id: ml
    readonly property real step: 125
    readonly property real mg: 54
    property var s: M.newState()
    property int sel: -1               // selected own piece (moving phase)
    property var pend: []              // moves awaiting a removal choice
    property int last: -1
    property int level: 1
    property int winner: -1            // -1 playing, 0 you, 1 tablet, 2 draw
    property string msg: "Place a piece on any empty point"
    property var rec: [0, 0, 0]
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    function showHint() {
        if (winner >= 0 || s.t !== 0) return
        var r = M.hint(s); if (!r) return
        if (!hintMv) hints++
        hintMv = r.m
        hintText = "Hint: " + (r.m.f < 0 ? "place a piece on the ringed point" : "move the ringed piece to the ringed point")
                   + (r.m.rem >= 0 ? ", then take the double-ringed piece" : "") + ". " + r.why
        hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: ml.clearHint() }
    onSChanged: clearHint()
    readonly property var depths: [2, 4, 7]
    readonly property var budget: [250, 1200, 2000]
    readonly property var names: ["Easy", "Normal", "Hard"]
    property var legal: M.moves(s)
    readonly property bool myTurn: winner < 0 && s.t === 0
    readonly property bool removing: pend.length > 0
    function px(i) { var r = Math.floor(i / 8), k = i % 8, o = r, mx = 6 - r
        var cx = [o, 3, mx, mx, mx, 3, o, o][k]; return mg + cx * step }
    function py(i) { var r = Math.floor(i / 8), k = i % 8, o = r, mx = 6 - r
        var cy = [o, o, o, 3, mx, mx, mx, 3][k]; return mg + cy * step }
    function save() { sys.writeData("mill", JSON.stringify({ rec: rec, level: level })) }
    function reset() { s = M.newState(); sel = -1; pend = []; last = -1; winner = -1; legal = M.moves(s); msg = "Place a piece on any empty point"; hints = 0; clearHint() }
    function phaseText(p) {
        if (s.h[p] > 0) return s.h[p] + " to place"
        return M.count(s, p) === 3 ? "flying" : "moving" }
    function commit(m) {
        var cap = m.rem >= 0, who = s.t
        s = M.apply(s, m); last = m.to; sel = -1; pend = []
        var r = M.result(s)
        legal = M.moves(s)
        var t = (who === 0 ? "You" : "Tablet") + (m.f < 0 ? " placed" : " moved") + (cap ? " and took a piece" : "")
        if (r >= 0) {
            winner = r; var z = rec.slice(); z[r === 0 ? 0 : r === 1 ? 1 : 2]++; rec = z; save()
            t = r === 0 ? "You win!" : r === 1 ? "Tablet wins" : "Draw"
            if (r < 2) t += s.h[1 - r] + M.count(s, 1 - r) < 3 ? " — fewer than three pieces left" : " — no legal move"
        } else if (s.t === 0) {
            t += " · " + (s.h[0] > 0 ? "place a piece" : sel < 0 && M.flying(s, 0) ? "you may fly anywhere" : "move a piece") }
        msg = t
        if (winner < 0 && s.t === 1) { msg = "Tablet is thinking…"; ai.start() }
    }
    function tap(i) {
        if (!myTurn) return
        if (removing) {
            for (var k = 0; k < pend.length; k++) if (pend[k].rem === i) { commit(pend[k]); return }
            return }
        var pl = s.h[0] > 0
        if (!pl && s.g[i] === 1) {
            for (var a = 0; a < legal.length; a++) if (legal[a].f === i) { sel = i; return }
            msg = "That piece is blocked"; return }
        var c = []
        for (var j = 0; j < legal.length; j++) if (legal[j].to === i && legal[j].f === (pl ? -1 : sel)) c.push(legal[j])
        if (!c.length) return
        if (c[0].rem >= 0) { pend = c; msg = "Mill! Tap an opponent piece to remove" ; return }
        commit(c[0])
    }
    Timer { id: ai; interval: 600; onTriggered: { if (ml.winner >= 0 || ml.s.t !== 1) return
        ml.commit(M.bestMove(ml.s, ml.depths[ml.level], ml.budget[ml.level])) } }
    Component.onCompleted: { if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try { var d = JSON.parse(sys.readData("mill") || "{}"); if (d.rec) rec = d.rec; if (d.level !== undefined) level = d.level } catch (e) {} }

    AppHeader { id: hd; title: "Mill"; note: "W " + ml.rec[0] + " · L " + ml.rec[1] + " · D " + ml.rec[2] + (ml.hints > 0 && ml.winner === 0 ? " · " + ml.hints + (ml.hints === 1 ? " HINT" : " HINTS") : "") }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
            color: ml.winner === 0 ? root.green : ml.winner === 1 ? root.accent : ml.removing ? root.accent : "black"; text: ml.hintText && ml.winner < 0 ? ml.hintText : ml.msg }
    Row { id: info; anchors.top: st.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; spacing: 40
        Serif { font.pixelSize: root.fs(30); text: "You ●  " + ml.phaseText(0) + " · " + M.count(ml.s, 0) + " on board" }
        Serif { font.pixelSize: root.fs(30); text: "Tablet ○  " + ml.phaseText(1) + " · " + M.count(ml.s, 1) } }
    Rectangle {
        id: board; anchors.top: info.bottom; anchors.topMargin: 16; width: 858; height: 858; color: "#f1e2bd"; radius: 8
        Repeater { model: 3
            Rectangle { x: ml.mg + index * ml.step - 2; y: x; width: (6 - 2 * index) * ml.step + 4; height: width
                        color: "transparent"; border.width: 4; border.color: "#5a4220" } }
        Repeater { model: 4
            Rectangle { readonly property bool horiz: index % 2 === 1
                x: ml.mg + (index === 3 ? 0 : index === 1 ? 4 * ml.step : 3 * ml.step) - (horiz ? 0 : 2)
                y: ml.mg + (index === 0 ? 0 : index === 2 ? 4 * ml.step : 3 * ml.step) - (horiz ? 2 : 0)
                width: horiz ? 2 * ml.step : 4; height: horiz ? 4 : 2 * ml.step; color: "#5a4220" } }
        Repeater { model: 24
            Item { x: ml.px(index) - 45; y: ml.py(index) - 45; width: 90; height: 90
                readonly property int v: ml.s.g[index]
                readonly property bool target: ml.myTurn && !ml.removing && v === 0 && ml.legal.some(function (m) { return m.to === index && m.f === (ml.s.h[0] > 0 ? -1 : ml.sel) })
                readonly property bool takeable: ml.myTurn && ml.removing && ml.pend.some(function (m) { return m.rem === index })
                Rectangle { visible: v === 0; anchors.centerIn: parent; width: target ? 40 : 20; height: width; radius: width / 2
                            color: target ? "white" : "#5a4220"; border.width: target ? 5 : 0; border.color: root.blue }
                Rectangle { visible: v > 0; anchors.centerIn: parent; width: 70; height: 70; radius: 35
                    color: v === 1 ? "black" : "white"
                    border.width: takeable ? 8 : ml.sel === index ? 8 : 3
                    border.color: takeable ? root.accent : ml.sel === index ? root.blue : "black" }
                Rectangle { visible: v > 0 && M.inMill(ml.s.g, index); anchors.centerIn: parent; width: 22; height: 22; radius: 11
                            color: v === 1 ? "white" : "black" }
                Rectangle { visible: ml.last === index && v > 0 && !M.inMill(ml.s.g, index); anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: root.amber }
                Rectangle { visible: ml.hintMv !== null && (ml.hintMv.f === index || ml.hintMv.to === index); anchors.centerIn: parent; width: 86; height: 86; radius: 43; color: "transparent"; border.width: 7; border.color: root.accent }
                Rectangle { visible: ml.hintMv !== null && ml.hintMv.rem === index; anchors.centerIn: parent; width: 88; height: 88; radius: 44; color: "transparent"; border.width: 5; border.color: "black"
                            Rectangle { anchors.centerIn: parent; width: 76; height: 76; radius: 38; color: "transparent"; border.width: 4; border.color: root.accent } }
                MouseArea { anchors.fill: parent; onClicked: ml.tap(index) } } }
    }
    Row { anchors.bottom: parent.bottom; spacing: 24; anchors.horizontalCenter: parent.horizontalCenter
        Btn { width: ml.hintOn ? 270 : 417; label: ml.names[ml.level]; onClicked: { ml.level = (ml.level + 1) % 3; ml.save() } }
        Btn { width: 270; visible: ml.hintOn; label: "Hint"; dim: ml.winner >= 0 || ml.s.t !== 0; onClicked: ml.showHint() }
        Btn { width: ml.hintOn ? 270 : 417; label: "New game"; filled: ml.winner >= 0; onClicked: ml.reset() } }
}
