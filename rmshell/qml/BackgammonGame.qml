import QtQuick
import "Backgammon.js" as B
Item {
    id: bg
    property var st: B.start()
    property var dice: []
    property var diceLeft: []                     // dice still to use this turn
    property int phase: 0                     // 0 roll, 1 you move, 2 tablet, 3 over
    property int sel: -100
    property var turnStart: null
    property var aiQueue: []
    property string msg: "Roll to start · you are white, moving to the bottom right"
    property var score: [0, 0]
    readonly property var seqs: phase === 1 ? B.sequences(st, true, diceLeft) : []
    readonly property var firsts: { var out = []; seqs.forEach(function(q) { if (q.moves.length) out.push(q.moves[0]) }); return out }
    readonly property var targets: firsts.filter(function(m) { return m.f === sel })
    function canFrom(f) { return firsts.some(function(m) { return m.f === f }) }
    function roll() { return 1 + Math.floor(Math.random() * 6) }
    function myRoll() { var a = roll(), b = roll(); dice = [a, b]; diceLeft = a === b ? [a, a, a, a] : [a, b]; phase = 1; turnStart = st; sel = -100; msg = ""
                        if (!firsts.length) { msg = "No moves possible"; endMine.start() } }
    function move(m) {
        st = B.apply(st, true, m); var l = diceLeft.slice(); l.splice(l.indexOf(m.d), 1); diceLeft = l; sel = -100
        if (B.winner(st)) { finish(1); return }
        if (!diceLeft.length || !firsts.length) endMine.start()
    }
    function finish(w) { phase = 3; var s = score.slice(); s[w - 1]++; score = s; msg = w === 1 ? "You win!" : "Tablet wins" }
    function aiTurn() { var a = roll(), b = roll(); dice = [a, b]; aiQueue = B.bestFor(st, a === b ? [a, a, a, a] : [a, b])
                        msg = aiQueue.length ? "Tablet rolls " + a + "–" + b : "Tablet rolls " + a + "–" + b + " · no moves"; aiStep.start() }
    Timer { id: endMine; interval: 900; onTriggered: { bg.phase = 2; bg.aiTurn() } }
    Timer { id: aiStep; interval: 750; onTriggered: {
        if (bg.aiQueue.length) { var q = bg.aiQueue.slice(), m = q.shift(); bg.st = B.apply(bg.st, false, m); bg.aiQueue = q
                                 if (B.winner(bg.st)) { bg.finish(2); return } aiStep.start() }
        else { bg.phase = 0; bg.diceLeft = []; bg.msg = bg.msg + " · your roll" } } }
    readonly property real pw: 66
    function colX(idx) { var col = idx < 12 ? 11 - idx : idx - 12; return col * pw + (col >= 6 ? pw : 0) }
    function tapPoint(idx) {
        if (phase !== 1) return
        var t = targets.filter(function(m) { return m.t === idx }); if (t.length) { move(t[0]); return }
        sel = canFrom(idx) ? idx : -100
    }
    AppHeader { id: hd; title: "Backgammon"; note: "YOU " + bg.score[0] + " · TABLET " + bg.score[1] }
    Row { id: info; anchors.top: hd.bottom; anchors.topMargin: 2; spacing: 30
        Caps { text: "PIPS  YOU " + B.pips(bg.st, true) + " · TABLET " + B.pips(bg.st, false); color: "#777" }
        Caps { text: "OFF  " + bg.st.off[0] + " · " + bg.st.off[1]; color: "#777" } }
    Item {
        id: board; anchors.top: info.bottom; anchors.topMargin: 10; width: 858; height: 1060
        Rectangle { anchors.fill: parent; color: "#efe3c8"; radius: 10; border.width: 3; border.color: "#6b4f2a" }
        Rectangle { x: 6 * bg.pw; width: bg.pw; height: parent.height; color: "#6b4f2a" }
        Canvas {
            anchors.fill: parent
            onPaint: { var c = getContext("2d"); c.reset()
                for (var i = 0; i < 24; i++) { var x = bg.colX(i), top = i >= 12
                    c.fillStyle = i % 2 ? "#9c3b2e" : "#2f5d8a"; c.beginPath()
                    if (top) { c.moveTo(x + 3, 6); c.lineTo(x + bg.pw - 3, 6); c.lineTo(x + bg.pw / 2, 440) } else { c.moveTo(x + 3, height - 6); c.lineTo(x + bg.pw - 3, height - 6); c.lineTo(x + bg.pw / 2, height - 440) }
                    c.closePath(); c.fill() } }
        }
        Repeater { model: 24
            Item {
                readonly property int idx: index
                readonly property bool upper: index >= 12
                readonly property int n: Math.abs(bg.st.pts[index])
                readonly property bool white: bg.st.pts[index] > 0
                readonly property bool isTarget: bg.targets.some(function(m) { return m.t === index })
                x: bg.colX(index); y: upper ? 0 : board.height - 500; width: bg.pw; height: 500
                Rectangle { visible: parent.isTarget; x: 8; width: bg.pw - 16; height: 16; radius: 8; color: root.amber; y: parent.upper ? 450 : 34 }
                Repeater { model: Math.min(5, parent.n)
                    Rectangle { x: 3; width: 60; height: 60; radius: 30; y: parent.upper ? 8 + index * 62 : 500 - 68 - index * 62
                                color: parent.white ? "white" : "#1a1a1a"; border.width: bg.sel === parent.idx && index === Math.min(5, parent.n) - 1 ? 6 : 3
                                border.color: bg.sel === parent.idx ? root.accent : parent.white ? "black" : "#888"
                        Text { anchors.centerIn: parent; visible: index === 4 && parent.parent.n > 5; text: parent.parent.n; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 26
                               color: parent.parent.white ? "black" : "white" } } }
                MouseArea { anchors.fill: parent; onClicked: bg.tapPoint(parent.idx) }
            } }
        // bar
        Column { x: 6 * bg.pw + 3; y: 200; spacing: 4
            Repeater { model: bg.st.bar[0]; Rectangle { width: 60; height: 60; radius: 30; color: "white"; border.width: bg.sel === 24 ? 6 : 3; border.color: bg.sel === 24 ? root.accent : "black" } } }
        Column { x: 6 * bg.pw + 3; y: 640; spacing: 4
            Repeater { model: bg.st.bar[1]; Rectangle { width: 60; height: 60; radius: 30; color: "#1a1a1a"; border.width: 3; border.color: "#888" } } }
        MouseArea { x: 6 * bg.pw; width: bg.pw; height: 500; onClicked: if (bg.phase === 1 && bg.canFrom(24)) bg.sel = 24 }
        // dice in the middle band
        Row { x: 80; y: 480; spacing: 16
            Repeater { model: bg.dice
                Die { width: 90; height: 90; v: modelData; opacity: bg.phase === 1 && bg.diceLeft.indexOf(modelData) < 0 ? 0.3 : 1 } } }
        Row { x: 6 * bg.pw + 120; y: 480; spacing: 16; visible: bg.phase === 1
            Repeater { model: bg.diceLeft.length > 2 ? bg.diceLeft.length : 0
                Rectangle { width: 26; height: 26; radius: 13; color: root.amber; anchors.verticalCenter: parent.verticalCenter } } }
    }
    Row { id: offRow; anchors.top: board.bottom; anchors.topMargin: 16; spacing: 18
        Rectangle { width: 420; height: 110; radius: 14; border.width: 4
            readonly property bool can: bg.targets.some(function(m) { return m.t === -1 })
            border.color: can ? root.amber : "black"; color: can ? "#fff3d6" : "white"
            Serif { anchors.centerIn: parent; text: "Bear off · " + bg.st.off[0] + "/15"; font.pixelSize: 38; font.weight: Font.DemiBold }
            MouseArea { anchors.fill: parent; onClicked: { var t = bg.targets.filter(function(m) { return m.t === -1 }); if (t.length) bg.move(t[0]) } } }
        Btn { width: 200; height: 110; label: "Undo"; dim: bg.phase !== 1 || bg.turnStart === bg.st
              onClicked: if (bg.phase === 1 && bg.turnStart) { bg.st = bg.turnStart; bg.diceLeft = bg.dice[0] === bg.dice[1] ? [bg.dice[0], bg.dice[0], bg.dice[0], bg.dice[0]] : bg.dice.slice(); bg.sel = -100 } }
        Btn { width: 220; height: 110; filled: bg.phase === 0 || bg.phase === 3; dim: bg.phase === 1 || bg.phase === 2; size: 32
              label: bg.phase === 3 ? "New game" : "Roll"
              onClicked: { if (bg.phase === 3) { bg.st = B.start(); bg.dice = []; bg.phase = 0; bg.msg = "Roll to start" } else if (bg.phase === 0) bg.myRoll() } } }
    Serif { anchors.top: offRow.bottom; anchors.topMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 36; font.weight: Font.DemiBold
            color: bg.msg === "You win!" ? root.green : "black"
            text: bg.msg || (bg.phase === 1 ? (bg.sel === -100 ? "Tap a checker to move" : "Tap an amber point") : "") }
}
