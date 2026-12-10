import QtQuick
Item {
    id: h
    property string title
    width: parent.width; height: 120
    Button { id: back; label: root.backLabel("home"); width: 220; anchors.verticalCenter: parent.verticalCenter; onClicked: root.go(root.backTo("home")) }
    Text {
        anchors.left: back.right; anchors.leftMargin: 36; anchors.verticalCenter: parent.verticalCenter
        text: h.title; font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold
    }
}
