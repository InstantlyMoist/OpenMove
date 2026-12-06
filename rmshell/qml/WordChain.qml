import QtQuick
import "WordChain.js" as WC
Item {
    id: wc
    property var idx: null                // word index, built from the word list on first use
    property var used: ({})               // words played this game
    property var chain: []               // [{who: "you" | "tablet", w: word}]
    property string required: ""          // letter the next word must start with ("" = any)
    property string level: "easy"         // "easy" or "hard" tablet
    property int best: 0                  // longest chain (words) so far
    property int wins: 0
    property int losses: 0
    property bool over: false
    property string msg: "Type any word to open the chain"
    readonly property int count: chain.length
    readonly property var recent: chain.slice(Math.max(0, chain.length - 7))

    function save() { sys.writeData("wordchain", JSON.stringify({ best: best, wins: wins, losses: losses, level: level })) }
    function ensureIdx() {
        if (!idx) idx = WC.build(sys.readData("words") || "")
        return Object.keys(idx.set).length > 0
    }
    function newGame() {
        if (!ensureIdx()) { msg = "Word list unavailable"; return }
        used = ({}); chain = []; required = ""; over = false
        msg = "Type any word to open the chain"
    }
    function endGame(text, youWon) {
        over = true; msg = text
        if (youWon) wins++; else losses++
        if (chain.length > best) best = chain.length
        save()
    }
    // The player's word. Returns true when accepted.
    function play(raw) {
        if (over) { msg = "Game over. Tap New game"; return false }
        var w = raw.trim().toLowerCase()
        if (!w.length) return false
        var why = WC.check(idx, w, required, used)
        if (why) { msg = why; return false }
        var u = used; u[w] = true; used = u
        chain = chain.concat([{ who: "you", w: w }])
        required = w[w.length - 1]
        var r = WC.reply(idx, required, used, level, Math.random)
        if (!r) { endGame("Tablet has no word starting with " + required.toUpperCase() + ". You win!", true); return true }
        var u2 = used; u2[r] = true; used = u2
        chain = chain.concat([{ who: "tablet", w: r }])
        required = r[r.length - 1]
        msg = "Tablet played " + r.toUpperCase() + ". Your word starts with " + required.toUpperCase()
        save()
        return true
    }
    function giveUp() { if (!over) endGame("You gave up. Tablet wins", false) }
    function setLevel(l) { level = l; save(); msg = (l === "hard" ? "Hard" : "Easy") + " tablet. Start a new game to use it" }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("wordchain") || "null"); if (o) { best = o.best || 0; wins = o.wins || 0; losses = o.losses || 0; level = o.level || "easy" } } catch (e) {}
        newGame()
    }

    AppHeader { id: hd; title: "Word Chain"; note: "BEST " + wc.best + " · " + wc.wins + " W · " + wc.losses + " L" }

    Row {
        id: ctlRow
        y: hd.y + hd.height + 16; x: 19; spacing: 19
        Btn { width: 260; label: "Tablet: " + (wc.level === "hard" ? "Hard" : "Easy"); size: 28; onClicked: wc.setLevel(wc.level === "hard" ? "easy" : "hard") }
        Btn { width: 260; label: "New game"; size: 28; filled: wc.over; onClicked: wc.newGame() }
        Btn { width: 260; label: "Give up"; size: 28; dim: wc.over || wc.count === 0; onClicked: wc.giveUp() }
    }

    Caps {
        y: ctlRow.y + 120; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#777"
        text: wc.over ? "GAME OVER · " + wc.count + " WORDS" : wc.count + " WORDS IN THE CHAIN"
    }

    Column {
        id: whose
        y: ctlRow.y + 170; x: 0; width: 858; spacing: 0
        Text {
            width: 858; horizontalAlignment: Text.AlignHCenter
            visible: !wc.over
            font.family: "Noto Sans"; font.pixelSize: 26; font.weight: Font.DemiBold; font.letterSpacing: 3; color: "#777"
            text: wc.count === 0 ? "YOUR WORD CAN START WITH ANY LETTER" : "NEXT WORD STARTS WITH"
        }
        Text {
            width: 858; horizontalAlignment: Text.AlignHCenter
            visible: !wc.over
            font.family: "EB Garamond"; font.pixelSize: 150; font.weight: Font.DemiBold
            color: wc.count === 0 ? "#999" : root.accent
            text: wc.count === 0 ? "?" : wc.required.toUpperCase()
        }
    }

    // recent words, newest at the bottom
    Column {
        y: ctlRow.y + 394; x: 60; width: 738; spacing: 10
        Repeater {
            model: wc.recent
            Row {
                spacing: 24
                Text {
                    width: 150; font.family: "Noto Sans"; font.pixelSize: 26; font.weight: Font.DemiBold; font.letterSpacing: 2
                    color: modelData.who === "you" ? "black" : "#777"; text: modelData.who === "you" ? "YOU" : "TABLET"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    font.family: "EB Garamond"; font.pixelSize: 46; font.weight: Font.DemiBold
                    color: modelData.who === "you" ? "black" : "#777"; text: modelData.w
                }
            }
        }
    }

    Text {
        id: typing
        y: 934; width: 858; horizontalAlignment: Text.AlignHCenter
        font.family: "EB Garamond"; font.pixelSize: 56; font.weight: Font.DemiBold
        color: kb.text.length ? "black" : "#bbb"
        text: kb.text.length ? kb.text.toUpperCase() : "type a word"
    }

    Serif {
        id: info
        y: 1010; width: 820; x: 19; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: 30; color: wc.over ? root.accent : "#555"; text: wc.msg
    }

    Keyboard {
        id: kb
        anchors.bottom: parent.bottom
        onEnter: { if (wc.play(text)) text = "" }
        onHide: {}
    }
}
