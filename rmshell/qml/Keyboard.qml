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
    width: 858; height: 4 * 104 + 3 * 10
    readonly property var letters: [["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"], ["a", "s", "d", "f", "g", "h", "j", "k", "l"], ["z", "x", "c", "v", "b", "n", "m"]]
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
        Repeater { model: kb.symbols ? kb.syms : kb.letters
            Row { readonly property int ri: index; spacing: 8; x: ri === 1 ? 43 : 0
                Item { visible: parent.ri === 2; width: 122; height: 104
                    Rectangle { anchors.fill: parent; radius: 14; color: kb.caps ? "black" : kb.shift && !kb.symbols ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: kb.symbols ? "" : "↑"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 40; color: kb.caps ? "white" : "black" } }
                    MouseArea { anchors.fill: parent; enabled: !kb.symbols; onClicked: { if (kb.caps) { kb.caps = false; kb.shift = false } else if (kb.shift) kb.caps = true; else kb.shift = true } } }
                Repeater { model: modelData
                    Rectangle { width: 78; height: 104; radius: 14; color: ma.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: (kb.shift || kb.caps) && !kb.symbols ? modelData.toUpperCase() : modelData; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 40 }
                        MouseArea { id: ma; anchors.fill: parent; onClicked: kb.type(modelData) } } }
                Item { visible: parent.ri === 2; width: 122; height: 104
                    Rectangle { anchors.fill: parent; radius: 14; color: bk.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: "←"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 40 } }
                    MouseArea { id: bk; anchors.fill: parent; onPressed: kb.back(); onPressAndHold: rep.start(); onReleased: rep.stop(); onCanceled: rep.stop() } }
            } }
        Row { spacing: 8
            Btn { width: 130; height: 104; size: 30; label: kb.symbols ? "abc" : "123"; onClicked: kb.symbols = !kb.symbols }
            Btn { width: 78; height: 104; size: 40; label: "↓"; onClicked: kb.hide() }
            Btn { width: 78; height: 104; size: 40; label: ","; onClicked: kb.type(",") }
            Btn { width: 262; height: 104; size: 26; label: "space"; onClicked: kb.type(" ") }
            Btn { width: 78; height: 104; size: 40; label: "."; onClicked: { kb.type("."); kb.shift = true } }
            Btn { width: 192; height: 104; size: 30; label: "Send"; filled: kb.text.trim().length > 0; onClicked: kb.enter() } }
    }
}
