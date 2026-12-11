import QtQuick
import "HandwritingPractice.js" as HP
import "HandwritingPracticeData.js" as HPD

// Handwriting practice: trace a model character (numbered stroke order and arrows), then write it yourself in the
// box. The attempt is scored against the model (shape, stroke count, direction, size, slant, staying on the lines).
// Progress is kept per character in sys data "handwritingPractice".
Item {
    id: hp
    property string view: "menu"              // "menu", "practice" or "progress"
    property string modeId: "lower"
    property int idx: 0
    property bool guideOn: true
    property var userStrokes: []              // your ink, pad pixels: [[[x, y], ...], ...]
    property var result: null
    property string msg: ""                  // a short note shown in place of the score
    property var prog: HP.parseProgress(sys.readData("handwritingPractice") || "")

    // geometry: the model panel and the writing box (the pad is 858 wide)
    readonly property real mBox: 220            // model box size
    readonly property real mX: 319            // model box x
    readonly property real mY: 14             // model box y (inside the model panel)
    readonly property real wBox: 520             // writing box size
    readonly property real wX: 169           // writing box position inside the pad
    readonly property real wY: 30

    function itemsOf(m) { HP.useData(HPD); return HP.items(m) }
    readonly property var chars: itemsOf(modeId)
    readonly property var cur: chars.length ? chars[Math.min(idx, chars.length - 1)] : null
    readonly property string curKey: cur ? HP.keyOf(modeId, cur.id) : ""
    readonly property bool lowerLines: HP.modeById(modeId).lines === "lower"
    readonly property var keyList: chars.map(function (c) { return HP.keyOf(modeId, c.id) })

    function openSet(m, i) {
        modeId = m; idx = i || 0; view = "practice"; clearInk()
    }
    function clearInk() {
        userStrokes = []; result = null; msg = ""
        wipe.visible = false
        padCanvas.requestPaint()
    }
    function step(d) {
        var n = chars.length
        if (n) idx = (idx + d + n) % n
        clearInk()
    }
    function nextWeak() {
        var k = HP.nextWeak(prog, keyList, view === "practice" ? curKey : "")
        if (!k) { msg = root.t("No weak ones to repeat yet. A character scoring under 65 shows up here."); return }
        for (var i = 0; i < keyList.length; i++) if (keyList[i] === k) { openSet(modeId, i); return }
    }
    function repaintInk() {
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
        userStrokes.forEach(function (st) { st.forEach(function (p) { x0 = Math.min(x0, p[0]); y0 = Math.min(y0, p[1]); x1 = Math.max(x1, p[0]); y1 = Math.max(y1, p[1]) }) })
        if (userStrokes.length && x1 >= x0) {
            wipe.x = x0 - 8; wipe.y = y0 - 8; wipe.width = x1 - x0 + 16; wipe.height = y1 - y0 + 16
            wipe.visible = true; wipe.opacity = wipe.opacity === 1 ? 0.99 : 1
        }
        padCanvas.requestPaint()
    }
    function check() {
        if (!cur) return
        if (!userStrokes.length) { msg = root.t("Write the character in the box first."); return }
        msg = ""
        var box = userStrokes.map(function (st) { return st.map(function (p) { return [(p[0] - wX) / wBox, (p[1] - wY) / wBox] }) })
        var r = HP.score(box, cur.strokes, cur.maxY)
        result = r
        prog = HP.recordAttempt(prog, curKey, r.score)
        sys.writeData("handwritingPractice", JSON.stringify(prog))
        root.touch()
    }
    function starText(n) { return "★".repeat(n) + "☆".repeat(3 - n) }
    function bestStars(key) { return HP.starsOf(HP.bestOf(prog, key)) }

    // the pen's own ink goes straight to the panel while it moves (sys.setPenEcho); a repaint after the pause keeps it
    property var echoRect: null
    function updateEcho() {
        var p = pad.mapToItem(null, 0, 0)
        echoRect = [p.x, p.y, pad.width, pad.height]
        sys.setPenEcho(p.x, p.y, pad.width, pad.height)
    }
    Component.onCompleted: {
        HP.useData(HPD)
        // screenshot hook: app:HandwritingPractice#open=<mode>#step=<n> (opens the set, then steps n times)
        var hk = String(root.page), oi = hk.indexOf("#open=")
        if (oi > 0) {
            openSet(hk.slice(oi + 6).split("#")[0], 0)
            var si = hk.indexOf("#step="), n = si > 0 ? Number(hk.slice(si + 6).split("#")[0]) : 0
            Qt.callLater(function () { for (var i = 0; i < n; i++) step(1) })
        }
    }
    onViewChanged: {
        if (view === "practice") Qt.callLater(updateEcho)
        else if (echoRect) { sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null }
    }
    Component.onDestruction: if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3])

    // ── drawing helpers ──
    function strokePath(c, st, ox, oy, S) {
        c.beginPath()
        for (var i = 0; i < st.length; i++) {
            var x = ox + st[i][0] * S, y = oy + st[i][1] * S
            if (i === 0) c.moveTo(x, y); else c.lineTo(x, y)
        }
        c.stroke()
    }
    function arrowhead(c, x0, y0, x1, y1, size) {
        var a = Math.atan2(y1 - y0, x1 - x0)
        c.beginPath()
        c.moveTo(x1, y1)
        c.lineTo(x1 - size * Math.cos(a - 0.5), y1 - size * Math.sin(a - 0.5))
        c.lineTo(x1 - size * Math.cos(a + 0.5), y1 - size * Math.sin(a + 0.5))
        c.closePath(); c.fill()
    }
    function drawModel(c, strokes, ox, oy, S, color, lw, numbered) {
        c.strokeStyle = color; c.fillStyle = color; c.lineWidth = lw; c.lineCap = "round"; c.lineJoin = "round"
        for (var k = 0; k < strokes.length; k++) {
            var st = strokes[k]
            if (st.length < 2) continue
            strokePath(c, st, ox, oy, S)
            if (!numbered) continue
            var a = st[st.length - 2], b = st[st.length - 1]
            arrowhead(c, ox + a[0] * S, oy + a[1] * S, ox + b[0] * S, oy + b[1] * S, 18)
            var sx = ox + st[0][0] * S, sy = oy + st[0][1] * S
            c.fillStyle = "#000"; c.beginPath(); c.arc(sx, sy, 21, 0, 2 * Math.PI); c.fill()
            c.fillStyle = "#fff"; c.font = "bold 26px '" + root.sans + "'"; c.textAlign = "center"; c.textBaseline = "middle"
            c.fillText(String(k + 1), sx, sy + 1)
            c.fillStyle = color
        }
    }
    function drawLines(c, ox, oy, S, lower) {
        c.strokeStyle = "#000"; c.fillStyle = "#000"; c.lineCap = "butt"
        c.lineWidth = 3
        c.beginPath(); c.moveTo(ox - 16, oy); c.lineTo(ox + S + 16, oy); c.stroke()             // top line
        c.beginPath(); c.moveTo(ox - 16, oy + S); c.lineTo(ox + S + 16, oy + S); c.stroke()     // baseline
        c.lineWidth = 2
        c.beginPath(); c.moveTo(ox, oy + S * (lower ? 0.35 : 0.5)); c.lineTo(ox + S, oy + S * (lower ? 0.35 : 0.5)); c.stroke()
        if (lower) { c.beginPath(); c.moveTo(ox, oy + S * 1.3); c.lineTo(ox + S, oy + S * 1.3); c.stroke() }
        c.lineWidth = 2
        c.strokeRect(ox, oy, S, S)
    }

    // ── menu ──
    Item {
        visible: hp.view === "menu"
        anchors.fill: parent
        AppHeader { id: hdr; title: root.t("Handwriting Practice"); note: root.t("PRACTISE") }
        Text {
            id: intro
            anchors.top: hdr.bottom; anchors.topMargin: 24; width: 858; wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            font.family: root.sans; font.pixelSize: root.fs(30); color: "#222"
            text: root.t("Pick a set. Trace the model character, then write it yourself in the box. Use the pen or your finger.")
        }
        Repeater {
            // t: "My progress"
            model: HP.MODES.concat([{ id: "progress", name: "My progress" }])
            delegate: Btn {
                required property var modelData
                required property int index
                x: (index % 2) * 444; y: intro.y + intro.height + 30 + Math.floor(index / 2) * 126
                width: 414; height: 110; size: 30
                label: root.t(modelData.name)
                filled: modelData.id === "progress"
                onClicked: {
                    if (modelData.id === "progress") { hp.msg = ""; hp.view = "progress" }
                    else hp.openSet(modelData.id, 0)
                }
            }
        }
    }

    // ── practice ──
    Item {
        visible: hp.view === "practice"
        anchors.fill: parent

        AppHeader { id: hdr2; title: root.t("Handwriting Practice"); note: root.t(HP.modeById(hp.modeId).short).toUpperCase() }
        Row {
            id: nav
            anchors.top: hdr2.bottom; anchors.topMargin: 6; spacing: 12
            Btn { width: 205; height: 80; size: 26; label: root.t("‹ Sets"); onClicked: hp.view = "menu" }
            Btn { width: 205; height: 80; size: 26; label: root.t("‹ Prev"); onClicked: hp.step(-1) }
            Btn { width: 205; height: 80; size: 26; label: root.t("Next ›"); onClicked: hp.step(1) }
            Btn { width: 205; height: 80; size: 26; label: root.t("Weak ones"); onClicked: hp.nextWeak() }
        }
        Text {
            id: charLabel
            anchors.top: nav.bottom; anchors.topMargin: 8; width: 858; horizontalAlignment: Text.AlignHCenter
            font.family: root.sans; font.pixelSize: root.fs(30); color: "#222"
            text: hp.cur ? root.t("Practise  %1   (%2 of %3)   best: %4", hp.cur.label, hp.idx + 1, hp.chars.length, hp.starText(hp.bestStars(hp.curKey))) : ""
        }

        Canvas {
            id: modelCanvas
            x: 0; y: charLabel.y + charLabel.height + 6; width: 858; height: 300
            // repaint whenever the character or set changes (a Canvas only paints once on its own)
            Connections { target: hp; function onCurChanged() { modelCanvas.requestPaint() }
                          function onViewChanged() { modelCanvas.requestPaint() } }
            onPaint: {
                var c = getContext("2d"); c.reset()
                c.fillStyle = "#fff"; c.fillRect(0, 0, width, height)
                if (!hp.cur) return
                hp.drawLines(c, hp.mX, hp.mY, hp.mBox, hp.lowerLines)
                hp.drawModel(c, hp.cur.strokes, hp.mX, hp.mY, hp.mBox, "#000", 9, true)
            }
        }
        Text {
            id: modelHint
            anchors.top: modelCanvas.bottom; width: 858; horizontalAlignment: Text.AlignHCenter
            font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
            text: root.t("Numbers show the stroke order. Arrows show the direction.")
        }

        Item {
            id: pad
            x: 0; y: modelHint.y + modelHint.height + 10; width: 858; height: 730
            Rectangle { anchors.fill: parent; color: "#fff"; border.width: 2; border.color: "#000" }
            Canvas {
                id: padCanvas
                anchors.fill: parent
                onPaint: {
                    var c = getContext("2d"); c.reset()
                    c.fillStyle = "#fff"; c.fillRect(0, 0, width, height)
                    hp.drawLines(c, hp.wX, hp.wY, hp.wBox, hp.lowerLines)
                    if (hp.guideOn && hp.cur) hp.drawModel(c, hp.cur.strokes, hp.wX, hp.wY, hp.wBox, "#c4c4c4", 34, false)
                    for (var k = 0; k < hp.userStrokes.length; k++) {
                        var st = hp.userStrokes[k]
                        if (st.length < 2) continue
                        c.strokeStyle = "#000"; c.lineWidth = 13; c.lineCap = "round"; c.lineJoin = "round"
                        c.beginPath()
                        for (var i = 0; i < st.length; i++) { if (i === 0) c.moveTo(st[i][0], st[i][1]); else c.lineTo(st[i][0], st[i][1]) }
                        c.stroke()
                    }
                }
            }
            Rectangle {                                      // repaints where the pen ink was (the echo is wiped)
                id: wipe
                color: "#01ffffff"; visible: false
            }
            Timer { id: settle; interval: 800; onTriggered: hp.repaintInk() }
            MouseArea {
                anchors.fill: parent
                enabled: hp.view === "practice"
                preventStealing: true
                onPressed: (m) => {
                    settle.stop(); hp.result = null; hp.msg = ""
                    var a = hp.userStrokes.slice(); a.push([[m.x, m.y]]); hp.userStrokes = a
                }
                onPositionChanged: (m) => { var a = hp.userStrokes; if (a.length) a[a.length - 1].push([m.x, m.y]) }
                onReleased: settle.restart()
                onCanceled: settle.restart()
            }
        }

        Row {
            id: padBtns
            anchors.top: pad.bottom; anchors.topMargin: 12; spacing: 24
            Btn { width: 270; height: 80; size: 28; label: root.t("Clear"); onClicked: hp.clearInk() }
            Btn { width: 270; height: 80; size: 28; label: hp.guideOn ? root.t("Hide guide") : root.t("Show guide"); onClicked: { hp.guideOn = !hp.guideOn; padCanvas.requestPaint() } }
            Btn { width: 270; height: 80; size: 28; label: root.t("Check it"); filled: true; onClicked: hp.check() }
        }
        Column {
            anchors.top: padBtns.bottom; anchors.topMargin: 14; width: 858; spacing: 6
            Text {
                id: resultText
                width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(30); color: "#000"
                text: hp.msg ? hp.msg
                      : hp.result
                      ? (hp.result.userStrokes === 1 ? root.t("Score %1   %2   (1 stroke, model has %3)", hp.result.score, hp.starText(hp.result.stars), hp.result.modelStrokes) : root.t("Score %1   %2   (%3 strokes, model has %4)", hp.result.score, hp.starText(hp.result.stars), hp.result.userStrokes, hp.result.modelStrokes))
                      : root.t("Trace the grey model first, then write it in the box and tap Check it.")
            }
            Repeater {
                model: hp.result ? hp.result.tips : []
                delegate: Text {
                    required property string modelData
                    width: 858; wrapMode: Text.WordWrap
                    font.family: root.sans; font.pixelSize: root.fs(26); color: "#333"
                    text: "• " + root.t(modelData)
                }
            }
        }
    }

    // ── progress ──
    Item {
        visible: hp.view === "progress"
        anchors.fill: parent
        AppHeader { id: hdr3; title: root.t("My Progress"); note: root.t("PER CHARACTER") }
        Btn { id: setsBtn; anchors.top: hdr3.bottom; anchors.topMargin: 6; width: 280; height: 80; size: 26; label: root.t("‹ Choose a set"); onClicked: { hp.msg = ""; hp.view = "menu" } }
        Text {
            id: setName
            anchors.top: setsBtn.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter
            font.family: root.sans; font.pixelSize: root.fs(30); color: "#222"
            text: root.t(HP.modeById(hp.modeId).name)
        }
        Text {
            id: sumText
            anchors.top: setName.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter
            font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
            text: {
                var s = HP.summary(hp.prog, hp.keyList)
                return root.t("Tried %1 of %2   ·   Done (2 stars or more) %3   ·   Weak %4", s.tried, s.total, s.done, s.weak)
            }
        }
        Text {
            id: hintText
            anchors.top: sumText.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter
            font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
            text: root.t("Tap a character to practise it. Shaded tiles are weak (under 65) and come back when you tap Weak ones.")
            wrapMode: Text.WordWrap
        }
        Repeater {
            model: hp.chars
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property string key: HP.keyOf(hp.modeId, modelData.id)
                readonly property bool weak: HP.isWeak(hp.prog, key)
                readonly property bool done: HP.bestOf(hp.prog, key) >= HP.WEAK_BELOW
                x: (index % 6) * 143; y: hintText.y + hintText.height + 14 + Math.floor(index / 6) * 118
                width: 139; height: 112; radius: 12
                border.width: 3; border.color: "#000"
                color: weak ? "#fbe8bf" : (done ? "#d6eedc" : "#fff")
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 6
                    text: modelData.label; font.family: root.serif; font.pixelSize: root.fs(50); color: "#000"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                    font.family: "DejaVu Sans"; font.pixelSize: 20; color: "#000"
                    text: HP.bestOf(hp.prog, key) ? hp.starText(HP.starsOf(HP.bestOf(hp.prog, key))) : root.t("not tried")
                }
                MouseArea { anchors.fill: parent; onClicked: hp.openSet(hp.modeId, index) }
            }
        }
        Text {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 130; width: 858; horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
            text: hp.msg; visible: hp.msg !== ""
        }
        Btn {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; width: 858; height: 90; size: 28
            label: root.t("Practise the weak ones"); filled: true
            onClicked: hp.nextWeak()
        }
    }
}
