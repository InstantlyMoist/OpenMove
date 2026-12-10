import QtQuick
Item {
    id: sh
    property string title
    property string note
    width: 858; height: 58
    Rectangle { width: parent.width; height: 3; color: "black" }
    Text { anchors.bottom: parent.bottom; text: sh.title; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
    Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 6; anchors.right: parent.right
           text: sh.note; font.family: root.sans; font.pixelSize: root.fs(20); color: "#555" }
}
