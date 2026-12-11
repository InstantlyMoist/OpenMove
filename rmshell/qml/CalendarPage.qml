import QtQuick
Item {
    id: cal
    property int offset: 0
    readonly property int monthKey: root.now.getFullYear() * 12 + root.now.getMonth()     // changes once a month, not every minute
    readonly property date first: new Date(Math.floor(monthKey / 12), monthKey % 12 + offset, 1)
    readonly property var hol: root.holidays(first.getFullYear())
    readonly property date gridStart: new Date(first.getFullYear(), first.getMonth(), 1 - ((first.getDay() - root.weekStart + 7) % 7))
    function holidayOf(d) { for (var i = 0; i < hol.length; i++) if (root.sameDay(hol[i][0], d)) return hol[i][1]; return "" }
    Header { id: chh; title: root.t("Calendar") }
    Item {
        id: monthBar
        anchors.top: chh.bottom; anchors.topMargin: 10; width: 858; height: 100
        Text { anchors.verticalCenter: parent.verticalCenter; text: root.fmtDate(cal.first, "MMMM"); font.family: root.serif; font.pixelSize: root.fs(76); font.weight: Font.DemiBold }
        Caps { anchors.right: navRow.left; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; text: cal.first.getFullYear(); color: "#777"; font.pixelSize: root.fs(22) }
        Row {
            id: navRow; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Button { width: 90; label: "‹"; size: 44; onClicked: cal.offset-- }
            Button { width: 120; label: root.t("Today"); size: 26; onClicked: cal.offset = 0 }
            Button { width: 90; label: "›"; size: 44; onClicked: cal.offset++ }
        }
    }
    Grid {
        id: monthGrid
        anchors.top: monthBar.bottom; anchors.topMargin: 24
        columns: 8
        Repeater {
            model: { var n = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"], r = ["WK"]; for (var i = 0; i < 7; i++) r.push(n[(root.weekStart + i) % 7]); return r }
            Item { width: index === 0 ? 74 : 112; height: 44
                   Caps { anchors.centerIn: parent; text: index === 0 ? root.t("WK") : root.loc.dayName((root.weekStart + index - 1) % 7, Locale.ShortFormat).toUpperCase(); font.pixelSize: root.fs(18); color: index === 0 ? "#777" : (modelData === "SAT" || modelData === "SUN" ? "#777" : "black") } }
        }
        Repeater {
            model: 6 * 8
            Item {
                readonly property int row: Math.floor(index / 8)
                readonly property int col: index % 8
                readonly property date d: new Date(cal.gridStart.getFullYear(), cal.gridStart.getMonth(), cal.gridStart.getDate() + row * 7 + Math.max(0, col - 1))
                readonly property bool inMonth: d.getMonth() === cal.first.getMonth()
                readonly property bool today: root.sameDay(d, root.now)
                readonly property string hname: col > 0 ? cal.holidayOf(d) : ""
                width: col === 0 ? 74 : 112; height: 118
                Rectangle { visible: col > 0; width: parent.width; height: 1; color: "#ccc" }
                Caps { visible: col === 0; anchors.centerIn: parent; text: root.isoWeek(new Date(d.getFullYear(), d.getMonth(), d.getDate() + (8 - root.weekStart) % 7)); color: "#777"; font.pixelSize: root.fs(18) }
                Rectangle {
                    visible: col > 0 && today
                    anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: "black"
                }
                Text {
                    visible: col > 0
                    anchors.centerIn: parent
                    text: d.getDate()
                    font.family: root.serif; font.pixelSize: root.fs(44); font.weight: today || hname ? Font.DemiBold : Font.Normal
                    color: today ? "white" : !inMonth ? "#777" : hname ? root.accent : (d.getDay() === 0 || d.getDay() === 6 ? "#666" : "black")
                }
                Rectangle { visible: hname !== "" && inMonth && !today; width: 8; height: 8; radius: 4; color: root.accent
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 }
            }
        }
    }
    Column {
        anchors.top: monthGrid.bottom; anchors.topMargin: 24; spacing: 12
        Rectangle { width: 858; height: 3; color: "black" }
        Caps { text: root.t("WEEK %1  ·  DAY %2 OF %3", root.isoWeek(root.now), root.dayOfYear(root.now), root.now.getFullYear() % 4 === 0 ? 366 : 365) }
        Repeater {
            model: cal.hol.filter(function(h) { return h[0].getMonth() === cal.first.getMonth() })
            Row {
                spacing: 20
                Text { width: 140; text: root.fmtDate(modelData[0], "ddd d"); font.family: root.serif; font.pixelSize: root.fs(32); color: root.accent; font.weight: Font.DemiBold }
                Text { text: modelData[1]; font.family: root.serif; font.pixelSize: root.fs(32) }
            }
        }
    }
}
