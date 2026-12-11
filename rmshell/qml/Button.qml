import QtQuick
Rectangle {
    id: b
    property string label
    property int size: 34
    property bool filled: false
    signal clicked
    height: 96; radius: 14
    color: filled ? "black" : "white"
    border.color: "black"; border.width: 3
    Text {
        anchors.centerIn: parent
        text: b.label; font.family: root.sans; font.pixelSize: root.fs(b.size); font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        width: b.width > 24 ? b.width - 16 : implicitWidth
        height: b.height; verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.min(root.fs(b.size), 14)
        color: b.filled ? "white" : "black"
    }
    MouseArea { anchors.fill: parent; onClicked: { root.touch(); b.clicked() } }
}
