import QtQuick
Column {
    id: pr
    property var alert
    property int lines: 1
    property bool inverted: false
    width: 858; spacing: 0
    Text {
        text: root.clock(new Date(pr.alert.when)) + "  ·  " + pr.alert.kind.toUpperCase() + "  ·  " + root.distM(pr.alert.dist)
              + (new Date(pr.alert.when).toDateString() !== root.now.toDateString() ? "  ·  " + Qt.formatDate(new Date(pr.alert.when), "d MMM") : "")
        font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 1.5; color: pr.inverted ? "#aaa" : "#555"
    }
    Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: pr.lines; elide: Text.ElideRight
           text: pr.alert.msg; font.family: root.sans; font.pixelSize: root.fs(27); color: pr.inverted ? "white" : "black" }
}
