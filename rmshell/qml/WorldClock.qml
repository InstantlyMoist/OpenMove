import QtQuick
Item {
    id: wc
    property var cities: [[sys.config.location.name || root.t("Home"), sys.config.timezone || "UTC"], [root.t("London"), "Europe/London"], [root.t("New York"), "America/New_York"],
                          [root.t("San Francisco"), "America/Los_Angeles"], [root.t("São Paulo"), "America/Sao_Paulo"], [root.t("Dubai"), "Asia/Dubai"],
                          [root.t("Mumbai"), "Asia/Kolkata"], [root.t("Shanghai"), "Asia/Shanghai"], [root.t("Tokyo"), "Asia/Tokyo"], [root.t("Sydney"), "Australia/Sydney"]]
    property int tick: 0
    function utc(m) { return (m >= 0 ? "+" : "−") + Math.floor(Math.abs(m) / 60) + (Math.abs(m) % 60 ? ":" + Math.abs(m) % 60 : "") }
    Timer { interval: 30000; repeat: true; running: true; onTriggered: wc.tick++ }
    AppHeader { id: hd; title: root.t("World Clock") }
    Column {
        anchors.top: hd.bottom; anchors.topMargin: 20
        Repeater {
            model: wc.cities
            Item {
                width: 858; height: 140
                property int t: wc.tick
                readonly property int off: sys.tzOffsetMinutes(modelData[1]) + t * 0
                readonly property int shift: sys.dayShift(modelData[1]) + t * 0
                readonly property int hour: parseInt(sys.timeIn(modelData[1], "H")) + t * 0
                readonly property bool night: hour < 7 || hour >= 20
                Rectangle { x: 0; width: parent.width; height: parent.height - 6; y: 3; radius: 14; color: "black"; visible: parent.night }
                Rectangle { width: parent.width; height: index === 0 ? 3 : 1; color: index === 0 ? "black" : "#ccc"; visible: !parent.night }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 4; x: night ? 14 : 0
                    Serif { text: modelData[0]; font.pixelSize: root.fs(46); font.weight: Font.DemiBold; color: parent.parent.night ? "white" : "black" }
                    Caps { color: parent.parent.night ? "#bbb" : "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 2
                           text: (shift > 0 ? root.t("TOMORROW") : shift < 0 ? root.t("YESTERDAY") : root.t("TODAY")) + "  ·  "
                                 + (off === 0 ? root.t("SAME TIME") : root.t("%1 H", (off > 0 ? "+" : "−") + Math.floor(Math.abs(off) / 60) + (Math.abs(off) % 60 ? ":" + Math.abs(off) % 60 : "")))
                                 + "  ·  " + (night ? root.t("NIGHT") : root.t("DAY")) + "  ·  UTC" + wc.utc(off - root.now.getTimezoneOffset()) }
                }
                Serif { anchors.right: parent.right; anchors.rightMargin: night ? 14 : 0; anchors.verticalCenter: parent.verticalCenter
                        text: sys.timeIn(modelData[1], root.clock24 ? "HH:mm" : "h:mm AP") + (t * 0 ? "" : ""); font.pixelSize: root.fs(root.clock24 ? 92 : 66); font.weight: Font.DemiBold; color: parent.night ? "white" : "black" }
            }
        }
    }
}
