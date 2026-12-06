import QtQuick
Item {
    id: ya
    property var dice: [1, 2, 3, 4, 5]
    property var held: [false, false, false, false, false]
    property int rolls: 0                     // rolls used this turn (0–3)
    property var card: ({})                  // category -> score
    property int best: 0
    readonly property var cats: [["Ones", "u"], ["Twos", "u"], ["Threes", "u"], ["Fours", "u"], ["Fives", "u"], ["Sixes", "u"],
                                 ["Three of a kind", "l"], ["Four of a kind", "l"], ["Full house", "l"], ["Small straight", "l"], ["Large straight", "l"], ["Yacht", "l"], ["Chance", "l"]]
    function counts() { var c = [0, 0, 0, 0, 0, 0, 0]; dice.forEach(function(d) { c[d]++ }); return c }
    function value(i) {
        var c = counts(), sum = dice.reduce(function(a, b) { return a + b }, 0), mx = Math.max.apply(null, c)
        var has = function(seq) { return seq.every(function(v) { return c[v] > 0 }) }
        if (i < 6) return c[i + 1] * (i + 1)
        if (i === 6) return mx >= 3 ? sum : 0
        if (i === 7) return mx >= 4 ? sum : 0
        if (i === 8) return c.indexOf(3) > 0 && c.indexOf(2) > 0 ? 25 : 0
        if (i === 9) return has([1, 2, 3, 4]) || has([2, 3, 4, 5]) || has([3, 4, 5, 6]) ? 30 : 0
        if (i === 10) return has([1, 2, 3, 4, 5]) || has([2, 3, 4, 5, 6]) ? 40 : 0
        if (i === 11) return mx === 5 ? 50 : 0
        return sum
    }
    readonly property int upper: { var s = 0; for (var i = 0; i < 6; i++) s += card[i] || 0; return s }
    readonly property int total: { var s = 0; for (var k in card) s += card[k]; return s + (upper >= 63 ? 35 : 0) }
    readonly property bool done: Object.keys(card).length === 13
    function roll() { if (rolls >= 3 || done) return; var d = dice.slice(); for (var i = 0; i < 5; i++) if (!held[i] || rolls === 0) d[i] = 1 + Math.floor(Math.random() * 6); dice = d; if (rolls === 0) held = [false, false, false, false, false]; rolls++ }
    function score(i) {
        if (rolls === 0 || card[i] !== undefined) return
        var o = JSON.parse(JSON.stringify(card)); o[i] = value(i); card = o; rolls = 0; held = [false, false, false, false, false]
        if (done && total > best) { best = total; sys.writeData("yacht", JSON.stringify({ best: best })) }
    }
    Component.onCompleted: { try { best = JSON.parse(sys.readData("yacht") || "{}").best || 0 } catch (e) {} }
    AppHeader { id: hd; title: "Yacht"; note: "BEST " + ya.best }
    Row { id: diceRow; anchors.top: hd.bottom; anchors.topMargin: 16; spacing: 27
        Repeater { model: 5
            Die { width: 150; height: 150; v: ya.dice[index]; held: ya.held[index]; opacity: ya.rolls === 0 ? 0.35 : 1
                  MouseArea { anchors.fill: parent; onClicked: if (ya.rolls > 0 && ya.rolls < 3) { var h = ya.held.slice(); h[index] = !h[index]; ya.held = h } } } } }
    Column {
        id: sheet; anchors.top: diceRow.bottom; anchors.topMargin: 20
        Repeater { model: ya.cats
            Item { width: 858; height: 78
                readonly property bool used: ya.card[index] !== undefined
                readonly property int pv: ya.rolls > 0 && !used ? ya.value(index) : 0
                Rectangle { width: parent.width; height: index === 6 ? 3 : 1; color: index === 6 ? "black" : "#ddd" }
                Serif { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; font.pixelSize: 36; color: parent.used ? "#999" : "black" }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.family: "EB Garamond"; font.pixelSize: 44; font.weight: Font.DemiBold
                       text: parent.used ? ya.card[index] : ya.rolls > 0 ? parent.pv : ""; color: parent.used ? "black" : parent.pv > 0 ? "#178a3c" : "#bbb" }
                MouseArea { anchors.fill: parent; onClicked: ya.score(index) } } }
    }
    Row { anchors.top: sheet.bottom; anchors.topMargin: 10; spacing: 30
        Caps { text: "UPPER " + ya.upper + "/63" + (ya.upper >= 63 ? "  +35" : ""); color: ya.upper >= 63 ? "#178a3c" : "#777" }
        Caps { text: "TOTAL " + ya.total; color: root.accent } }
    Btn { anchors.bottom: parent.bottom; width: 858; filled: true; size: 34
          label: ya.done ? "Final score " + ya.total + " · new game" : ya.rolls >= 3 ? "Pick a category" : "Roll (" + (3 - ya.rolls) + " left)"
          onClicked: { if (ya.done) { ya.card = {}; ya.rolls = 0 } else ya.roll() } }
}
