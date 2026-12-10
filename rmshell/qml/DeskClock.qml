import QtQuick
Item {
  Rectangle {
    // a full-screen clock for the desk; tap anywhere to leave
    x: -48; y: -48; width: 954; height: 1696; color: "black"
    Column {
        anchors.centerIn: parent; spacing: 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(root.now, root.clock24 ? "HH" : "h")
               font.family: root.serif; font.pixelSize: root.fs(440); font.weight: Font.DemiBold; color: "white"; height: 470 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(root.now, "mm")
               font.family: root.serif; font.pixelSize: root.fs(440); font.weight: Font.DemiBold; color: "white"; height: 520 }
        Caps { anchors.horizontalCenter: parent.horizontalCenter; color: "#aaa"; font.pixelSize: root.fs(28); font.letterSpacing: 8
               text: (Qt.formatDate(root.now, { "mdy": "dddd MMMM d", "ymd": "dddd yyyy-MM-dd" }[root.setting("region.dateFormat", "dmy")] || "dddd d MMMM") + (root.clock24 ? "" : "  ·  " + Qt.formatTime(root.now, "AP"))).toUpperCase() }
        Item { width: 1; height: 30 }
        Caps { anchors.horizontalCenter: parent.horizontalCenter; color: "#bbb"; font.pixelSize: root.fs(22)
               text: live.weather.temp !== undefined ? live.weather.temp + "°  " + (live.weather.text || "").toUpperCase() : "" }
    }
    Caps { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
           text: "TAP TO LEAVE"; color: "#aaa"; font.pixelSize: root.fs(20) }
    MouseArea { anchors.fill: parent; onClicked: root.go(root.backTo("apps")) }
}
}
