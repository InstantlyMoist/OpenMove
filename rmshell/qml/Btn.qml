import QtQuick
Rectangle {
    id: b
    property string label
    property int size: 32
    property bool filled: false
    property bool dim: false
    signal clicked
    width: 200; height: 96; radius: 14
    color: filled ? "black" : "white"
    border.color: dim ? "#bbb" : "black"; border.width: 3
    Text {
        anchors.centerIn: parent; text: b.label
        font.family: root.sans; font.pixelSize: root.fs(b.size); font.weight: Font.DemiBold
        color: b.filled ? "white" : (b.dim ? "#aaa" : "black")
    }
    MouseArea { anchors.fill: parent; onClicked: b.clicked() }
}
