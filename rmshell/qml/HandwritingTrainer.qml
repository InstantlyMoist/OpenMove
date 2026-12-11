import QtQuick
import "Handwriting.js" as HW
// Teach my handwriting: write each digit (or letter) a few times on a big pad; the samples become personal templates
// (sys data "handwriting"), used by the keyboard pad and the pen games, and weighted above the built-in glyphs.
Item {
    id: ht
    property bool letters: false
    property int rounds: 3
    property int step: 0                              // index into the prompt sequence
    property bool confirmForget: false
    property var store: HW.getPersonal()
    property string lastGuess: ""
    readonly property string charset: letters ? "abcdefghijklmnopqrstuvwxyz" : "123456789"
    readonly property int total: charset.length * rounds
    readonly property bool finished: step >= total
    readonly property string target: finished ? "" : charset.charAt(step % charset.length)
    property var strokes: []

    function updateEcho() {
        var p = pad.mapToItem(null, 0, 0)
        echoRect = [p.x, p.y, pad.width, pad.height]
        sys.setPenEcho(p.x, p.y, pad.width, pad.height)
    }
    Component.onCompleted: { HW.attach(sys); store = HW.getPersonal(); Qt.callLater(updateEcho) }
    property var echoRect: null
    Component.onDestruction: if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3])

    function commit() {
        settle.stop()
        var s = strokes
        strokes = []
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
        s.forEach(function (st) { st.forEach(function (p) { x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y); x1 = Math.max(x1, p.x); y1 = Math.max(y1, p.y) }) })
        if (s.length && x1 >= x0) {
            wipe.x = x0 - 8; wipe.y = y0 - 8; wipe.width = x1 - x0 + 16; wipe.height = y1 - y0 + 16
            wipe.visible = true; wipe.opacity = wipe.opacity === 1 ? 0.99 : 1
        }
        if (finished || !s.length || Math.max(x1 - x0, y1 - y0) < 60) return          // taps and scribbles too small are not samples
        var r = HW.recognize(s, pad.width, !letters)
        lastGuess = r.ch
        HW.teach(target, s)
        store = HW.getPersonal()
        step++
        root.touch()
    }
    function reset(n) { settle.stop(); strokes = []; wipe.visible = false; step = n }
    Timer { id: settle; interval: 800; onTriggered: ht.commit() }

    AppHeader { id: hdr; title: root.t("Teach my handwriting"); back: "app:Settings#input" }
    Text {
        id: prompt
        anchors.top: hdr.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter
        font.family: root.sans; font.pixelSize: root.fs(34); wrapMode: Text.WordWrap
        text: ht.finished ? root.t("All done. Your handwriting is saved.") : root.t("Write  %1   (%2 of %3)", ht.target, Math.floor(ht.step / ht.charset.length) + 1, ht.rounds)
    }
    Text {
        id: hint
        anchors.top: prompt.bottom; anchors.topMargin: 6; width: 858; horizontalAlignment: Text.AlignHCenter
        font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"; wrapMode: Text.WordWrap
        text: ht.finished ? root.t("Pick the other set below, or start over.") : root.t("Use the pen, write it the way you normally do, then pause. Last seen as: %1", ht.lastGuess || "-")
    }
    Rectangle {
        id: pad
        anchors.top: hint.bottom; anchors.topMargin: 12
        width: 858; height: 640
        border.width: 3; border.color: "black"; color: "white"; radius: 14
        Text { anchors.centerIn: parent; visible: !ht.finished; text: ht.target; font.family: root.serif; font.pixelSize: root.fs(360); color: "#eee" }
        Rectangle { id: wipe; color: "#01ffffff"; visible: false }
        MouseArea {
            anchors.fill: parent
            enabled: !ht.finished
            preventStealing: true
            onPressed: (m) => { settle.stop(); var a = ht.strokes.slice(); a.push([{ x: m.x, y: m.y }]); ht.strokes = a }
            onPositionChanged: (m) => { var a = ht.strokes; if (a.length) a[a.length - 1].push({ x: m.x, y: m.y }) }
            onReleased: settle.restart()
            onCanceled: settle.restart()
        }
    }
    Row {
        id: r1
        anchors.top: pad.bottom; anchors.topMargin: 16; spacing: 12
        Btn { width: 275; height: 80; size: 26; label: root.t("Digits 1-9"); filled: !ht.letters; onClicked: { ht.letters = false; ht.reset(0) } }
        Btn { width: 275; height: 80; size: 26; label: root.t("Letters a-z"); filled: ht.letters; onClicked: { ht.letters = true; ht.reset(0) } }
        Btn { width: 275; height: 80; size: 26; label: root.t("Skip"); onClicked: if (!ht.finished) ht.reset(ht.step + 1) }
    }
    Text {
        id: counts
        anchors.top: r1.bottom; anchors.topMargin: 12; width: 858; wrapMode: Text.WordWrap
        font.family: root.sans; font.pixelSize: root.fs(20); color: "#555"
        text: {
            var s = root.t("Saved samples:") + "  "
            for (var i = 0; i < ht.charset.length; i++) s += ht.charset.charAt(i) + " " + HW.sampleCount(ht.store, ht.charset.charAt(i)) + "   "
            return s + "\n" + root.t("The pad also learns by itself when you correct a digit in Sudoku.")
        }
    }
    Btn {
        anchors.top: counts.bottom; anchors.topMargin: 12; width: 858; height: 80; size: 26
        label: ht.confirmForget ? root.t("Tap again to erase all my samples") : root.t("Forget my handwriting"); filled: ht.confirmForget
        onClicked: {
            if (!ht.confirmForget) { ht.confirmForget = true; return }
            HW.forgetAll(); ht.store = HW.getPersonal(); ht.confirmForget = false; ht.step = 0; ht.lastGuess = ""
        }
    }
}
