import QtQuick
// On-screen keyboard. Edits `text`; emits enter().
Item {
    id: kb
    property string text: ""
    property bool shift: true                 // capitalise the next letter
    property bool caps: false
    property bool symbols: false
    signal enter
    signal hide
    // Settings › Keyboard & input: input.layout (qwerty|azerty|qwertz), input.numberRow, input.keyHeight (normal|large)
    readonly property string layout: root.setting("input.layout", "qwerty")
    readonly property bool numRow: root.setting("input.numberRow", false) === true
    readonly property int kh: root.setting("input.keyHeight", "normal") === "large" ? 116 : 104
    width: 858; height: 4 * kh + 3 * 10 + (numRow && !symbols ? 84 + 10 : 0)
    readonly property var layouts: ({
        qwerty: [["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"], ["a", "s", "d", "f", "g", "h", "j", "k", "l"], ["z", "x", "c", "v", "b", "n", "m"]],
        azerty: [["a", "z", "e", "r", "t", "y", "u", "i", "o", "p"], ["q", "s", "d", "f", "g", "h", "j", "k", "l", "m"], ["w", "x", "c", "v", "b", "n"]],
        qwertz: [["q", "w", "e", "r", "t", "z", "u", "i", "o", "p"], ["a", "s", "d", "f", "g", "h", "j", "k", "l"], ["y", "x", "c", "v", "b", "n", "m"]] })
    readonly property var letters: layouts[layout] || layouts.qwerty
    readonly property var syms: [["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"], ["-", "/", ":", ";", "(", ")", "€", "&", "\""], [".", ",", "?", "!", "'", "@", "#"]]
    function type(ch) {
        var c = (shift || caps) && !symbols ? ch.toUpperCase() : ch
        text += c; if (shift && !caps) shift = false
        if (symbols && (ch === "." || ch === "?" || ch === "!")) { symbols = false; shift = true }
    }
    function back() { text = text.slice(0, -1); if (!text.length) shift = true }
    Timer { id: rep; interval: 120; repeat: true; onTriggered: kb.back() }
    Column {
        spacing: 10
        Row { visible: kb.numRow && !kb.symbols; spacing: 8; height: visible ? 84 : 0
            Repeater { model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
                Rectangle { width: 78; height: 84; radius: 14; color: nma.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                    Text { anchors.centerIn: parent; text: modelData; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 36 }
                    MouseArea { id: nma; anchors.fill: parent; onClicked: kb.type(modelData) } } } }
        Repeater { model: kb.symbols ? kb.syms : kb.letters
            Row { readonly property int ri: index; spacing: 8; x: Math.max(0, (858 - implicitWidth) / 2)
                Item { visible: parent.ri === 2; width: 122; height: kb.kh
                    Rectangle { anchors.fill: parent; radius: 14; color: kb.caps ? "black" : kb.shift && !kb.symbols ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: kb.symbols ? "" : "↑"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 40; color: kb.caps ? "white" : "black" } }
                    MouseArea { anchors.fill: parent; enabled: !kb.symbols; onClicked: { if (kb.caps) { kb.caps = false; kb.shift = false } else if (kb.shift) kb.caps = true; else kb.shift = true } } }
                Repeater { model: modelData
                    Rectangle { width: 78; height: kb.kh; radius: 14; color: ma.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: (kb.shift || kb.caps) && !kb.symbols ? modelData.toUpperCase() : modelData; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 40 }
                        MouseArea { id: ma; anchors.fill: parent; onClicked: kb.type(modelData) } } }
                Item { visible: parent.ri === 2; width: 122; height: kb.kh
                    Rectangle { anchors.fill: parent; radius: 14; color: bk.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: "←"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 40 } }
                    MouseArea { id: bk; anchors.fill: parent; onPressed: kb.back(); onPressAndHold: rep.start(); onReleased: rep.stop(); onCanceled: rep.stop() } }
            } }
        Row { spacing: 8
            Btn { width: 130; height: kb.kh; size: 30; label: kb.symbols ? "abc" : "123"; onClicked: kb.symbols = !kb.symbols }
            Btn { width: 78; height: kb.kh; size: 40; label: "↓"; onClicked: kb.hide() }
            Btn { width: 78; height: kb.kh; size: 40; label: ","; onClicked: kb.type(",") }
            Btn { width: 262; height: kb.kh; size: 26; label: "space"; onClicked: kb.type(" ") }
            Btn { width: 78; height: kb.kh; size: 40; label: "."; onClicked: { kb.type("."); kb.shift = true } }
            Btn { width: 192; height: kb.kh; size: 30; label: "Send"; filled: kb.text.trim().length > 0; onClicked: kb.enter() } }
    }
}
