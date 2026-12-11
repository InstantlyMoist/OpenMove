import QtQuick
import "MorseLib.js" as ML
Item {
    id: mt
    property string mode: "encode"             // encode | decode | train | signal
    property string dec: ""                    // decoder input: "." "-" " " (letter gap) "/" (word gap)
    property var q: null                       // current quiz question
    property string answer: ""                 // chosen option after answering
    property string pool: "letters"            // letters | digits
    property int hits: 0
    property int asked: 0
    property int streak: 0
    property int best: 0
    property bool sending: false
    property bool lit: false
    property int sigIx: 0
    property var seq: []
    property int prevLight: -1

    function save() { sys.writeData("morse_trainer", JSON.stringify({ best: mt.best })) }
    function newQ() {
        q = ML.makeQuestion(pool === "digits" ? ML.DIGITS : ML.LETTERS, Math.random)
        answer = ""
    }
    function setMode(m) {
        mode = m
        if (m === "train" && !q) newQ()
    }
    function pick(ch) {
        if (answer !== "" || !q) return
        answer = ch; asked++
        if (ch === q.ch) { hits++; streak++ } else streak = 0
        if (streak > best) { best = streak; save() }
    }
    function addDot(s) { dec += s }
    function addLetterGap() { if (/[.\-]$/.test(dec)) dec += " " }
    function addWordGap() { if (/[.\-]$/.test(dec)) dec += " / " }
    function undo() { dec = dec.slice(0, -1) }

    // ----- front light signalling -----
    function startSignal() {
        if (sending || !kb.text.trim()) return
        seq = ML.signal(kb.text, 250)
        if (!seq.length) return
        sigIx = 0; sending = true
        stepSignal()
    }
    function stepSignal() {
        if (sigIx >= seq.length) { stopSignal(); return }
        var e = seq[sigIx]; sigIx++
        lit = e.on
        if (prevLight >= 0) sys.light = e.on ? 100 : 0
        sigT.interval = e.ms
        sigT.restart()
    }
    function stopSignal() {
        sigT.stop()
        sending = false; lit = false; sigIx = 0
        if (prevLight >= 0) sys.light = prevLight
    }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("morse_trainer") || "{}"); best = o.best || 0 } catch (e) { }
        prevLight = sys.light
    }
    Component.onDestruction: stopSignal()
    Timer { id: sigT; repeat: false; interval: 250; onTriggered: mt.stepSignal() }

    AppHeader { id: hd; title: root.t("Morse Code"); note: mt.mode === "train" ? root.t("BEST STREAK %1", mt.best) : root.t("INTERNATIONAL") }

    // ----- mode bar -----
    Row {
        id: bar
        anchors.top: hd.bottom; anchors.topMargin: 14; spacing: 12
        Repeater {
            model: [["encode", root.t("Encode")], ["decode", root.t("Decode")], ["train", root.t("Train")], ["signal", root.t("Signal")]]
            Btn { width: 200; height: 96; size: 28; label: modelData[1]; filled: mt.mode === modelData[0]
                  onClicked: { if (mt.sending) mt.stopSignal(); mt.setMode(modelData[0]) } }
        }
    }

    // ----- encode -----
    Item {
        visible: mt.mode === "encode"
        anchors.top: bar.bottom; anchors.topMargin: 24; width: 858; height: 1000
        Caps { x: 4; y: 0; text: root.t("TYPE A MESSAGE"); color: "#777" }
        Rectangle { x: 0; y: 40; width: 858; height: 150; radius: 14; border.width: 3; border.color: "black"; color: "white"
            Text { anchors.fill: parent; anchors.margins: 14; clip: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideLeft; verticalAlignment: Text.AlignVCenter
                   font.family: root.serif; font.pixelSize: root.fs(44)
                   text: kb.text.length ? kb.text : root.t("Start typing below") ; color: kb.text.length ? "black" : "#666" } }
        Caps { x: 4; y: 220; text: root.t("MORSE"); color: "#777" }
        Text { x: 0; y: 262; width: 858; height: 220; clip: true; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(40); lineHeight: 1.25
               text: kb.text.trim().length ? ML.toSym(ML.encodeText(kb.text)) : "" }
        Caps { x: 4; y: 500; width: 850; wrapMode: Text.WordWrap; color: "#777"; text: root.t("Letters are separated by a space, words by a slash. Digits and letters only; other symbols are skipped.") }
    }

    // ----- decode -----
    Item {
        visible: mt.mode === "decode"
        anchors.top: bar.bottom; anchors.topMargin: 24; width: 858; height: 1200
        Caps { x: 4; y: 0; text: root.t("TAP THE SIGNAL"); color: "#777" }
        Rectangle { x: 0; y: 40; width: 858; height: 130; radius: 14; border.width: 3; border.color: "black"; color: "white"
            Text { anchors.fill: parent; anchors.margins: 22; font.family: root.sans; font.pixelSize: root.fs(50); wrapMode: Text.WrapAnywhere
                   text: mt.dec.length ? ML.toSym(mt.dec) : root.t("(empty)"); color: mt.dec.length ? "black" : "#999" } }
        Caps { x: 4; y: 200; text: root.t("DECODED"); color: "#777" }
        Text { x: 0; y: 236; width: 858; height: 120; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(70); font.weight: Font.DemiBold
               text: ML.decode(mt.dec) || " " }
        Grid {
            x: 0; y: 380; columns: 3; spacing: 12
            Btn { width: 274; height: 140; size: 60; label: "•"; onClicked: mt.addDot(".") }
            Btn { width: 274; height: 140; size: 60; label: "–"; onClicked: mt.addDot("-") }
            Btn { width: 274; height: 140; size: 30; label: root.t("Letter gap"); onClicked: mt.addLetterGap() }
            Btn { width: 274; height: 140; size: 30; label: root.t("Word gap /"); onClicked: mt.addWordGap() }
            Btn { width: 274; height: 140; size: 30; label: root.t("Undo"); dim: mt.dec.length === 0; onClicked: mt.undo() }
            Btn { width: 274; height: 140; size: 30; label: root.t("Clear"); dim: mt.dec.length === 0; onClicked: mt.dec = "" }
        }
        Caps { x: 4; y: 800; width: 850; wrapMode: Text.WordWrap; color: "#777"
               text: root.t("Dot is short, dash is long. Tap Letter gap after each letter and Word gap between words.") }
    }

    // ----- train -----
    Item {
        visible: mt.mode === "train"
        anchors.top: bar.bottom; anchors.topMargin: 24; width: 858; height: 1200
        Caps { x: 4; y: 0; text: root.t("RIGHT %1 OF %2   ·   STREAK %3", mt.hits, mt.asked, mt.streak); color: "#555" }
        Rectangle { x: 0; y: 50; width: 858; height: 230; radius: 16; border.width: 3; border.color: "black"; color: "white"
            Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(110); font.weight: Font.DemiBold
                   text: mt.q ? ML.toSym(mt.q.code) : "" ; color: root.blue } }
        Caps { x: 4; y: 300; text: root.t("WHICH LETTER?"); color: "#777" }
        Grid {
            x: 0; y: 340; columns: 2; spacing: 16
            Repeater {
                model: mt.q ? mt.q.opts : []
                Rectangle {
                    readonly property string opt: modelData
                    width: 421; height: 150; radius: 14; border.width: 4
                    border.color: mt.answer === "" ? "black" : (opt === mt.q.ch ? root.green : (opt === mt.answer ? root.accent : "#bbb"))
                    color: mt.answer === "" ? "white" : (opt === mt.q.ch ? "#d6eedc" : (opt === mt.answer ? "#f7d0d2" : "white"))
                    Serif { anchors.centerIn: parent; text: opt; font.pixelSize: root.fs(100); font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; onClicked: mt.pick(opt) }
                }
            }
        }
        Caps { x: 4; y: 680; width: 850; visible: mt.answer !== ""; wrapMode: Text.WordWrap; color: mt.q && mt.answer === mt.q.ch ? root.green : root.accent
               text: mt.q && mt.answer === mt.q.ch ? root.t("Correct.") : (mt.q ? root.t("Not quite. It was %1.", mt.q.ch) : "") ; font.pixelSize: root.fs(24) }
        Btn { x: 0; y: 740; width: 858; height: 120; size: 36; filled: mt.answer !== ""; dim: mt.answer === ""; label: root.t("Next ›")
              onClicked: if (mt.answer !== "") mt.newQ() }
        Row {
            x: 0; y: 920; spacing: 16
            Btn { width: 421; height: 96; size: 28; label: root.t("Letters A–Z"); filled: mt.pool === "letters"; onClicked: { mt.pool = "letters"; mt.newQ() } }
            Btn { width: 421; height: 96; size: 28; label: root.t("Digits 0–9"); filled: mt.pool === "digits"; onClicked: { mt.pool = "digits"; mt.newQ() } }
        }
        Caps { x: 4; y: 1060; width: 850; wrapMode: Text.WordWrap; color: "#777"; text: root.t("Tap the letter that matches the pattern. Dots are short, dashes long. Your best streak is saved.") }
    }

    // ----- signal -----
    Item {
        visible: mt.mode === "signal"
        anchors.top: bar.bottom; anchors.topMargin: 24; width: 858; height: 1000
        Caps { x: 4; y: 0; text: root.t("MESSAGE (TYPE BELOW)"); color: "#777" }
        Text { x: 0; y: 34; width: 858; height: 110; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(52)
               text: kb.text.length ? kb.text : root.t("Type a short message") ; color: kb.text.length ? "black" : "#999" }
        Rectangle {
            x: 329; y: 170; width: 200; height: 200; radius: 100; border.width: 4; border.color: "black"
            color: mt.lit ? "black" : "white"
        }
        Caps { x: 0; y: 390; width: 858; horizontalAlignment: Text.AlignHCenter
               text: mt.sending ? root.t("SENDING. WATCH THE FRONT LIGHT") : (mt.prevLight < 0 ? root.t("NO FRONT LIGHT FOUND. THE CIRCLE SHOWS THE SIGNAL") : root.t("READY")) ; color: mt.sending ? root.accent : "#555" }
        Row {
            x: 0; y: 450; spacing: 16
            Btn { width: 421; height: 120; size: 36; filled: true; dim: mt.sending || !kb.text.trim().length; label: root.t("Send"); onClicked: mt.startSignal() }
            Btn { width: 421; height: 120; size: 36; dim: !mt.sending; label: root.t("Stop"); onClicked: mt.stopSignal() }
        }
        Caps { x: 4; y: 610; width: 850; wrapMode: Text.WordWrap; color: "#777"
               text: root.t("Dots are short flashes and dashes are long. The front light is restored to its previous level when the message ends or you leave.") }
    }

    // ----- keyboard for encode and signal -----
    Keyboard {
        id: kb
        visible: mt.mode === "encode" || mt.mode === "signal"
        anchors.bottom: parent.bottom
        onEnter: { }
        onHide: { }
    }
}
