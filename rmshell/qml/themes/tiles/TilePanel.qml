import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
// A flat coloured tile showing one home panel: mode "headlines", "forecast", "notebooks" or "today".
// Shows as many whole rows as fit; the quote of the day stays at the bottom and is never cut.
Rectangle {
    id: tp
    property string mode: "headlines"
    property string thin: root.sans
    readonly property bool big: mode === "headlines" && height >= 240      // the single large headline of the original news tile
    readonly property int hdrH: 56
    readonly property int pad: 30
    readonly property real area: height - hdrH - 12                         // room for the content under the heading
    readonly property int rowH: 46
    color: mode === "headlines" ? "#c62828" : mode === "forecast" ? "#1f4fd8" : mode === "notebooks" ? "#5a9a00" : "#6a1b9a"
    readonly property color soft: mode === "headlines" ? "#ffd9d9" : mode === "forecast" ? "#cfdcff" : mode === "notebooks" ? "#e0f0c4" : "#e8d2f4"
    readonly property var headline: root.newsData && root.newsData.length > 0 ? root.newsData[0] : null

    Image { x: tp.pad; y: 14; visible: tp.headOn; width: 32; height: 32; sourceSize: Qt.size(64, 64)
            source: tp.mode === "headlines" ? "icons/news.svg" : tp.mode === "forecast" ? "icons/weather.svg" : tp.mode === "notebooks" ? "icons/notes.svg" : "icons/calendar.svg" }
    readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
    Text { x: tp.pad + 46; y: 14; visible: tp.headOn; text: tp.big && tp.headline && tp.headline.feed ? String(tp.headline.feed).toLowerCase()
                                       : tp.mode === "headlines" ? root.t("News").toLowerCase() : tp.mode === "forecast" ? root.t("This week").toLowerCase()
                                       : tp.mode === "notebooks" ? root.t("Notebooks").toLowerCase() : root.t("Today").toLowerCase()
           font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(26); color: tp.soft }
    Text { anchors.right: parent.right; anchors.rightMargin: tp.pad; y: 17; visible: (tp.mode === "today" && tp.headOn) || tp.mode === "notebooks"
           text: tp.mode === "today" ? root.longDate(root.now) : root.t("OPEN ALL ›")
           font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(22); color: tp.soft }
    MouseArea { width: parent.width; height: tp.hdrH; enabled: tp.mode !== "headlines" || !tp.big
        onClicked: tp.mode === "notebooks" ? sys.openNotebooks() : tp.mode === "forecast" ? root.go("weather") : tp.mode === "today" ? root.go("app:Quotes") : root.go("news") }

    // ── headlines: one large headline when there is room, else single lines ──
    Text { visible: tp.big; x: tp.pad; y: 84; width: 814; height: 150; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
           text: tp.headline ? tp.headline.title : root.t("No headlines yet")
           font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(44); lineHeight: 0.95; color: "white" }
    MouseArea { visible: tp.big; anchors.fill: parent
                onClicked: tp.headline ? root.openReader(tp.headline.title, tp.headline.feed, tp.headline.summary || "", tp.headline.link || "") : root.go("news") }
    Column {
        visible: tp.mode === "headlines" && !tp.big; y: tp.hdrH; x: tp.pad; width: 814
        Repeater { model: tp.mode === "headlines" && !tp.big ? root.newsData.slice(0, Math.min(4, Math.max(1, Math.floor(tp.area / 44)))) : []
            Item { width: 814; height: 44
                Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; text: modelData.title
                       font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(32); color: "white" }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") } } }
        Text { visible: root.newsData.length === 0; text: root.t("No headlines yet"); font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(32); color: "white" }
    }

    // ── forecast: seven columns ──
    Row {
        visible: tp.mode === "forecast"; x: tp.pad - 6; y: tp.hdrH - 2
        Repeater { model: tp.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
            Item { width: 826 / 7; height: tp.area
                readonly property date d: new Date(modelData.date + "T12:00:00")
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.fmtDate(d, "ddd").toLowerCase()
                       font.family: tp.thin; font.weight: index === 0 ? Font.Normal : Font.Light; font.pixelSize: root.fs(22); color: index === 0 ? "white" : tp.soft }
                Text { y: 26; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(38); color: "white" }
                Text { y: 70; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(26); color: tp.soft }
                Text { y: 108; visible: tp.area >= 130; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"
                       font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(22); color: modelData.rain >= 50 ? "white" : tp.soft }
                Text { y: 140; visible: tp.area >= 170; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: root.t(modelData.text || ""); font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(20); color: tp.soft }
            } }
        MouseArea { x: 0; y: 0; width: 826; height: tp.area; onClicked: root.go("weather") }
    }

    // ── notebooks: one line each ──
    Column {
        id: nb
        visible: tp.mode === "notebooks"; y: tp.hdrH; x: tp.pad; width: 814
        readonly property var docs: tp.mode === "notebooks" ? sys.recentDocuments(4) : []
        Repeater { model: nb.docs.slice(0, Math.max(1, Math.min(4, Math.floor(tp.area / tp.rowH))))
            Item { width: 814; height: tp.rowH
                Rectangle { x: 0; y: 3; width: 34; height: 40; color: "transparent"; border.width: modelData.thumb ? 2 : 0; border.color: tp.soft
                    Image { anchors.fill: parent; anchors.margins: 2; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; sourceSize: Qt.size(34, 40)
                            source: modelData.thumb ? "file://" + modelData.thumb : "" } }
                Text { x: 48; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48 - 140; elide: Text.ElideRight; text: modelData.name
                       font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(32); color: "white" }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       text: modelData.pages === 1 ? root.t("1 page") : root.t("%1 pages", modelData.pages); font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(22); color: tp.soft }
                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) } } }
        Text { visible: nb.docs.length === 0 && tp.mode === "notebooks"; width: 814; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
               text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(30); color: tp.soft }
    }

    // ── today ──
    Item {
        id: td
        visible: tp.mode === "today"; x: tp.pad; y: tp.headOn ? tp.hdrH : 14; width: 814; height: tp.headOn ? tp.area : tp.height - 14 - 12
        readonly property var tick: root.now
        readonly property var nextHol: root.nextHoliday(root.now)
        readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
        readonly property var nextEv: { var t = tick; return CL.next(CL.parse(sys.readData("calendar")), root.now, 30) }
        readonly property int habitsDone: { var t = tick; return HL.doneCount(sys.readData("habits_list"), sys.readData("habits"), root.fmtDate(root.now, "yyyy-MM-dd")) }
        readonly property var rem: { var t = tick; return RL.next(sys.readData("reminders"), root.now.getTime(), 3) }
        QuoteOfDay { id: qod }
        readonly property var q: qod.q
        readonly property bool quoteOn: root.setting("home.todayQuote", true)
        readonly property var want: [root.setting("home.todayHoliday", true) && !!nextHol, root.setting("home.todayShopping", true),
                                     root.setting("home.todayEvents", true) && !!nextEv, root.setting("home.todayHabits", true), root.setting("home.todayReminders", true) && rem.length > 0]
        readonly property int rowH: 34
        function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
        readonly property real attrH: 24
        function avail(rows) { return height - rows * rowH - attrH - 14 }
        readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                      if (!quoteOn) return Math.max(0, Math.floor(height / rowH))
                                      for (var k = n; k > 0; k--) if (avail(k) >= qText.needH) return k
                                      return 0 }
        Column {
            width: parent.width
            Repeater { model: 5
                Item { width: 814; height: td.rowH; visible: td.shown(index)
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 150; elide: Text.ElideRight; font.family: tp.thin; font.weight: Font.Normal; font.pixelSize: root.fs(20); font.letterSpacing: 2; color: tp.soft
                           text: [root.t("HOLIDAY"), root.t("SHOPPING"), root.t("EVENTS"), root.t("HABITS"), root.t("REMINDERS")][index] }
                    Text { anchors.verticalCenter: parent.verticalCenter; x: 160; width: parent.width - 160; elide: Text.ElideRight; font.family: tp.thin; font.weight: Font.Light; font.pixelSize: root.fs(28); color: "white"
                           text: { var n
                                   if (index === 0) return td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : ""
                                   if (index === 1) return td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list")
                                   if (index === 2) { n = td.nextEv; return n ? (n.days === 0 ? "" : root.fmtDate(n.date, "ddd d") + ": ") + CL.line(n.evs) : "" }
                                   if (index === 3) return root.t("%1 done today", td.habitsDone)
                                   return RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) } } } }
        }
        Column {
            id: qBox; visible: td.quoteOn; anchors.bottom: parent.bottom; width: parent.width; spacing: 4
            Rectangle { width: parent.width; height: 1; color: tp.soft; opacity: 0.6 }
            QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fits); lineHeight: 0.95; family: tp.thin; weight: Font.Light; size: 27; text: "“" + td.q.t + "”" }
            Text { width: parent.width; height: td.attrH; elide: Text.ElideRight; font.family: tp.thin; font.weight: Font.Normal; font.pixelSize: root.fs(20); font.letterSpacing: 2; color: tp.soft
                   text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
        }
    }
}
