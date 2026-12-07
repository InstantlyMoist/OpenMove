import QtQuick
import "Cryptogram.js" as C
Item {
    id: cg
    property int qi: -1                 // index into C.QUOTES
    property string ckey: ""            // 26-letter cipher key: ckey[plain] = cipher letter
    property var guess: []              // 26 entries: cipher index -> plain letter guessed ("" = empty)
    property int sel: -1                // selected cipher letter index, -1 = none
    property bool checked: false        // wrong guesses are shown in red after Check
    property bool hinted: false         // a hint was used on this quote
    property bool won: false
    property var seen: []               // quote indices already played
    property int solvedCount: 0
    property int perfect: 0             // solved without hints
    readonly property string enc: qi >= 0 && ckey.length === 26 ? C.encrypt(C.QUOTES[qi][0], ckey) : ""
    readonly property var inv: ckey.length === 26 ? C.inverse(ckey) : []
    readonly property var words: C.layout(enc)
    readonly property var sc: enc ? C.score(enc, ckey, guess) : { ok: 0, total: 0 }
    readonly property var cur: C.QUOTES[qi] ? C.QUOTES[qi] : ["", ""]

    function save() {
        sys.writeData("cryptogram", JSON.stringify({ seen: seen, solved: solvedCount, perfect: perfect,
                                                     qi: qi, key: ckey, guess: guess, hinted: hinted, won: won }))
    }
    function load() {
        try {
            var o = JSON.parse(sys.readData("cryptogram") || "null")
            if (!o) return false
            seen = o.seen || []; solvedCount = o.solved || 0; perfect = o.perfect || 0
            if (o.key && o.key.length === 26 && o.qi >= 0 && o.guess && o.guess.length === 26) {
                qi = o.qi; ckey = o.key; guess = o.guess; hinted = !!o.hinted; won = !!o.won
                return true
            }
        } catch (e) {}
        return false
    }
    function newQuote() {
        var i = C.pickIndex(seen, Math.random)
        if (i < 0) { seen = []; i = C.pickIndex([], Math.random) }
        seen = seen.concat([i])
        qi = i; ckey = C.randomKey(Math.random)
        var g = []; for (var k = 0; k < 26; k++) g.push("")
        guess = g; sel = -1; checked = false; hinted = false; won = false
        save()
    }
    function apply(g) {
        guess = g; checked = false
        var s = C.score(enc, ckey, g)
        if (!won && s.ok === s.total) { won = true; solvedCount++; if (!hinted) perfect++; sel = -1 }
        save()
    }
    function select(ci) { if (ci >= 0 && !won) sel = ci }
    function setLetter(p) {
        if (won || sel < 0) return
        var g = guess.slice(); g[sel] = p; apply(g)
    }
    function clearSel() {
        if (won || sel < 0) return
        var g = guess.slice(); g[sel] = ""; apply(g)
    }
    function hint() {
        if (won || !enc) return
        var t = sel
        if (t < 0) {
            var used = C.usedCipher(enc)
            for (var i = 0; i < used.length; i++) if (guess[used[i]] !== inv[used[i]]) { t = used[i]; break }
        }
        if (t < 0) return
        var g = guess.slice(); g[t] = inv[t]; hinted = true; sel = t; apply(g)
    }
    function checkAnswer() { if (!won) checked = true }

    Component.onCompleted: { if (!load() || qi < 0) newQuote(); else save() }

    AppHeader { id: hd; title: "Cryptogram"; note: cg.solvedCount + " SOLVED · " + cg.perfect + " UNAIDED" }

    Flow {
        id: qf
        x: 29; y: hd.y + hd.height + 30; width: 800; spacing: 18
        Repeater {
            model: cg.words
            Row {
                spacing: 3
                Repeater {
                    model: modelData
                    Item {
                        id: cell
                        readonly property var c: modelData
                        readonly property int ci: modelData.ci
                        readonly property bool isLetter: ci >= 0
                        readonly property string g: isLetter && cg.guess.length === 26 ? cg.guess[ci] : ""
                        readonly property bool wrong: cg.checked && isLetter && g !== "" && g !== cg.inv[ci]
                        width: isLetter ? 44 : 22; height: 112
                        Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 6; visible: cell.isLetter && cell.ci === cg.sel
                                    color: "#cfe0f7" }
                        Text {
                            visible: cell.isLetter; anchors.horizontalCenter: parent.horizontalCenter; y: 2
                            text: cell.c.ch; font.family: "Noto Sans"; font.pixelSize: 28; font.weight: Font.DemiBold; color: "#666"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter; y: cell.isLetter ? 34 : 44
                            text: cell.isLetter ? cell.g : cell.c.ch
                            font.family: "EB Garamond"; font.pixelSize: cell.isLetter ? 56 : 40; font.weight: Font.DemiBold
                            color: cg.won && cell.isLetter ? "#178a3c" : cell.wrong ? root.accent : "black"
                        }
                        Rectangle { visible: cell.isLetter; x: 3; width: parent.width - 6; y: 104; height: 4; color: "black" }
                        MouseArea { anchors.fill: parent; enabled: cell.isLetter; onClicked: cg.select(cell.ci) }
                    }
                }
            }
        }
    }

    Serif {
        id: status
        anchors.bottom: grid.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: 36
        color: cg.won ? "#178a3c" : "#555"
        text: cg.won ? "Solved, " + cg.cur[1] + "." + (cg.hinted ? "" : " No hints used.")
            : cg.checked ? cg.sc.ok + " of " + cg.sc.total + " letters correct"
            : cg.sel >= 0 ? "Now tap the plain letter for the selected code"
            : "Tap a code letter above, then its plain letter below"
    }

    Grid {
        id: grid
        anchors.bottom: btns.top; anchors.bottomMargin: 20; anchors.horizontalCenter: parent.horizontalCenter
        columns: 7; spacing: 10
        Repeater {
            model: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
            Btn {
                width: 114; height: 84; size: 34; label: modelData
                filled: cg.sel >= 0 && cg.guess.length === 26 && cg.guess[cg.sel] === modelData
                dim: cg.won
                onClicked: cg.setLetter(modelData)
            }
        }
    }

    Row {
        id: btns
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 19
        Btn { width: 200; label: "Check"; size: 30; onClicked: cg.checkAnswer() }
        Btn { width: 200; label: "Hint"; size: 30; dim: cg.won; onClicked: cg.hint() }
        Btn { width: 200; label: "Clear"; size: 30; dim: cg.won || cg.sel < 0; onClicked: cg.clearSel() }
        Btn { width: 200; label: "Next quote"; size: 30; filled: cg.won; onClicked: cg.newQuote() }
    }
}
