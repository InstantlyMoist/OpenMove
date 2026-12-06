import QtQuick
Item {
    id: me
    property var cards: []
    property var shown: []
    property var found: []
    property var pick: []
    property int moves: 0
    function deal() {
        var l = "ABCDEFGHJK".split(""), d = l.concat(l)
        for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = d[i]; d[i] = d[j]; d[j] = t }
        cards = d; var z = d.map(function() { return false }); shown = z.slice(); found = z.slice(); pick = []; moves = 0
    }
    function flip(i) {
        if (found[i] || shown[i] || hide.running) return
        var s = shown.slice(); s[i] = true; shown = s
        var p = pick.concat([i]); pick = p
        if (p.length === 2) {
            moves++
            if (cards[p[0]] === cards[p[1]]) { var f = found.slice(); f[p[0]] = f[p[1]] = true; found = f; pick = [] }
            else hide.start()
        }
    }
    Timer { id: hide; interval: 1100; onTriggered: { var s = me.shown.slice(); s[me.pick[0]] = s[me.pick[1]] = false; me.shown = s; me.pick = [] } }
    Component.onCompleted: deal()
    readonly property bool won: found.length > 0 && found.every(function(f) { return f })
    AppHeader { id: hd; title: "Memory"; note: me.won ? "DONE IN " + me.moves + " MOVES" : me.moves + " MOVES" }
    Grid {
        anchors.top: hd.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; columns: 4; spacing: 18
        Repeater {
            model: me.cards
            Rectangle {
                width: 198; height: 248; radius: 16; border.width: 4
                readonly property bool up: me.shown[index] || me.found[index]
                color: up ? (me.found[index] ? "#d3e9d8" : "white") : "#1f4f99"
                Text { anchors.centerIn: parent; visible: parent.up; text: modelData; font.family: "EB Garamond"; font.pixelSize: 150; font.weight: Font.DemiBold
                       color: me.found[index] ? root.green : "black" }
                MouseArea { anchors.fill: parent; onClicked: me.flip(index) }
            }
        }
    }
    Btn { anchors.bottom: parent.bottom; width: 858; label: me.won ? "Play again" : "New game"; filled: me.won; onClicked: me.deal() }
}
