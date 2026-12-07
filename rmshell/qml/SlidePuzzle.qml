import QtQuick
Item {
    id: sp
    property int n: 4
    property var t: []
    property int moves: 0
    property double started: 0
    property int secs: 0
    property var best: ({})
    readonly property bool solved: t.length === n * n && t.every(function(v, i) { return v === (i + 1) % (n * n) })
    function shuffle() {
        var a = []; for (var i = 1; i < n * n; i++) a.push(i); a.push(0)
        var blank = n * n - 1, prev = -1
        for (var k = 0; k < 400 * n; k++) {
            var r = Math.floor(blank / n), c = blank % n, opts = []
            if (r > 0) opts.push(blank - n); if (r < n - 1) opts.push(blank + n); if (c > 0) opts.push(blank - 1); if (c < n - 1) opts.push(blank + 1)
            opts = opts.filter(function(o) { return o !== prev }); var p = opts[Math.floor(Math.random() * opts.length)]
            a[blank] = a[p]; a[p] = 0; prev = blank; blank = p
        }
        t = a; moves = 0; started = 0; secs = 0
    }
    function tap(i) {
        if (solved) return
        var b = t.indexOf(0), r = Math.floor(i / n), c = i % n, br = Math.floor(b / n), bc = b % n
        if (r !== br && c !== bc) return
        var a = t.slice(), step = r === br ? (c < bc ? -1 : 1) : (r < br ? -n : n)
        for (var k = b; k !== i; k += step) { a[k] = a[k + step]; moves++ }
        a[i] = 0; t = a
        if (!started) started = Date.now()
        if (solved) { secs = Math.round((Date.now() - started) / 1000); var key = String(n), o = JSON.parse(JSON.stringify(best))
            if (!o[key] || moves < o[key]) { o[key] = moves; best = o; sys.writeData("slide", JSON.stringify(o)) } }
    }
    Timer { interval: 1000; repeat: true; running: sp.started > 0 && !sp.solved && root.setting("games.liveTimer", true) !== false; onTriggered: sp.secs = Math.round((Date.now() - sp.started) / 1000) }
    Component.onCompleted: { try { best = JSON.parse(sys.readData("slide") || "{}") } catch (e) {} shuffle() }
    AppHeader { id: hd; title: "Slide Puzzle"; note: sp.moves + " MOVES" + ((sp.solved || root.setting("games.liveTimer", true) !== false) ? " · " + sp.secs + " S" : "") + (sp.best[String(sp.n)] ? " · BEST " + sp.best[String(sp.n)] : "") }
    Rectangle {
        id: box; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; height: 858; radius: 20; color: "black"
        Repeater { model: sp.t
            Rectangle { visible: modelData !== 0
                readonly property real sz: (858 - 12 - (sp.n - 1) * 8) / sp.n
                x: 6 + (index % sp.n) * (sz + 8); y: 6 + Math.floor(index / sp.n) * (sz + 8); width: sz; height: sz; radius: 14
                color: modelData === index + 1 ? "white" : "#e2e2e2"
                Text { anchors.centerIn: parent; text: modelData; font.family: "EB Garamond"; font.pixelSize: parent.sz * 0.5; font.weight: Font.DemiBold
                       color: modelData === index + 1 ? root.green : "#333" }
                MouseArea { anchors.fill: parent; onClicked: sp.tap(index) } } }
    }
    Serif { anchors.top: box.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 54; font.weight: Font.DemiBold
            color: sp.solved ? "#178a3c" : "black"; text: sp.solved ? "Solved in " + sp.moves + " moves" : "Slide the tiles into order" }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Repeater { model: [3, 4, 5]
            Btn { width: 180; label: modelData + "×" + modelData; filled: sp.n === modelData; onClicked: { sp.n = modelData; sp.shuffle() } } }
        Btn { width: 264; label: "Shuffle"; onClicked: sp.shuffle() } }
}
