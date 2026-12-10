import QtQuick
Item {
    id: wp
    property var w: root.wxData
    readonly property bool has: w.temp !== undefined
    Header { id: wh; title: "Weather" }
    Text {
        visible: !wp.has; anchors.top: wh.bottom; anchors.topMargin: 40; width: 858; wrapMode: Text.WordWrap
        text: "No weather yet. Set your location in Settings and connect to Wi-Fi."
        font.family: root.serif; font.pixelSize: root.fs(40); color: "#555"
    }
    Row {
        id: nowRow
        visible: wp.has
        anchors.top: wh.bottom; anchors.topMargin: 10; spacing: 30
        Text { text: root.temp(wp.w.temp); font.family: root.serif; font.pixelSize: root.fs(170); font.weight: Font.DemiBold; height: 180
               color: wp.w.temp !== undefined ? root.tempColor(wp.w.temp) : "black" }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Text { text: wp.w.text || ""; font.family: root.serif; font.pixelSize: root.fs(48) }
            Caps { text: "FEELS " + root.temp(wp.w.feels) + "   WIND " + root.caps(root.speed(wp.w.wind)); color: "#555" }
            Caps { text: "H " + root.temp(wp.w.high) + "   L " + root.temp(wp.w.low) + "   ↑ " + root.hm(wp.w.sunrise) + "   ↓ " + root.hm(wp.w.sunset); color: "#555" }
        }
    }
    Item {
        id: rainBox
        anchors.top: nowRow.bottom; anchors.topMargin: (wp.w.rain2h || []).length ? 24 : 0; width: 858; height: (wp.w.rain2h || []).length ? 230 : 0
        visible: wp.has && (wp.w.rain2h || []).length > 0
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 14; text: "RAIN · NEXT 2 HOURS" }
        Text { y: 10; anchors.right: parent.right; text: root.rainSummary(wp.w.rain2h); font.family: root.serif; font.pixelSize: root.fs(28); color: root.accent }
        readonly property int rn: Math.max(1, (wp.w.rain2h || []).length)
        Row {
            y: 56; height: 130; spacing: 4
            Repeater {
                model: wp.w.rain2h || []
                Item {
                    width: (858 - 4 * (rainBox.rn - 1)) / rainBox.rn; height: 130
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width
                                height: Math.max(2, 130 * Math.min(1, Math.sqrt(modelData.mmh / 8))); color: modelData.mmh >= 2 ? root.blue : modelData.mmh >= 0.1 ? "#6fa3e0" : "#ccc" }
                }
            }
        }
        Repeater {
            model: (wp.w.rain2h || []).length ? [0, 1, 2, 3, 4] : []
            Caps { y: 196; x: index === 4 ? 858 - width : index * 858 / 4 - (index ? width / 2 : 0)
                   text: root.hm(wp.w.rain2h[Math.round(modelData * (rainBox.rn - 1) / 4)].time); font.pixelSize: root.fs(18); color: "#777" }
        }
    }
    Item {
        id: hours
        visible: wp.has
        anchors.top: rainBox.bottom; anchors.topMargin: 18; width: 858; height: 250
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 14; text: "NEXT 12 HOURS" }
        Row {
            y: 56
            Repeater {
                model: wp.w.hourly || []
                Column {
                    width: 858 / 12; spacing: 6
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.hourLabel(modelData.hour); font.pixelSize: root.fs(18); color: "#777" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.temp); font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
                    Item {
                        width: parent.width; height: 70
                        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 22
                                    height: Math.max(2, 70 * modelData.rain / 100); color: modelData.rain >= 50 ? root.blue : "#8fb6e6" }
                    }
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain + "%"; font.pixelSize: root.fs(18); color: "#555" }
                }
            }
        }
    }
    Item {
        visible: wp.has
        anchors.top: hours.bottom; anchors.topMargin: 18; width: 858; height: 520
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 14; text: "7 DAYS" }
        Column {
            y: 50
            property var days: wp.w.daily || []
            property int lo: { var m = 99; for (var i = 0; i < days.length; i++) m = Math.min(m, days[i].low); return m }
            property int hi: { var m = -99; for (var i = 0; i < days.length; i++) m = Math.max(m, days[i].high); return m }
            id: week
            Repeater {
                model: week.days
                Item {
                    width: 858; height: 64
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ddd" }
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 150
                           text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date + "T12:00"), "dddd")
                           font.family: root.serif; font.pixelSize: root.fs(32); font.weight: index === 0 ? Font.DemiBold : Font.Normal }
                    Text { x: 160; anchors.verticalCenter: parent.verticalCenter; width: 250; elide: Text.ElideRight
                           text: modelData.text; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444" }
                    Caps { x: 420; anchors.verticalCenter: parent.verticalCenter; text: modelData.rain + "%"; color: modelData.rain >= 50 ? root.blue : "#666"; font.pixelSize: root.fs(18) }
                    Text { x: 500; anchors.verticalCenter: parent.verticalCenter; width: 56; horizontalAlignment: Text.AlignRight
                           text: root.temp(modelData.low); font.family: root.sans; font.pixelSize: root.fs(24); color: "#777" }
                    Item {
                        x: 570; width: 210; height: 10; anchors.verticalCenter: parent.verticalCenter
                        Rectangle { width: parent.width; height: 2; anchors.verticalCenter: parent.verticalCenter; color: "#ddd" }
                        Rectangle {
                            readonly property real span: Math.max(1, week.hi - week.lo)
                            x: parent.width * (modelData.low - week.lo) / span
                            width: Math.max(10, parent.width * (modelData.high - modelData.low) / span); height: 12; radius: 6
                            gradient: Gradient { orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: root.tempColor(modelData.low) }
                                GradientStop { position: 1; color: root.tempColor(modelData.high) } }
                        }
                    }
                    Text { x: 790; anchors.verticalCenter: parent.verticalCenter; width: 68; horizontalAlignment: Text.AlignRight
                           text: root.temp(modelData.high); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold }
                }
            }
        }
    }
}
