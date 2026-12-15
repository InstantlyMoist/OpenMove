import QtQuick
// The "you won" card over a finished solitaire: the result lines (New deal is the game's own button below).
//   SolWin { visible: game.won; y: 520; lines: [root.t("Time %1", ...), ...] }
Rectangle {
    id: w
    property var lines: []
    x: (858 - width) / 2; width: 640; height: col.height + 56; radius: 16; color: "white"; border.width: 4; border.color: "black"; z: 800
    MouseArea { anchors.fill: parent }
    Column {
        id: col; y: 28; width: parent.width; spacing: 14
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.t("You win!"); font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; color: root.green }
        Repeater { model: w.lines
            Text { width: col.width; horizontalAlignment: Text.AlignHCenter; text: modelData; font.family: root.serif; font.pixelSize: root.fs(32); color: "#444" } }
    }
}
