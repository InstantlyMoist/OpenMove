import QtQuick
Rectangle {
    id: t
    property string label
    property string sub
    property int size: 54
    signal clicked
    height: 168; radius: 18
    border.color: "black"; border.width: 4
    Column {
        anchors.left: parent.left; anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text { text: t.label; font.family: root.serif; font.pixelSize: root.fs(t.size); font.weight: Font.DemiBold }
        Text { text: t.sub; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"; visible: t.sub !== "" }
    }
    MouseArea { anchors.fill: parent; onClicked: { root.touch(); t.clicked() } }
}
