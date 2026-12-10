import QtQuick
Item {
    id: hb
    readonly property var habits: ["Water", "Move", "Read", "Outside", "No phone in bed", "Sleep by 23:30", "Journal"]
    property var done: ({})             // "YYYY-MM-DD|habit" -> true
    property int weekOffset: 0
    readonly property date monday: { var d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate() - ((root.now.getDay() - root.weekStart + 7) % 7) + 7 * weekOffset); return d }
    function key(d, h) { return Qt.formatDate(d, "yyyy-MM-dd") + "|" + h }
    function day(i) { return new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + i) }
    function toggle(d, h) { var o = JSON.parse(JSON.stringify(done)); var k = key(d, h); if (o[k]) delete o[k]; else o[k] = true; done = o; sys.writeData("habits", JSON.stringify(o)) }
    function streak(h) { var n = 0, d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()); if (!done[key(d, h)]) d.setDate(d.getDate() - 1)
                         while (done[key(d, h)]) { n++; d.setDate(d.getDate() - 1) } return n }
    Component.onCompleted: { try { done = JSON.parse(sys.readData("habits") || "{}") } catch (e) { done = {} } }
    AppHeader { id: hd; title: "Habits"; note: "WEEK " + root.isoWeek(hb.day((4 - root.weekStart + 7) % 7)) }
    Row {
        id: head; anchors.top: hd.bottom; anchors.topMargin: 20; x: 300
        Repeater { model: 7
            Column { width: 70
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: ["S", "M", "T", "W", "T", "F", "S"][(root.weekStart + index) % 7]; color: root.sameDay(hb.day(index), root.now) ? root.accent : "#777" }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: hb.day(index).getDate(); font.pixelSize: root.fs(18); color: "#666" } } }
    }
    Column {
        id: grid; anchors.top: head.bottom; anchors.topMargin: 14
        Repeater {
            model: hb.habits
            Item {
                width: 858; height: 128
                readonly property string h: modelData
                Rectangle { width: parent.width; height: 1; color: "#ccc" }
                Column { anchors.verticalCenter: parent.verticalCenter; width: 290; spacing: 2
                    Serif { text: h; font.pixelSize: root.fs(36); width: 290; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26 }
                    Caps { text: hb.streak(h) + " DAY STREAK"; font.pixelSize: root.fs(18); color: hb.streak(h) >= 3 ? root.accent : "#666" } }
                Row { x: 300; anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: 7
                        Item { width: 70; height: 70
                            readonly property date d: hb.day(index)
                            readonly property bool on: hb.done[hb.key(d, h)] === true
                            readonly property bool future: d > root.now
                            Rectangle { anchors.centerIn: parent; width: 56; height: 56; radius: 28
                                        color: parent.on ? root.green : "white"; border.width: 3; border.color: parent.future ? "#ddd" : parent.on ? root.green : "black" }
                            MouseArea { anchors.fill: parent; onClicked: if (!parent.future) hb.toggle(parent.d, h) } } } }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 274; label: "‹ Week"; onClicked: hb.weekOffset-- }
        Btn { width: 274; label: "This week"; onClicked: hb.weekOffset = 0 }
        Btn { width: 274; label: "Week ›"; dim: hb.weekOffset >= 0; onClicked: if (hb.weekOffset < 0) hb.weekOffset++ }
    }
}
