import QtQuick
import "Handwriting.js" as HW
// On-screen keyboard. Edits `text`; emits enter().
Item {
    id: kb
    property string text: ""
    Component.onCompleted: { HW.attach(sys); if (visible) root.activeKeyboard = kb }
    property bool shift: true                 // capitalise the next letter
    property bool caps: false
    property bool symbols: false
    property int sp: 0                        // symbols page: 0 = 123, 1 = #+=, 2 = superscripts x², 3 = subscripts x₂
    onSymbolsChanged: sp = 0
    signal enter
    signal hide
    // Settings › Keyboard & input: input.layout (qwerty|azerty|qwertz), input.numberRow, input.keyHeight (normal|large),
    // input.handwriting (adds a "write" key: draw one character at a time, recognised offline)
    readonly property string layout: root.setting("input.layout", "qwerty")
    readonly property bool numRow: root.setting("input.numberRow", false) === true
    readonly property int kh: root.setting("input.keyHeight", "normal") === "large" ? 116 : 104
    readonly property bool hwOn: root.setting("input.handwriting", false) === true
    property bool writing: false
    property bool hwDigits: false
    width: 858; height: 4 * kh + 3 * 10 + (numRow && !symbols && !writing ? 84 + 10 : 0)
    // at the bottom of its parent unless the page places it (anchors, y, or a Column)
    y: parent ? parent.height - height : 0
    readonly property var layouts: ({
        qwerty: [["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"], ["a", "s", "d", "f", "g", "h", "j", "k", "l"], ["z", "x", "c", "v", "b", "n", "m"]],
        azerty: [["a", "z", "e", "r", "t", "y", "u", "i", "o", "p"], ["q", "s", "d", "f", "g", "h", "j", "k", "l", "m"], ["w", "x", "c", "v", "b", "n"]],
        qwertz: [["q", "w", "e", "r", "t", "z", "u", "i", "o", "p"], ["a", "s", "d", "f", "g", "h", "j", "k", "l"], ["y", "x", "c", "v", "b", "n", "m"]] })
    readonly property var letters: layouts[layout] || layouts.qwerty
    readonly property var syms: [["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"], ["-", "/", ":", ";", "(", ")", "=", "&", "\"", "€"], [".", ",", "?", "!", "'", "@", "#"]]
    readonly property var syms2: [["[", "]", "{", "}", "#", "%", "^", "*", "+", "="], ["_", "\\", "|", "~", "<", ">", "$", "£", "¥", "•"], [".", ",", "?", "!", "'", "@", "&"]]
    readonly property var syms3: [["⁰", "¹", "²", "³", "⁴", "⁵", "⁶", "⁷", "⁸", "⁹"], ["⁺", "⁻", "⁼", "⁽", "⁾", "ⁿ", "ⁱ", "ˣ", "ʸ", "ᵃ"], ["°", "→", "×", "·", "±", "Δ", "µ"]]
    readonly property var syms4: [["₀", "₁", "₂", "₃", "₄", "₅", "₆", "₇", "₈", "₉"], ["₊", "₋", "₌", "₍", "₎", "ₙ", "ᵢ", "ₓ", "ₐ", "ₑ"], ["°", "→", "×", "·", "±", "Δ", "µ"]]
    readonly property var symPages: [syms, syms2, syms3, syms4]
    readonly property var symNext: ["#+=", "x²", "x₂", "123"]      // label of the key that goes to the next symbols page
    // The cursor: `cur` is where letters go in and where backspace deletes (0..text.length). It follows the end of the
    // text whenever a page sets `text` itself (open, clear, switch field); the ◀ ▶ keys and a tap on the edit line
    // move it. While it is not at the end, an edit line with the caret appears above the keyboard.
    property int cur: 0
    property bool secret: false                // a password: the edit line shows dots
    property bool own: false
    onTextChanged: if (!own) cur = text.length
    function edit(t, c) { own = true; text = t; own = false; cur = Math.max(0, Math.min(c, text.length)) }
    function move(d) { cur = Math.max(0, Math.min(text.length, cur + d)) }
    function type(ch) {
        var c = (shift || caps) && !symbols ? ch.toUpperCase() : ch
        edit(text.slice(0, cur) + c + text.slice(cur), cur + c.length)
        if (shift && !caps) shift = false
        if (symbols && (ch === "." || ch === "?" || ch === "!")) symbols = false
        if (ch === " " && /[.?!] $/.test(text.slice(0, cur))) shift = true      // a new sentence; not inside "site.com"
    }
    function back() { if (cur > 0) edit(text.slice(0, cur - 1) + text.slice(cur), cur - 1); if (!text.length) shift = true }
    // a hardware keyboard (Bluetooth/USB, keys.cpp) types into the keyboard that is showing; it does its own Shift
    function insertRaw(ch) { edit(text.slice(0, cur) + ch + text.slice(cur), cur + ch.length); shift = false }
    onVisibleChanged: if (visible) { cur = text.length; root.activeKeyboard = kb } else if (root.activeKeyboard === kb) root.activeKeyboard = null
    Component.onDestruction: if (root.activeKeyboard === kb) root.activeKeyboard = null
    Timer { id: rep; interval: 120; repeat: true; onTriggered: kb.back() }
    Timer { id: mrep; property int dir: 0; interval: 120; repeat: true; onTriggered: kb.move(dir) }
    // edit line: only while the cursor is inside the text; tap it to put the cursor there
    Rectangle {
        id: editLine
        visible: kb.cur < kb.text.length
        x: 0; y: -height - 8; width: 858; height: 84; radius: 14; color: "white"; border.width: 3; border.color: "black"
        TextInput {
            id: eli
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; verticalAlignment: TextInput.AlignVCenter
            readOnly: true; activeFocusOnPress: false; selectByMouse: false; clip: true; cursorVisible: false
            font.family: root.serif; font.pixelSize: root.fs(40); text: kb.text; cursorPosition: kb.cur
            echoMode: kb.secret ? TextInput.Password : TextInput.Normal
        }
        Rectangle { id: caret; width: 4; color: "black"; height: eli.positionToRectangle(kb.cur).height
                    x: eli.x + eli.positionToRectangle(kb.cur).x; y: eli.y + eli.positionToRectangle(kb.cur).y }
        MouseArea { anchors.fill: parent; onClicked: (m) => kb.cur = eli.positionAt(m.x - eli.x, 0) }
    }
    Column {
        spacing: 10
        Row { visible: kb.numRow && !kb.symbols && !kb.writing; spacing: 8; height: visible ? 84 : 0
            Repeater { model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
                Rectangle { width: 78; height: 84; radius: 14; color: nma.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                    Text { anchors.centerIn: parent; text: modelData; font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(36) }
                    MouseArea { id: nma; anchors.fill: parent; onClicked: kb.type(modelData) } } } }
        Repeater { model: kb.writing ? [] : kb.symbols ? kb.symPages[kb.sp] : kb.letters
            Row { id: keyRow; readonly property int ri: index; spacing: 8; x: Math.max(0, (858 - implicitWidth) / 2)
                Item { visible: parent.ri === 2; width: 122; height: kb.kh
                    Rectangle { anchors.fill: parent; radius: 14; color: kb.caps ? "black" : kb.shift && !kb.symbols ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: kb.symbols ? kb.symNext[kb.sp] : "↑"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(kb.symbols ? 30 : 40); color: kb.caps ? "white" : "black" } }
                    MouseArea { anchors.fill: parent; onClicked: { if (kb.symbols) { kb.sp = (kb.sp + 1) % 4; return } if (kb.caps) { kb.caps = false; kb.shift = false } else if (kb.shift) kb.caps = true; else kb.shift = true } } }
                Repeater { model: modelData
                    Rectangle { width: 78; height: kb.kh; radius: 14; color: ma.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: (kb.shift || kb.caps) && !kb.symbols ? modelData.toUpperCase() : modelData; font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(kb.symbols && kb.sp >= 2 && keyRow.ri < 2 ? 60 : 40) }
                        MouseArea { id: ma; anchors.fill: parent; onClicked: kb.type(modelData) } } }
                Item { visible: parent.ri === 2; width: 122; height: kb.kh
                    Rectangle { anchors.fill: parent; radius: 14; color: bk.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: "←"; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(40) } }
                    MouseArea { id: bk; anchors.fill: parent; onPressed: kb.back(); onPressAndHold: rep.start(); onReleased: rep.stop(); onCanceled: rep.stop() } }
            } }
        Rectangle {                                   // write mode: one character at a time, recognised offline
            id: pad
            visible: kb.writing; width: 858; height: visible ? 3 * kb.kh + 20 : 0
            radius: 14; border.width: 3; border.color: "black"; color: "white"
            property var strokes: []
            function clear() { strokes = []; ink.requestPaint() }
            function finish() {
                var r = HW.recognize(strokes, width, kb.hwDigits)
                clear()
                if (r.ch === "\b") kb.back()
                else if (r.ch !== "") kb.type(r.ch)
            }
            Timer { id: settle; interval: 700; onTriggered: pad.finish() }
            Canvas {
                id: ink; anchors.fill: parent
                onPaint: {
                    var c = getContext("2d"); c.reset()
                    c.lineWidth = 7; c.lineCap = "round"; c.lineJoin = "round"; c.strokeStyle = "black"
                    for (var i = 0; i < pad.strokes.length; i++) {
                        var s = pad.strokes[i]
                        c.beginPath(); c.moveTo(s[0].x, s[0].y)
                        if (s.length === 1) c.lineTo(s[0].x + 0.1, s[0].y)
                        for (var k = 1; k < s.length; k++) c.lineTo(s[k].x, s[k].y)
                        c.stroke()
                    }
                }
            }
            Text { anchors.centerIn: parent; visible: pad.strokes.length === 0; horizontalAlignment: Text.AlignHCenter; color: "#999"
                   font.family: root.sans; font.pixelSize: root.fs(28); lineHeight: 1.3
                   text: (kb.hwDigits ? root.t("Write one digit") : root.t("Write one letter")) + "\n" + root.t("then pause") + "\n" + root.t("Swipe right: space   Swipe left: delete") }
            MouseArea {
                anchors.fill: parent
                onPressed: (m) => { settle.stop(); pad.strokes.push([{ x: m.x, y: m.y }]); ink.requestPaint() }
                onPositionChanged: (m) => { var s = pad.strokes[pad.strokes.length - 1]; if (s) { s.push({ x: m.x, y: m.y }); ink.requestPaint() } }
                onReleased: settle.restart()
            }
            Btn { x: parent.width - width - 10; y: 10; width: 150; height: 76; size: 30; label: kb.hwDigits ? "123" : "abc"; filled: true
                  onClicked: { kb.hwDigits = !kb.hwDigits; pad.clear(); settle.stop() } }
        }
        Row { spacing: 8
            Btn { width: 100; height: kb.kh; size: 30; label: kb.symbols ? "abc" : "123"; onClicked: kb.symbols = !kb.symbols }
            Btn { width: 66; height: kb.kh; size: 40; label: "↓"; onClicked: kb.hide() }
            Btn { visible: !kb.hwOn; width: visible ? 66 : 0; height: kb.kh; size: 40; label: ","; onClicked: kb.type(",") }
            Btn { visible: kb.hwOn; width: visible ? 66 : 0; height: kb.kh; size: 36; label: kb.writing ? "⌨" : "✎"; filled: kb.writing
                  onClicked: { kb.writing = !kb.writing; kb.symbols = false; pad.clear(); settle.stop() } }
            Btn { width: 202; height: kb.kh; size: 26; label: root.t("space"); onClicked: kb.type(" ") }
            Btn { width: 66; height: kb.kh; size: 40; label: "."; onClicked: { kb.type("."); kb.shift = true } }
            Item { width: 78; height: kb.kh
                Rectangle { anchors.fill: parent; radius: 14; color: lk.pressed ? "#ddd" : "white"; border.width: 3; border.color: kb.cur > 0 ? "black" : "#bbb"
                    Text { anchors.centerIn: parent; text: "◀"; font.family: root.sans; font.pixelSize: root.fs(32); color: kb.cur > 0 ? "black" : "#aaa" } }
                MouseArea { id: lk; anchors.fill: parent; onPressed: kb.move(-1); onPressAndHold: { mrep.dir = -1; mrep.start() } onReleased: mrep.stop(); onCanceled: mrep.stop() } }
            Item { width: 78; height: kb.kh
                Rectangle { anchors.fill: parent; radius: 14; color: rk.pressed ? "#ddd" : "white"; border.width: 3; border.color: kb.cur < kb.text.length ? "black" : "#bbb"
                    Text { anchors.centerIn: parent; text: "▶"; font.family: root.sans; font.pixelSize: root.fs(32); color: kb.cur < kb.text.length ? "black" : "#aaa" } }
                MouseArea { id: rk; anchors.fill: parent; onPressed: kb.move(1); onPressAndHold: { mrep.dir = 1; mrep.start() } onReleased: mrep.stop(); onCanceled: mrep.stop() } }
            Btn { width: 146; height: kb.kh; size: 30; label: root.t("Send"); filled: kb.text.trim().length > 0; onClicked: kb.enter() } }
    }
}
