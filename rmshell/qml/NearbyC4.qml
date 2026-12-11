import QtQuick
// Four in a Row between two tablets. Yellow is the host's seat, red the other tablet.
Item {
    id: c4
    property var v: null                    // view from NearbyLib.js (c4)
    signal act(var a)
    width: 858; height: 1330
    readonly property var names: v ? v.names : ["", ""]
    // msg and notice come from NearbyLib.js (c4):
    // t: "It's a draw."
    // t: "You win!"
    // t: "%1 wins."
    // t: "Your turn. Tap a column to drop your disc."
    // t: "Waiting for %1…"
    // t: "%1 left the table. %2 wins."
    // t: "%1 left the table."
    Serif {
        id: msg; x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(46); font.weight: Font.DemiBold
        text: c4.v ? root.t(c4.v.msg) : root.t("Waiting for the table…")
    }
    Serif {
        id: score; anchors.top: msg.bottom; anchors.topMargin: 14; width: 858; horizontalAlignment: Text.AlignHCenter
        font.pixelSize: root.fs(34); color: "#444"
        text: c4.v ? root.t("%1 (yellow) %2", c4.names[0], c4.v.score[0]) + "   ·   " + root.t("%1 (red) %2", c4.names[1], c4.v.score[1]) : ""
    }
    Rectangle {
        id: boardBox; anchors.top: score.bottom; anchors.topMargin: 20; x: 0
        width: 858; height: 736; radius: 24; color: "#1f4f99"
        Grid {
            anchors.centerIn: parent; columns: 7; spacing: 10
            Repeater {
                model: 42
                Rectangle {
                    width: 108; height: 108; radius: 54
                    readonly property int val: c4.v ? c4.v.board[index] : 0
                    readonly property bool win: c4.v ? c4.v.line.indexOf(index) >= 0 : false
                    color: val === 1 ? "#f2c200" : val === 2 ? root.accent : "#e8eef8"
                    border.width: win ? 10 : 0; border.color: "#178a3c"
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (!c4.v || !c4.v.yourTurn) return
                var col = Math.floor((mouse.x - 15) / 118)
                if (col >= 0 && col < 7) c4.act({ type: "drop", col: col })
            }
        }
    }
    Serif {
        id: note; anchors.top: boardBox.bottom; anchors.topMargin: 16; width: 858; horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#555"; text: c4.v ? root.t(c4.v.notice) : ""
    }
    Btn {
        anchors.top: note.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter
        width: 420; height: 110; filled: true; size: 36; visible: c4.v && c4.v.over
        label: root.t("Play again"); onClicked: c4.act({ type: "again" })
    }
}
