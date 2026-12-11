import QtQuick
Item {
    id: sm
    readonly property real age: Math.round(root.moonAge(root.now) * 20) / 20
    readonly property real illum: (1 - Math.cos(2 * Math.PI * age / 29.530588853)) / 2
    function inDays(target) { var d = (target - age + 29.530588853) % 29.530588853; return d < 0.5 ? d + 29.530588853 : d }
    function dateIn(days) { return new Date(root.now.getTime() + days * 86400000) }
    readonly property int rise: root.minutesOf(live.weather.sunrise)
    readonly property int set: root.minutesOf(live.weather.sunset)
    readonly property int nowMin: root.now.getHours() * 60 + root.now.getMinutes()
    AppHeader { id: hd; title: root.t("Sun & Moon") }
    Item {
        id: sun; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 520
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 16; text: root.t("SUN") }
        Serif {
            visible: sm.rise < 0; y: 90; x: 20; width: 818; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.fs(32); color: "#555"; text: root.t("Sunrise and sunset need a location. Set one in Settings › Weather.")
        }
        Canvas {
            visible: sm.rise >= 0
            y: 60; width: 858; height: 300
            property real f: sm.rise < 0 ? -1 : Math.round((sm.nowMin - sm.rise) / Math.max(1, sm.set - sm.rise) * 100) / 100
            onFChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                var cx = width / 2, cy = height - 10, r = 380
                c.strokeStyle = "#bbb"; c.lineWidth = 2; c.beginPath(); c.moveTo(0, cy); c.lineTo(width, cy); c.stroke()
                c.strokeStyle = "black"; c.lineWidth = 3; c.setLineDash ? c.setLineDash([8, 8]) : 0
                c.beginPath(); c.arc(cx, cy + 120, r, Math.PI + 0.33, 2 * Math.PI - 0.33); c.stroke()
                if (f >= 0 && f <= 1) {
                    var a = Math.PI + 0.33 + f * (Math.PI - 0.66)
                    c.fillStyle = "black"; c.beginPath(); c.arc(cx + r * Math.cos(a), cy + 120 + r * Math.sin(a), 26, 0, 2 * Math.PI); c.fill()
                }
            }
        }
        Row {
            y: 380; spacing: 0
            Repeater {
                model: [[root.t("SUNRISE"), sm.rise < 0 ? "–" : root.clock(new Date(2000, 0, 1, Math.floor(sm.rise / 60), sm.rise % 60))], [root.t("DAY LENGTH"), sm.rise < 0 ? "–" : root.t("%1h %2m", Math.floor((sm.set - sm.rise) / 60), (sm.set - sm.rise) % 60)], [root.t("SUNSET"), sm.set < 0 ? "–" : root.clock(new Date(2000, 0, 1, Math.floor(sm.set / 60), sm.set % 60))]]
                Column { width: 286; spacing: 4
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: "#777"; font.pixelSize: root.fs(16) }
                    Serif { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; font.pixelSize: root.fs(56); font.weight: Font.DemiBold } }
            }
        }
    }
    Item {
        anchors.top: sun.bottom; anchors.topMargin: 10; width: 858; height: 760
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 16; text: root.t("MOON") }
        Canvas {
            id: moon; x: 0; y: 70; width: 340; height: 340
            property real a: sm.age
            onAChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                var r = width / 2 - 6, cx = width / 2, cy = height / 2, ph = a / 29.530588853
                c.fillStyle = "black"; c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI); c.fill()
                c.fillStyle = "white"; c.beginPath()
                var k = Math.cos(2 * Math.PI * ph)           // terminator ellipse x-scale
                if (ph < 0.5) { c.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, false);
                    for (var t = Math.PI / 2; t >= -Math.PI / 2; t -= 0.05) c.lineTo(cx + k * r * Math.cos(t), cy + r * Math.sin(t)) }
                else { c.arc(cx, cy, r, Math.PI / 2, 3 * Math.PI / 2, false)
                    for (var u = -Math.PI / 2; u <= Math.PI / 2; u += 0.05) c.lineTo(cx - k * r * Math.cos(u), cy + r * Math.sin(u)) }
                c.closePath(); c.fill()
                c.strokeStyle = "black"; c.lineWidth = 4; c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI); c.stroke()
            }
        }
        Column {
            x: 380; y: 90; spacing: 8
            // t: "New moon"
            // t: "Waxing crescent"
            // t: "First quarter"
            // t: "Waxing gibbous"
            // t: "Full moon"
            // t: "Waning gibbous"
            // t: "Last quarter"
            // t: "Waning crescent"
            Serif { text: root.t(root.moonName(sm.age).charAt(0) + root.moonName(sm.age).slice(1).toLowerCase()); font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
            Caps { text: root.t("%1% LIT  ·  DAY %2 OF 29", Math.round(sm.illum * 100), Math.floor(sm.age)); color: "#777" }
        }
        Column {
            y: 450; spacing: 0
            Repeater {
                model: [["Full moon", 14.765], ["Last quarter", 22.148], ["New moon", 0.0001], ["First quarter", 7.383]]
                    .map(function(m) { return [m[0], sm.inDays(m[1])] }).sort(function(a, b) { return a[1] - b[1] })
                Item { width: 858; height: 70
                       Rectangle { width: parent.width; height: 1; color: "#ddd" }
                       Serif { anchors.verticalCenter: parent.verticalCenter; text: root.t(modelData[0]); font.pixelSize: root.fs(38) }
                       Caps { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: "#555"
                              text: root.t("%1  ·  IN %2 D", root.fmtDate(sm.dateIn(modelData[1]), root.setting("region.dateFormat", "dmy") === "mdy" ? "ddd MMM d" : "ddd d MMM").toUpperCase(), Math.round(modelData[1])) } }
            }
        }
    }
}
