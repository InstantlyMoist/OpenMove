import QtQuick
// A numbered Pachisi token: a disc in the player's colour. `movable` rings it in green, `hinted` in red;
// `ghost` is an empty slot (the token is out on the board), `done` marks a token that reached the centre.
Item {
    id: tk
    property int num: 1
    property color fill: "black"
    property color ink: "white"
    property real d: 46
    property bool movable: false
    property bool hinted: false
    property bool ghost: false
    property bool done: false
    property bool tappable: true
    signal clicked
    width: d; height: d
    Rectangle { visible: tk.movable || tk.hinted; anchors.centerIn: parent; width: tk.d + 14; height: width; radius: width / 2
                color: "transparent"; border.width: 6; border.color: tk.hinted ? root.accent : root.green }
    Rectangle {
        anchors.fill: parent; radius: width / 2; color: tk.ghost ? "transparent" : tk.fill
        border.width: tk.ghost ? 2 : 3; border.color: tk.ghost ? "#bbb" : "black"
        Text { anchors.centerIn: parent; text: tk.done ? "✓" : tk.num; color: tk.ghost ? "#bbb" : tk.ink
               font.family: tk.done ? "DejaVu Sans" : root.sans; font.pixelSize: Math.round(tk.d * 0.5); font.weight: Font.Bold }
    }
    MouseArea { enabled: tk.tappable; anchors.fill: parent; anchors.margins: -8; onClicked: tk.clicked() }
}
