import QtQuick
// a one-bit window: pinstripe title bar, close box, hard drop shadow
Item {
    id: w
    property string title: ""
    property bool showClose: true
    property int titleH: 46
    default property alias content: body.data
    property alias bodyItem: body
    signal closed()
    FontLoader { id: ft; source: "fonts/Silkscreen-Regular.ttf" }
    Rectangle { x: 5; y: 5; width: w.width; height: w.height; color: "black" }
    Rectangle { anchors.fill: parent; color: "white"; border.width: 2; border.color: "black" }
    Item {
        x: 2; y: 2; width: w.width - 4; height: w.titleH
        Repeater { model: 6
            Rectangle { x: 0; y: 8 + index * 6; width: parent.width; height: 2; color: "black" } }
        Rectangle { y: parent.height - 2; width: parent.width; height: 2; color: "black" }
        Rectangle { visible: w.showClose; x: 12; y: 9; width: 26; height: 26; color: "white"; border.width: 2; border.color: "black"
            Rectangle { anchors.centerIn: parent; width: 10; height: 10; color: "black"; visible: false }
        }
        MouseArea { visible: w.showClose; x: 0; y: 0; width: 64; height: 64; onClicked: w.closed() }
        Rectangle { anchors.centerIn: parent; width: ttl.width + 36; height: 34; color: "white"
            Text { id: ttl; anchors.centerIn: parent; text: w.title; font.family: ft.name; font.pixelSize: root.fs(22); color: "black" } }
    }
    Item { id: body; x: 2; y: 2 + w.titleH; width: w.width - 4; height: w.height - w.titleH - 4; clip: true }
}
