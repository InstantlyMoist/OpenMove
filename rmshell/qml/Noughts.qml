import QtQuick
Item {
    id: ox
    property var b: ["", "", "", "", "", "", "", "", ""]
    property bool hard: true
    property var score: [0, 0, 0]          // you, draws, tablet
    property string result: ""
    readonly property var lines: [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
    function winner(g) { for (var i = 0; i < 8; i++) { var l = lines[i]; if (g[l[0]] && g[l[0]] === g[l[1]] && g[l[1]] === g[l[2]]) return g[l[0]] }
                         return g.indexOf("") < 0 ? "draw" : "" }
    function minimax(g, me) {
        var w = winner(g); if (w === "O") return { s: 1 }; if (w === "X") return { s: -1 }; if (w === "draw") return { s: 0 }
        var best = { s: me ? -2 : 2, i: -1 }
        for (var i = 0; i < 9; i++) if (!g[i]) { g[i] = me ? "O" : "X"; var r = minimax(g, !me).s; g[i] = ""
            if (me ? r > best.s : r < best.s) best = { s: r, i: i } }
        return best
    }
    function finish(w) { result = w; var s = score.slice(); s[w === "X" ? 0 : w === "draw" ? 1 : 2]++; score = s }
    function play(i) {
        if (b[i] || result) return
        var g = b.slice(); g[i] = "X"; var w = winner(g)
        if (!w) {
            var free = []; for (var k = 0; k < 9; k++) if (!g[k]) free.push(k)
            var mv = hard || Math.random() < 0.5 ? minimax(g.slice(), true).i : free[Math.floor(Math.random() * free.length)]
            g[mv] = "O"; w = winner(g)
        }
        b = g; if (w) finish(w)
    }
    function reset() { b = ["", "", "", "", "", "", "", "", ""]; result = "" }
    AppHeader { id: hd; title: "Noughts & Crosses" }
    Row {
        id: sc; anchors.top: hd.bottom; anchors.topMargin: 20; spacing: 0
        Repeater { model: [["YOU", 0], ["DRAWS", 1], ["TABLET", 2]]
            Column { width: 286
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: "#777" }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: ox.score[modelData[1]]; font.pixelSize: 70; font.weight: Font.DemiBold } } }
    }
    Grid {
        id: grid; anchors.top: sc.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; columns: 3; spacing: 10
        Repeater { model: 9
            Rectangle { width: 270; height: 270; color: "white"; border.width: 4; radius: 10
                Text { anchors.centerIn: parent; text: ox.b[index] === "X" ? "×" : ""
                       font.family: "Noto Sans"; font.pixelSize: 220; color: root.blue }
                Rectangle { visible: ox.b[index] === "O"; anchors.centerIn: parent; width: 150; height: 150; radius: 75; color: "transparent"; border.width: 18; border.color: root.accent }
                MouseArea { anchors.fill: parent; onClicked: ox.play(index) } } }
    }
    Serif { anchors.top: grid.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 56; font.weight: Font.DemiBold
            text: ox.result === "X" ? "You win!" : ox.result === "O" ? "Tablet wins" : ox.result === "draw" ? "Draw" : "You are ×" }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 420; label: ox.hard ? "Level: unbeatable" : "Level: easy"; size: 28; onClicked: { ox.hard = !ox.hard; ox.reset() } }
        Btn { width: 420; label: "New game"; filled: ox.result !== ""; onClicked: ox.reset() }
    }
}
