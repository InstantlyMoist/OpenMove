import QtQuick
Item {
    id: mj
    // 20 tile faces, 4 of each: three coloured number suits 1–6 + two symbol rows
    readonly property var faces: ["1", "2", "3", "4", "5", "6", "1", "2", "3", "4", "5", "6", "★", "♪", "♠", "♥", "♦", "♣", "●", "■"]
    readonly property var faceColor: ["#d4141c", "#d4141c", "#d4141c", "#d4141c", "#d4141c", "#d4141c", "#1f5fbf", "#1f5fbf", "#1f5fbf", "#1f5fbf", "#1f5fbf", "#1f5fbf",
                                      "#e09a00", "#8e44ad", "#222", "#d4141c", "#d4141c", "#222", "#178a3c", "#1f5fbf"]
    property var tiles: []                    // {l, r, c, f, gone}
    property int sel: -1
    property int hintA: -1
    property int hintB: -1
    property int pairs: 0
    readonly property real tw: 136
    readonly property real th: 150
    function layout() { var p = []
        for (var r = 0; r < 8; r++) for (var c = 0; c < 6; c++) p.push({ l: 0, r: r, c: c })
        for (r = 1; r < 7; r++) for (c = 1; c < 5; c++) p.push({ l: 1, r: r, c: c })
        for (r = 2; r < 6; r++) for (c = 2; c < 4; c++) p.push({ l: 2, r: r, c: c })
        return p }                             // 48 + 24 + 8 = 80
    function covered(t, list) { return list.some(function(o) { return !o.gone && o.l === t.l + 1 && o.r === t.r && o.c === t.c }) }
    function sideFree(t, list) { var remaining = list.some(function(o) { return !o.gone && o.l === t.l && o.r === t.r && o.c === t.c - 1 }),
                                     right = list.some(function(o) { return !o.gone && o.l === t.l && o.r === t.r && o.c === t.c + 1 }); return !remaining || !right }
    function free(t, list) { return !t.gone && !covered(t, list) && sideFree(t, list) }
    function deal(positions) {                // assign faces by reverse-removing free pairs, so a solution exists
        for (var tries = 0; tries < 50; tries++) {
            var ps = positions.map(function(p) { return { l: p.l, r: p.r, c: p.c, f: -1, gone: false } })
            var bag = []; for (var k = 0; k < ps.length / 2; k++) bag.push(k % 20)
            for (var i = bag.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = bag[i]; bag[i] = bag[j]; bag[j] = t }
            var ok = true
            for (var b = 0; b < bag.length; b++) {
                var fr = ps.filter(function(x) { return mj.free(x, ps) })
                if (fr.length < 2) { ok = false; break }
                var a = fr.splice(Math.floor(Math.random() * fr.length), 1)[0], c2 = fr[Math.floor(Math.random() * fr.length)]
                a.f = bag[b]; c2.f = bag[b]; a.gone = true; c2.gone = true
            }
            if (ok) { ps.forEach(function(x) { x.gone = false }); return ps }
        }
        return null
    }
    function newGame() { tiles = deal(layout()); sel = -1; pairs = 0; hintA = hintB = -1 }
    function shuffleLeft() { var rest = tiles.filter(function(t) { return !t.gone }); var d = deal(rest); if (!d) return
        var all = tiles.map(function(t) { return t.gone ? t : null }).filter(function(t) { return t }); tiles = all.concat(d); sel = -1; hintA = hintB = -1 }
    function tap(i) {
        var t = tiles[i]; if (!free(t, tiles)) return
        hintA = hintB = -1
        if (sel < 0 || sel === i) { sel = sel === i ? -1 : i; return }
        if (tiles[sel].f === t.f) { var a = tiles.slice(); a[sel] = Object.assign({}, a[sel], { gone: true }); a[i] = Object.assign({}, a[i], { gone: true }); tiles = a; sel = -1; pairs++ }
        else sel = i
    }
    function hint() { var fr = []; tiles.forEach(function(t, i) { if (mj.free(t, mj.tiles)) fr.push(i) })
        for (var a = 0; a < fr.length; a++) for (var b = a + 1; b < fr.length; b++) if (tiles[fr[a]].f === tiles[fr[b]].f) { hintA = fr[a]; hintB = fr[b]; return } hintA = hintB = -2 }
    readonly property int remaining: tiles.filter(function(t) { return !t.gone }).length
    readonly property bool stuck: { if (!remaining) return false; var fr = tiles.filter(function(t) { return mj.free(t, mj.tiles) }), seen = {}
        for (var i = 0; i < fr.length; i++) { if (seen[fr[i].f]) return false; seen[fr[i].f] = true } return true }
    Component.onCompleted: newGame()
    AppHeader { id: hd; title: "Mahjong Solitaire"; note: mj.remaining + " TILES LEFT" }
    Item {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 8 * mj.th + 30
        Repeater { model: mj.tiles
            Rectangle {
                visible: !modelData.gone
                readonly property bool isFree: mj.free(modelData, mj.tiles)
                x: modelData.c * (mj.tw + 4) + 16 - modelData.l * 12; y: modelData.r * (mj.th + 4) + 26 - modelData.l * 14; z: modelData.l
                width: mj.tw; height: mj.th; radius: 12
                color: mj.sel === index ? "#fff0b3" : (mj.hintA === index || mj.hintB === index) ? "#dcefe1" : modelData.l === 2 ? "#ffffff" : modelData.l === 1 ? "#f6f6f6" : "#ececec"
                border.width: mj.sel === index ? 6 : 3; border.color: mj.sel === index ? root.amber : isFree ? "black" : "#aaa"
                Rectangle { anchors.left: parent.right; anchors.top: parent.top; anchors.topMargin: 6; width: 5 + modelData.l * 5; height: parent.height - 6; color: ["#999", "#666", "#333"][modelData.l] }
                Rectangle { anchors.top: parent.bottom; anchors.left: parent.left; anchors.leftMargin: 6; height: 5 + modelData.l * 5; width: parent.width + modelData.l * 5; color: ["#999", "#666", "#333"][modelData.l] }
                Row { x: 8; y: 8; spacing: 4; visible: modelData.l > 0
                    Repeater { model: modelData.l; Rectangle { width: 10; height: 10; radius: 5; color: "#888" } } }
                Text { anchors.centerIn: parent; text: mj.faces[modelData.f] || ""; color: mj.faceColor[modelData.f] || "black"; opacity: parent.isFree ? 1 : 0.6
                       font.family: modelData.f < 12 ? "EB Garamond" : "DejaVu Sans"; font.weight: Font.DemiBold; font.pixelSize: modelData.f < 12 ? 90 : 70 }
                MouseArea { anchors.fill: parent; onClicked: mj.tap(index) } } }
    }
    Serif { anchors.bottom: ctl.top; anchors.bottomMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 40; font.weight: Font.DemiBold
            color: mj.remaining === 0 ? root.green : mj.stuck || mj.hintA === -2 ? root.accent : "#777"
            text: mj.remaining === 0 ? "Cleared!" : mj.stuck ? "No pairs remaining · shuffle" : "Match free tiles (nothing on top, a free side)" }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 274; label: "Hint"; onClicked: mj.hint() }
        Btn { width: 274; label: "Shuffle"; filled: mj.stuck; onClicked: mj.shuffleLeft() }
        Btn { width: 274; label: "New game"; filled: mj.remaining === 0; onClicked: mj.newGame() } }
}
