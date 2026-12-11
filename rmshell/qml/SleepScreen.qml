import QtQuick
// Sleep screen (stays on the glass while suspended).
// home.sleepScreen: "headlines" (default) | "clock" | "quote" | "minimal" | "today" | "picture" | "pictures"
//   home.sleepCount: headlines shown; home.sleepPicture: the picture for "picture" (a file in <RMSHELL_HOME>/pictures);
//   "pictures" shows the next picture each time (the last one shown is kept in data/sleep_picture.json)
// Preview without sleeping: RMSHELL_PAGE=sleep#today (any mode name after the #)
// Everything here is frozen at the moment of sleeping (root.sleptAt): a redraw would keep the tablet from suspending.
import "QuotesData.js" as QD
import "Pictures.js" as Pic
Item {
    id: slr
    readonly property string mode: startPage.indexOf("sleep#") === 0 ? startPage.split("#")[1] : root.setting("home.sleepScreen", "headlines")
    readonly property bool picMode: mode === "picture" || mode === "pictures"
    property string pic: ""                        // set once below, not bound: a new file arriving must not redraw the glass
    Component.onCompleted: {
        if (!picMode) return
        var last = ""
        try { last = JSON.parse(sys.readData("sleep_picture") || "{}").last || "" } catch (e) {}
        pic = Pic.choose(mode, web.pictures, root.setting("home.sleepPicture", ""), last)
        if (mode === "pictures" && pic !== "") sys.writeData("sleep_picture", JSON.stringify({ last: pic }))
    }

    Column {
        id: sl
        visible: !slr.picMode || slr.pic === ""       // no pictures yet: the plain screen
        spacing: 30
        readonly property string mode: slr.mode
        readonly property bool today: mode === "today"
        readonly property bool hasWx: live.weather.temp !== undefined && !!(sys.config.location && sys.config.location.name || live.weather.daily)
        readonly property var days: (live.weather.daily || []).slice(1, 4)
        readonly property var nextHol: root.nextHoliday(root.sleptAt)
        readonly property var news: (sys.headlines || []).slice(0, 3)
        readonly property var q: QD.QUOTES[QD.qotd(root.sleptAt)]
        Item { visible: !sl.today; width: 1; height: mode === "clock" ? 60 : 120 }
        Text { visible: !sl.today; text: root.t("Sleeping"); font.family: root.serif; font.pixelSize: root.fs(mode === "clock" ? 64 : 120); font.weight: Font.DemiBold }
        Text { visible: mode !== "clock" && !sl.today; text: root.longDate(root.sleptAt) + " · " + root.clock(root.sleptAt); font.family: root.serif; font.pixelSize: root.fs(44) }   // frozen: a redraw would restart the PMIC timer
        Rectangle { visible: mode !== "minimal" && mode !== "clock" && !sl.today; width: 858; height: 3; color: "black" }
        Repeater {
            model: sl.mode === "headlines" ? sys.headlines.slice(0, root.setting("home.sleepCount", 5)) : []
            Column {
                width: 858; spacing: 2
                Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(38) }
            }
        }
        Column {                                       // "Today": a Kindle-style cover (no big clock: it would be wrong while asleep)
            visible: sl.today; width: 858; spacing: 26
            Item { width: 1; height: 50 }
            Text { width: 858; text: root.fmtDate(root.sleptAt, "dddd"); font.family: root.serif; font.pixelSize: root.fs(130); font.weight: Font.DemiBold }
            Text { width: 858; text: root.fullDate(root.sleptAt); font.family: root.serif; font.pixelSize: root.fs(56) }
            Text { text: root.t("Sleeping since %1", root.clock(root.sleptAt)); font.family: root.sans; font.pixelSize: root.fs(26); color: "#555" }
            Rectangle { width: 858; height: 3; color: "black" }
            Column {                                   // weather: today, then the next three days
                visible: sl.hasWx; width: 858; spacing: 14
                Row {
                    spacing: 30
                    Text { text: root.temp(live.weather.temp); font.family: root.serif; font.pixelSize: root.fs(110); font.weight: Font.DemiBold }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { text: root.t(live.weather.text || ""); font.family: root.serif; font.pixelSize: root.fs(40) }   // weather words: see DeskClock.qml
                        Text { text: root.t("High %1   Low %2", root.temp(live.weather.high), root.temp(live.weather.low)); font.family: root.sans; font.pixelSize: root.fs(28); color: "#555" }
                    }
                }
                Row {
                    Repeater {
                        model: sl.days
                        Column {
                            width: 858 / 3; spacing: 2
                            Text { text: root.caps(root.fmtDate(new Date(modelData.date + "T12:00:00"), "ddd")); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
                            Text { text: root.temp(modelData.high) + "  " + root.temp(modelData.low); font.family: root.serif; font.pixelSize: root.fs(38) }
                            Text { width: parent.width - 16; elide: Text.ElideRight; text: root.t(modelData.text || ""); font.family: root.serif; font.pixelSize: root.fs(22); color: "#555" }
                        }
                    }
                }
                Rectangle { width: 858; height: 1; color: "#999" }
            }
            Row {
                visible: !!sl.nextHol && root.setting("home.todayHoliday", true); spacing: 18
                Text { width: 150; text: root.t("HOLIDAY"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; topPadding: 8 }
                Text { width: 690; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(34)
                       text: sl.nextHol ? sl.nextHol[1] + "  ·  " + root.t(sl.nextHol[2]) : "" }
            }
            Column {
                visible: sl.news.length > 0; width: 858; spacing: 14
                Repeater {
                    model: sl.news
                    Column {
                        width: 858; spacing: 2
                        Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                        Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(34) }
                    }
                }
            }
            Text { visible: sys.battery >= 0; text: (sys.charging ? root.t("Battery %1% · charging", sys.battery) : root.t("Battery %1%", sys.battery)) + (sys.marker >= 0 ? "  ·  " + root.t("Marker %1%", sys.marker) : ""); font.family: root.sans; font.pixelSize: root.fs(24); color: "#555" }
        }
        Column {                                       // big clock
            visible: sl.mode === "clock"; width: 858; spacing: 10
            Item { width: 1; height: 120 }
            Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.clock(root.sleptAt)
                   font.family: root.serif; font.pixelSize: root.fs(root.clock24 ? 300 : 230); font.weight: Font.DemiBold }
            Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.longDate(root.sleptAt); font.family: root.serif; font.pixelSize: root.fs(56) }
            Item { width: 1; height: 40 }
            Rectangle { width: 858; height: 3; color: "black" }
        }
        Column {                                       // quote of the day
            visible: sl.mode === "quote"; width: 858; spacing: 20
            Item { width: 1; height: 60 }
            Text { width: 858; wrapMode: Text.WordWrap; text: "“" + sl.q[0] + "”"; font.family: root.serif; font.pixelSize: root.fs(58); font.italic: true }
            Text { text: root.caps(sl.q[1]); font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 3; color: "#555" }
        }
        Item { width: 1; height: sl.today ? 10 : 40 }
        Text { visible: slr.picMode; width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(34)
               text: root.t("No pictures yet. Send some from your phone (Settings › Phone page) or over Bluetooth.") }
        Text { text: root.t("Press the power button to wake"); font.family: root.sans; font.pixelSize: root.fs(28); color: "#555" }
    }

    // A picture filling the whole glass (the page sits 48 px inside the screen edge), in colour, with a small
    // white label at the bottom for the time it went to sleep and the battery.
    Item {
        visible: slr.pic !== ""
        x: -48; y: -48; width: root.width; height: root.height
        Rectangle { anchors.fill: parent; color: "white" }
        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop; horizontalAlignment: Image.AlignHCenter; verticalAlignment: Image.AlignVCenter
            asynchronous: false; cache: false; autoTransform: true; smooth: true
            sourceSize: Qt.size(954, 1696)
            source: slr.pic !== "" ? web.pictureUrl(slr.pic) : ""
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 32
            width: stat.implicitWidth + 44; height: stat.implicitHeight + 18; radius: height / 2
            color: "white"; border.color: "#222"; border.width: 1
            Text {
                id: stat; anchors.centerIn: parent
                text: root.clock(root.sleptAt) + "  ·  " + root.longDate(root.sleptAt)
                      + (sys.battery >= 0 ? "  ·  " + (sys.charging ? root.t("Battery %1% charging", sys.battery) : root.t("Battery %1%", sys.battery)) : "")
                font.family: root.sans; font.pixelSize: root.fs(24); color: "#111"
            }
        }
    }
}
