import QtQuick
Item {
    Component.onCompleted: if (root.sdkSol.length !== 81) {
        var lv = ["easy", "medium", "hard"].indexOf(root.setting("games.sudoku.level", "medium"))
        root.sdkLevel = lv >= 0 ? lv : 1
        root.sdkNew()
    }
    AppHeader { id: sdh; title: "Sudoku"; back: "home"; note: root.sdkSolved() ? "SOLVED" : root.caps(root.sdkLevels[root.sdkLevel][0]) }
    Item {
        id: board
        anchors.top: sdh.bottom; anchors.topMargin: 20; width: 858; height: 858
        Grid {
            x: 3; y: 3; columns: 9
            Repeater {
                model: 81
                Rectangle {
                    readonly property int v: root.sdkVal[index] || 0
                    readonly property bool given: (root.sdkGiven[index] || 0) !== 0
                    readonly property bool sel: root.sdkSel === index
                    readonly property bool same: root.setting("games.sudoku.highlight", true) && !sel && v !== 0 && root.sdkSel >= 0 && root.sdkVal[root.sdkSel] === v
                    width: 94; height: 94
                    color: sel ? "black" : same ? "#ddd" : "white"
                    border.color: "#bbb"; border.width: 1
                    Text {
                        anchors.centerIn: parent; visible: parent.v !== 0; text: parent.v
                        font.family: parent.given ? root.sans : root.serif; font.pixelSize: parent.given ? 46 : 56
                        font.weight: parent.given ? Font.Bold : Font.Normal
                        color: parent.sel ? "white" : (root.sdkWrong.indexOf(index) >= 0 || (root.setting("games.sudoku.mistakes", false) && !parent.given && parent.v !== 0 && parent.v !== root.sdkSol[index])) ? root.accent : (parent.given ? "black" : root.blue)
                    }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.sdkSel = index } }
                }
            }
        }
        Repeater {                                     // the 3×3 box lines
            model: 4
            Rectangle { x: index * 282; y: 0; width: 6; height: 852; color: "black" }
        }
        Repeater {
            model: 4
            Rectangle { x: 0; y: index * 282; width: 852; height: 6; color: "black" }
        }
    }
    Row {
        id: pad
        anchors.top: board.bottom; anchors.topMargin: 26; spacing: 8
        Repeater {
            model: 9
            Button { width: (858 - 8 * 9) / 10; height: 100; size: 44; label: index + 1; onClicked: root.sdkSet(index + 1) }
        }
        Button { width: (858 - 8 * 9) / 10; height: 100; size: 30; label: "Del"; onClicked: root.sdkSet(0) }
    }
    Row {
        anchors.top: pad.bottom; anchors.topMargin: 18; spacing: 18
        Button { width: 274; label: "New · " + root.sdkLevels[root.sdkLevel][0]; size: 28; filled: true; onClicked: root.sdkNew() }
        Button { width: 274; label: "Level"; size: 28; onClicked: root.sdkLevel = (root.sdkLevel + 1) % 3 }
        Button { width: 274; label: "Check"; size: 28
                 onClicked: { var w = []; for (var i = 0; i < 81; i++) if (root.sdkVal[i] && root.sdkVal[i] !== root.sdkSol[i]) w.push(i); root.sdkWrong = w } }
    }
}
