import QtQuick
Rectangle {
    id: b
    property string label
    property int size: 32
    property bool filled: false
    property bool dim: false
    property bool wrap: false   // a long label (a set name) goes over two lines before it shrinks
    signal clicked
    width: 200; height: 96; radius: 14
    color: filled ? "black" : "white"
    border.color: dim ? "#bbb" : "black"; border.width: 3
    Text {
        anchors.centerIn: parent; text: b.label
        // a label wider than the button (long translations) shrinks to fit instead of spilling over the border
        width: b.width > 24 ? b.width - 16 : implicitWidth; horizontalAlignment: Text.AlignHCenter
        height: b.height; verticalAlignment: Text.AlignVCenter
        fontSizeMode: b.wrap ? Text.Fit : Text.HorizontalFit; minimumPixelSize: Math.min(root.fs(b.size), 14)
        wrapMode: b.wrap ? Text.WordWrap : Text.NoWrap; lineHeight: b.wrap ? 0.95 : 1; topPadding: b.wrap ? 6 : 0; bottomPadding: b.wrap ? 6 : 0; clip: b.wrap
        font.family: root.sans; font.pixelSize: root.fs(b.size); font.weight: Font.DemiBold
        color: b.filled ? "white" : (b.dim ? "#aaa" : "black")
    }
    MouseArea { anchors.fill: parent; onClicked: b.clicked() }
}
