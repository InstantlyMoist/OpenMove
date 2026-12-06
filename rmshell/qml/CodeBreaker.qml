import QtQuick
Item {
    id: cb
    readonly property var colors: ["#d4141c", "#1f5fbf", "#178a3c", "#e09a00", "#222222", "#8e44ad"]
    readonly property var letters: ["R", "B", "G", "Y", "K", "P"]
    property var secret: []
    property var guesses: []                  // [{g: [..], black, white}]
    property var cur: []
    property bool dupes: true
    readonly property bool won: guesses.length > 0 && guesses[guesses.length - 1].black === 4
    readonly property bool lost: !won && guesses.length >= 10
    function reset() { var s = [], pool = [0, 1, 2, 3, 4, 5]
        for (var i = 0; i < 4; i++) { if (dupes) s.push(Math.floor(Math.random() * 6)); else s.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]) }
        secret = s; guesses = []; cur = [] }
    function score(g) { var bl = 0, wh = 0, sc = [0, 0, 0, 0, 0, 0], gc = [0, 0, 0, 0, 0, 0]
        for (var i = 0; i < 4; i++) { if (g[i] === secret[i]) bl++; else { sc[secret[i]]++; gc[g[i]]++ } }
        for (var k = 0; k < 6; k++) wh += Math.min(sc[k], gc[k]); return [bl, wh] }
    function submit() { if (cur.length !== 4) return; var s = score(cur); guesses = guesses.concat([{ g: cur.slice(), black: s[0], white: s[1] }]); cur = [] }
    Component.onCompleted: reset()
    AppHeader { id: hd; title: "Code Breaker"; note: (10 - cb.guesses.length) + " TRIES LEFT" }
    Serif { id: sub; anchors.top: hd.bottom; anchors.topMargin: 2; width: 858; font.pixelSize: 27; color: "#777"; wrapMode: Text.WordWrap
            text: "Crack the 4-colour code · ● right colour, right place · ○ right colour, wrong place" }
    Column {
        id: rows; anchors.top: sub.bottom; anchors.topMargin: 14; spacing: 8
        Repeater { model: 10
            Rectangle { width: 858; height: 96; radius: 12; color: index === cb.guesses.length && !cb.won && !cb.lost ? "#f4f4f4" : "white"; border.width: 1; border.color: "#ddd"
                readonly property var row: index < cb.guesses.length ? cb.guesses[index] : null
                readonly property var pegs: row ? row.g : (index === cb.guesses.length ? cb.cur : [])
                Caps { x: 16; anchors.verticalCenter: parent.verticalCenter; text: index + 1; color: "#aaa" }
                Row { x: 70; anchors.verticalCenter: parent.verticalCenter; spacing: 18
                    Repeater { model: 4
                        Rectangle { width: 76; height: 76; radius: 38; readonly property int c: parent.parent.pegs[index] === undefined ? -1 : parent.parent.pegs[index]
                                    color: c < 0 ? "#eee" : cb.colors[c]; border.width: 2; border.color: "#bbb"
                            Text { anchors.centerIn: parent; visible: parent.c >= 0; text: parent.c >= 0 ? cb.letters[parent.c] : ""; color: "white"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 30 }
                            MouseArea { anchors.fill: parent; onClicked: if (parent.parent.parent.row === null && index < cb.cur.length) { var c = cb.cur.slice(); c.splice(index, 1); cb.cur = c } } } } }
                Grid { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; columns: 2; spacing: 8; visible: parent.row !== null
                    Repeater { model: 4
                        Rectangle { width: 28; height: 28; radius: 14; readonly property var r: parent.parent.row
                                    color: r && index < r.black ? "black" : "transparent"; border.width: r && index < r.black + r.white ? 3 : 1; border.color: r && index < r.black + r.white ? "black" : "#ddd" } } }
            } }
    }
    Row { id: secretRow; anchors.top: rows.bottom; anchors.topMargin: 14; spacing: 18; visible: cb.won || cb.lost
        Caps { anchors.verticalCenter: parent.verticalCenter; text: cb.won ? "CRACKED IN " + cb.guesses.length : "THE CODE WAS"; color: cb.won ? root.green : root.accent; width: 280 }
        Repeater { model: cb.secret; Rectangle { width: 60; height: 60; radius: 30; color: cb.colors[modelData]
            Text { anchors.centerIn: parent; text: cb.letters[modelData]; color: "white"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 26 } } } }
    Row { anchors.bottom: ctl.top; anchors.bottomMargin: 14; spacing: 12; visible: !cb.won && !cb.lost
        Repeater { model: 6
            Rectangle { width: 132; height: 100; radius: 16; color: cb.colors[index]
                Text { anchors.centerIn: parent; text: cb.letters[index]; color: "white"; font.family: "Noto Sans"; font.weight: Font.Bold; font.pixelSize: 40 }
                MouseArea { anchors.fill: parent; onClicked: if (cb.cur.length < 4) cb.cur = cb.cur.concat([index]) } } } }
    Row { id: ctl; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 274; size: 28; label: "Dupes: " + (cb.dupes ? "on" : "off"); onClicked: { cb.dupes = !cb.dupes; cb.reset() } }
        Btn { width: 274; label: (cb.won || cb.lost) ? "New code" : "Check"; filled: cb.cur.length === 4 || cb.won || cb.lost; dim: !(cb.won || cb.lost) && cb.cur.length !== 4
              onClicked: { if (cb.won || cb.lost) cb.reset(); else cb.submit() } }
        Btn { width: 274; label: "Clear"; onClicked: cb.cur = [] } }
}
