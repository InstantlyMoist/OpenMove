import QtQuick
import "Ghost.js" as G
Item {
    id: gh
    property var idx: null                // {arr, set} word index, built on first use
    property string frag: ""              // the letters on the table this round
    property string turn: "you"           // whose move it is while the round is live
    property string loser: ""             // "you" or "tablet" once a round is lost
    property bool roundOver: false
    property bool over: false             // match finished
    property int youL: 0                  // letters you have collected (G H O S T)
    property int tabL: 0
    property int wins: 0
    property int losses: 0
    property var history: []              // recent round results, newest first
    property string msg: "Add a letter. Never complete a word of four or more letters"
    readonly property string spell: "GHOST"

    function save() { sys.writeData("ghost", JSON.stringify({ wins: wins, losses: losses })) }
    function ensure() {
        if (!idx) idx = G.build(sys.readData("words") || "")
        return idx.arr.length > 0
    }
    function endRound(who, text) {
        loser = who; roundOver = true; turn = ""
        if (who === "you") youL++; else tabL++
        history = [text].concat(history).slice(0, 4)
        msg = text
        if (youL >= 5 || tabL >= 5) {
            over = true
            if (youL >= 5) { losses++; msg = text + ". You spell GHOST and lose the match" }
            else { wins++; msg = text + ". Tablet spells GHOST. You win the match!" }
            save()
        }
    }
    function tabletTurn() {
        var c = G.tabletLetter(idx, frag, Math.random)
        if (!c) { endRound("you", "Tablet has no safe letter. You win the round"); return }
        frag = frag + c
        msg = "Tablet played " + c.toUpperCase() + ". Your move"
        turn = "you"
    }
    function play(c) {
        if (over || roundOver || turn !== "you") return
        var nf = frag + c
        if (!G.isPrefix(idx, nf)) { endRound("tablet", nf.toUpperCase() + " starts no word, so you lose the round"); return }
        if (G.completes(idx, nf)) { endRound("tablet", nf.toUpperCase() + " is a word, so you lose the round"); return }
        frag = nf
        tabletTurn()
    }
    function hint() {
        if (over || roundOver || turn !== "you") return
        var s = G.safeLetters(idx, frag)
        msg = s.length ? "Safe to add: " + s.map(function(x) { return x.toUpperCase() }).join(" ")
                       : "No safe letter here. Any letter you add loses the round"
    }
    function nextRound() {
        if (over) { newMatch(); return }
        if (!roundOver) return
        // The player who lost the last round starts the next one.
        var who = loser
        frag = ""; roundOver = false; loser = ""; turn = who
        msg = "Add a letter. Never complete a word of four or more letters"
        if (who === "tablet") tabletTurn()
    }
    function newMatch() {
        youL = 0; tabL = 0; over = false; roundOver = false; frag = ""; history = []; turn = "you"; loser = ""
        msg = "New match. Add a letter. Never complete a word of four or more letters"
    }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("ghost") || "null"); if (o) { wins = o.wins || 0; losses = o.losses || 0 } } catch (e) {}
        ensure()
        newMatch()
    }

    AppHeader { id: hd; title: "Ghost"; note: gh.wins + " W · " + gh.losses + " L" }

    Column {
        y: hd.y + hd.height + 26; x: 60; width: 738; spacing: 18
        Row {
            spacing: 30
            Caps { width: 200; text: "YOU"; anchors.verticalCenter: parent.verticalCenter; color: gh.youL ? root.accent : "black" }
            Repeater {
                model: 5
                Text {
                    text: gh.spell[index]; font.family: "EB Garamond"; font.pixelSize: 70; font.weight: Font.DemiBold
                    color: index < gh.youL ? root.accent : "#ccc"
                }
            }
        }
        Row {
            spacing: 30
            Caps { width: 200; text: "TABLET"; anchors.verticalCenter: parent.verticalCenter }
            Repeater {
                model: 5
                Text {
                    text: gh.spell[index]; font.family: "EB Garamond"; font.pixelSize: 70; font.weight: Font.DemiBold
                    color: index < gh.tabL ? "black" : "#ccc"
                }
            }
        }
    }

    Row {
        id: fragRow
        y: 360; x: (858 - width) / 2; spacing: 4
        Repeater {
            model: gh.frag.split("")
            Text { text: modelData.toUpperCase(); font.family: "EB Garamond"; font.pixelSize: 130; font.weight: Font.DemiBold }
        }
        Text { visible: gh.frag === ""; text: "· · ·"; font.family: "EB Garamond"; font.pixelSize: 130; color: "#bbb" }
    }

    Caps {
        y: 540; width: 858; horizontalAlignment: Text.AlignHCenter
        color: gh.roundOver ? root.accent : "#555"
        text: gh.over ? "MATCH OVER" : gh.roundOver ? "ROUND OVER" : "YOUR MOVE"
    }

    Serif {
        id: info
        y: 580; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: 34; color: gh.roundOver ? root.accent : "#333"; text: gh.msg
    }

    Row {
        id: actions
        y: 760; x: (858 - width) / 2; spacing: 19
        Btn { width: 400; label: "Hint"; size: 30; dim: gh.roundOver || gh.over; onClicked: gh.hint() }
        Btn { width: 438; label: gh.over ? "New match" : "Next round"; size: 30; filled: gh.roundOver || gh.over
              dim: !gh.roundOver && !gh.over; onClicked: gh.nextRound() }
    }

    Column {
        y: 920; x: 60; width: 738; spacing: 12
        Repeater {
            model: gh.history
            Serif { width: 738; font.pixelSize: 28; color: "#555"; wrapMode: Text.WordWrap; text: modelData }
        }
    }

    Grid {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter
        columns: 7; spacing: 10
        Repeater {
            model: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
            Btn {
                width: 114; height: 84; size: 34; label: modelData
                dim: gh.roundOver || gh.over || gh.turn !== "you"
                onClicked: gh.play(modelData.toLowerCase())
            }
        }
    }
}
