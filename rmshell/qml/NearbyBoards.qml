import QtQuick
// Remote board games between two tablets: chess, checkers and Go 9x9. Each tablet draws the board from its own side.
// Tap a piece, then a square it can go to. In Go, tap a point to play. Moves go to the host, which checks them.
Item {
    id: bd
    property var v: null                    // view from NearbyLib.js (chess, checkers or go)
    signal act(var a)
    width: 858; height: 1330
    property int sel: -1                    // chess and checkers: the square whose piece is picked up
    readonly property bool chess: v && v.game === "chess"
    readonly property bool checkers: v && v.game === "checkers"
    readonly property bool go: v && v.game === "go"
    readonly property var glyph: ({ K: "♔", Q: "♕", R: "♖", B: "♗", N: "♘", P: "♙", k: "♚", q: "♛", r: "♜", b: "♝", n: "♞", p: "♟" })
    readonly property int cell: 96
    readonly property string myColour: !v ? "" : (go ? (v.you === 0 ? "black" : "white") : (v.you === 0 ? "white" : "black"))
    readonly property int origin: 48
    // msg and notice come from NearbyLib.js (chess, checkers, go):
    // t: "Your move."
    // t: "Waiting for %1…"
    // t: "It's a draw."
    // t: "You win!"
    // t: "%1 wins."
    // t: "Game over."
    // t: "You win! Black %1, white %2 (with komi)."
    // t: "%1 wins. Black %2, white %3 (with komi)."
    // t: "%1 resigned. %2 wins."
    // t: "%1 offers a draw. Tap Accept draw to agree."
    // t: "Nobody has offered a draw."
    // t: "The game is a draw."
    // t: "%1 says no to a draw."
    // t: "%1 left the game. %2 wins."
    // t: "Checkmate! %1 wins."
    // t: "Stalemate. It's a draw."
    // t: "Check!"
    // t: "Captured %1."
    // t: "%1 wins. The other side has no moves left."
    // t: "Draw. Forty moves each without a capture."
    // t: "Both players passed. %1 wins by %2."
    // t: "%1 passed."
    // t: "%1 captured %2."

    function sqOf(d) { return v && v.flip ? 63 - d : d }
    function isMine(p) {
        if (!p || !v) return false
        if (chess) return (p === p.toUpperCase()) === (v.you === 0)
        return p.toLowerCase() === (v.you === 0 ? "w" : "b")
    }
    function tapSquare(s) {
        if (!v || !v.yourTurn) return
        if (chess) {
            if (sel >= 0 && v.moves.some(function (m) { return m.f === sel && m.t === s })) { act({ type: "move", f: sel, t: s }); sel = -1; return }
            sel = isMine(v.board[s]) ? s : -1
        } else if (checkers) {
            if (sel >= 0 && v.moves.some(function (m) { return m.from === sel && m.to === s })) { act({ type: "move", from: sel, to: s }); sel = -1; return }
            sel = isMine(v.board[s]) && v.moves.some(function (m) { return m.from === s }) ? s : -1
        }
    }
    function targets() {
        var out = []
        if (!v || sel < 0) return out
        if (chess) v.moves.forEach(function (m) { if (m.f === sel) out.push(m.t) })
        else if (checkers) v.moves.forEach(function (m) { if (m.from === sel) out.push(m.to) })
        return out
    }
    readonly property var dests: targets()
    function goTap(mx, my) {
        if (!v || !v.yourTurn) return
        var c = Math.round((mx - origin) / cell), r = Math.round((my - origin) / cell)
        if (c < 0 || c > 8 || r < 0 || r > 8) return
        act({ type: "play", cell: r * 9 + c })
    }

    Serif {
        id: head; x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(38); font.weight: Font.DemiBold
        text: bd.v ? root.t(bd.v.msg) : ""
    }
    Text {
        id: sub; anchors.top: head.bottom; anchors.topMargin: 8; width: 858; horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#444"
        text: bd.v ? (bd.v.notice ? root.t(bd.v.notice) : bd.myColour === "white" ? root.t("You play white.") : root.t("You play black.")) : ""
    }

    // ----- chess and checkers: 8 by 8 -----
    Grid {
        id: squares
        visible: bd.chess || bd.checkers
        anchors.top: sub.bottom; anchors.topMargin: 18; x: 9
        columns: 8; spacing: 0
        Repeater {
            model: 64
            Rectangle {
                id: sqr
                readonly property int s: bd.sqOf(index)
                readonly property int row: Math.floor(index / 8)
                readonly property int col: index % 8
                readonly property bool dark: bd.chess ? ((Math.floor(s / 8) + s % 8) % 2 === 1) : ((Math.floor(s / 8) + s % 8) % 2 === 1)
                readonly property string piece: bd.v && bd.v.board ? bd.v.board[s] : ""
                readonly property bool lastHere: bd.v && bd.v.last ? (bd.chess ? (bd.v.last.f === s || bd.v.last.t === s) : (bd.checkers && bd.v.last.path ? bd.v.last.path.indexOf(s) >= 0 : false)) : false
                readonly property bool target: bd.dests.indexOf(s) >= 0
                width: 96; height: 96
                color: bd.chess ? (dark ? "#9a9a9a" : "#f6f1e3") : (dark ? "#6f6f6f" : "#f6f1e3")
                border.width: bd.sel === s ? 8 : (lastHere ? 3 : 0); border.color: bd.sel === s ? root.accent : "#c79a00"
                // checkers: a disk; chess: a glyph (white pieces are the hollow shapes)
                Rectangle {
                    visible: bd.checkers && sqr.piece !== ""
                    anchors.centerIn: parent; width: 70; height: 70; radius: 35
                    color: sqr.piece.toLowerCase() === "w" ? "white" : "black"; border.width: 4; border.color: "black"
                    Text { anchors.centerIn: parent; visible: sqr.piece === "W" || sqr.piece === "B"; text: "K"
                           font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold; color: sqr.piece === "W" ? "black" : "white" }
                }
                Text {
                    visible: bd.chess && sqr.piece !== ""
                    anchors.centerIn: parent; font.family: "DejaVu Sans"; font.pixelSize: 76
                    color: "black"; text: bd.chess && sqr.piece ? bd.glyph[sqr.piece] || "" : ""
                }
                Rectangle {                         // a dot on the squares the picked piece can reach
                    visible: sqr.target && !sqr.piece
                    anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "#c79a00"
                }
                Rectangle {
                    visible: sqr.target && sqr.piece !== ""
                    anchors.fill: parent; anchors.margins: 6; radius: 40; color: "transparent"; border.width: 5; border.color: "#c79a00"
                }
                MouseArea { anchors.fill: parent; onClicked: bd.tapSquare(sqr.s) }
            }
        }
    }

    // ----- Go: 9 by 9 lines and stones -----
    Item {
        id: goBoard
        visible: bd.go
        x: 0; anchors.top: sub.bottom; anchors.topMargin: 18
        width: 864; height: 864
        Rectangle { anchors.fill: parent; color: "#e9d8ad"; radius: 8 }
        Repeater {
            model: 9
            Rectangle { x: bd.origin; y: bd.origin + index * bd.cell; width: 8 * bd.cell; height: 2; color: "#222" }
        }
        Repeater {
            model: 9
            Rectangle { x: bd.origin + index * bd.cell; y: bd.origin; width: 2; height: 8 * bd.cell; color: "#222" }
        }
        Repeater {
            model: bd.go && bd.v.board ? 81 : 0
            Rectangle {
                readonly property int stone: bd.v.board[index]
                readonly property int r: Math.floor(index / 9)
                readonly property int c: index % 9
                visible: stone !== 0
                x: bd.origin + c * bd.cell - 40; y: bd.origin + r * bd.cell - 40; width: 80; height: 80; radius: 40
                color: stone === 1 ? "black" : "white"; border.width: 3; border.color: "black"
                Rectangle { visible: bd.v.last === index; anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: root.accent }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: bd.goTap(mouse.x, mouse.y) }
    }

    // ----- under the board -----
    Column {
        id: under
        anchors.top: squares.visible ? squares.bottom : goBoard.bottom
        anchors.topMargin: 22; x: 0; width: 858; spacing: 16
        Serif {
            width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#444"
            visible: bd.go && bd.v && bd.v.score
            text: bd.v && bd.v.score ? root.t("Area: black %1, white %2 (+6.5 komi for white)", bd.v.score.b, bd.v.score.w) : ""
        }
        Row {
            spacing: 14; x: 0
            Btn { width: 200; height: 100; size: 32; visible: !!bd.v && !bd.v.over; label: root.t("Resign"); onClicked: bd.act({ type: "resign" }) }
            Btn { width: 230; height: 100; size: 32; visible: !!bd.v && !bd.v.over && !(bd.v.drawOffer >= 0); label: root.t("Offer draw")
                  onClicked: bd.act({ type: "offer-draw" }) }
            Btn { width: 230; height: 100; size: 32; filled: true; visible: !!bd.v && !bd.v.over && bd.v.drawOffer >= 0 && bd.v.drawOffer !== bd.v.you
                  label: root.t("Accept draw"); onClicked: bd.act({ type: "accept-draw" }) }
            Btn { width: 200; height: 100; size: 32; visible: !!bd.v && !bd.v.over && bd.v.drawOffer >= 0 && bd.v.drawOffer !== bd.v.you
                  label: root.t("No thanks"); onClicked: bd.act({ type: "decline-draw" }) }
            Btn { width: 200; height: 100; size: 32; visible: bd.go && !!bd.v && !bd.v.over && bd.v.yourTurn; label: root.t("Pass"); onClicked: bd.act({ type: "pass" }) }
        }
        Btn { width: 420; height: 100; size: 34; filled: true; visible: !!bd.v && bd.v.over && !bd.go; label: root.t("Play again")
              onClicked: bd.act({ type: "again" }) }
    }
}
