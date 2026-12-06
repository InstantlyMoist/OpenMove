import QtQuick
Item {
    id: hn
    property int n: 4
    property var pegs: [[], [], []]
    property int sel: -1
    property int moves: 0
    property var best: ({})
    readonly property int minMoves: Math.pow(2, n) - 1
    readonly property bool solved: pegs[2].length === n
    function reset() { var a = []; for (var i = n; i >= 1; i--) a.push(i); pegs = [a, [], []]; sel = -1; moves = 0 }
    function tap(p) {
        if (solved) return
        if (sel < 0) { if (pegs[p].length) sel = p; return }
        if (sel === p) { sel = -1; return }
        var s = pegs[sel], t = pegs[p]
        if (t.length && t[t.length - 1] < s[s.length - 1]) { sel = -1; return }
        var np = [pegs[0].slice(), pegs[1].slice(), pegs[2].slice()]
        np[p].push(np[sel].pop()); pegs = np; sel = -1; moves++
        if (solved) { var o = JSON.parse(JSON.stringify(best)), k = String(n)
            if (!o[k] || moves < o[k]) { o[k] = moves; best = o; sys.writeData("hanoi", JSON.stringify(o)) } }
    }
    Component.onCompleted: { try { best = JSON.parse(sys.readData("hanoi") || "{}") } catch (e) {} reset() }
    AppHeader { id: hd; title: "Tower of Hanoi"; note: hn.moves + " MOVES · MIN " + hn.minMoves + (hn.best[String(hn.n)] ? " · BEST " + hn.best[String(hn.n)] : "") }
    Rectangle { id: box; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; height: 760; radius: 20; color: "white"; border.color: "black"; border.width: 4
        Repeater { model: 3
            Item { id: col; readonly property int pi: index; x: 12 + index * 278; y: 0; width: 278; height: 760
                Rectangle { x: 139 - 9; y: 90; width: 18; height: 590; radius: 6; color: hn.sel === col.pi ? root.blue : "#444" }
                Rectangle { x: 14; y: 680; width: 250; height: 14; radius: 5; color: "black" }
                Repeater { model: hn.pegs[col.pi]
                    Rectangle { readonly property int lvl: index
                        width: 60 + modelData * (190 / hn.n); height: Math.min(64, 560 / hn.n - 4); radius: 10
                        x: 139 - width / 2; y: 680 - (lvl + 1) * (height + 4)
                        color: ["#f7d0d2", "#fbe8bf", "#d6eedc", "#cfe0f7", "#f7d0d2", "#fbe8bf", "#d6eedc", "#cfe0f7"][modelData - 1]
                        border.color: hn.sel === col.pi && lvl === hn.pegs[col.pi].length - 1 ? root.blue : "black"
                        border.width: hn.sel === col.pi && lvl === hn.pegs[col.pi].length - 1 ? 7 : 3
                        Text { anchors.centerIn: parent; text: modelData; font.family: "Noto Sans"; font.pixelSize: 28; font.weight: Font.DemiBold } } }
                Text { y: 704; width: 278; horizontalAlignment: Text.AlignHCenter; text: ["A", "B", "C"][index]; font.family: "Noto Sans"; font.pixelSize: 34; font.weight: Font.DemiBold
                       color: index === 2 ? root.green : "black" }
                MouseArea { anchors.fill: parent; onClicked: hn.tap(col.pi) } } }
    }
    Serif { id: msg; anchors.top: box.bottom; anchors.topMargin: 26; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 48; font.weight: Font.DemiBold
            color: hn.solved ? root.green : "black"
            text: hn.solved ? (hn.moves === hn.minMoves ? "Perfect: " + hn.moves + " moves!" : "Solved in " + hn.moves + " moves") : (hn.sel >= 0 ? "Now tap the target peg" : "Move the tower to peg C") }
    Row { anchors.top: msg.bottom; anchors.topMargin: 30; spacing: 12
        Repeater { model: [3, 4, 5, 6, 7, 8]
            Btn { width: 128; label: modelData; filled: hn.n === modelData; onClicked: { hn.n = modelData; hn.reset() } } } }
    Btn { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 360; label: "Restart"; onClicked: hn.reset() }
}
