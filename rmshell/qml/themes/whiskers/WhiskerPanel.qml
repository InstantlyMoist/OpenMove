import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
// A home panel in the cat theme: mode "headlines", "forecast", "notebooks" or "today".
// Shows as many whole rows as fit in `height`; the quote of the day stays at the bottom and is never cut.
Item {
    id: wp
    property string mode: "headlines"
    property string fam: ""
    property color ink: "#4a3322"
    property color orange: "#e8892b"
    property color amber: "#f6c27a"
    property color pink: "#d8606a"
    width: 874
    readonly property int hdrH: 52
    readonly property int rowH: height >= 240 ? 62 : 44
    readonly property real area: height - hdrH
    // height this panel would like, and the least it is useful with
    readonly property int wantH: mode === "forecast" ? hdrH + 128 : mode === "today" ? hdrH + 4 * 34 + 100 : hdrH + 3 * 62
    readonly property int minH: mode === "forecast" ? hdrH + 96 : mode === "today" ? hdrH + 34 + 66 : hdrH + 2 * 44

    readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
    Row {
        visible: wp.headOn
        spacing: 12
        Image { source: "face.svg"; width: 40; height: 40; sourceSize.width: 80 }
        Text { anchors.verticalCenter: parent.verticalCenter; font.family: wp.fam; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: wp.ink
               text: wp.mode === "headlines" ? root.t("Mews") : wp.mode === "forecast" ? root.t("This week") : wp.mode === "notebooks" ? root.t("Notebooks") : root.t("Today") }
    }
    Text { anchors.right: parent.right; y: 10; visible: (wp.mode === "today" && wp.headOn) || wp.mode === "notebooks"
           text: wp.mode === "today" ? root.longDate(root.now) : root.t("OPEN ALL ›")
           font.family: wp.fam; font.pixelSize: root.fs(22); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: wp.orange }
    Rectangle { visible: wp.headOn; y: 44; width: parent.width; height: 4; radius: 2; color: wp.amber }
    MouseArea { width: parent.width; height: wp.hdrH
        onClicked: wp.mode === "notebooks" ? sys.openNotebooks() : wp.mode === "forecast" ? root.go("weather") : wp.mode === "today" ? root.go("app:Quotes") : root.go("news") }

    // ── headlines ──
    Column {
        visible: wp.mode === "headlines"; y: wp.hdrH + 2; width: parent.width
        Repeater { model: wp.mode === "headlines" ? root.newsData.slice(0, Math.min(3, Math.max(1, Math.floor((wp.area - 2) / wp.rowH)))) : []
            Item { width: 874; height: wp.rowH
                Image { x: 2; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; source: "pawo.svg"; sourceSize.width: 56 }
                Text { x: 46; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                       text: modelData.title; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: wp.ink }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") } } }
        Text { visible: root.newsData.length === 0; text: root.t("No mews yet. Check back after a nap."); font.family: wp.fam; font.pixelSize: root.fs(28); color: wp.orange }
    }

    // ── forecast ──
    Row {
        visible: wp.mode === "forecast"; y: wp.hdrH + 2
        Repeater { model: wp.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
            Item { width: 874 / 7; height: wp.area
                readonly property date d: new Date(modelData.date + "T12:00:00")
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.fmtDate(d, "ddd"); font.family: wp.fam; font.pixelSize: root.fs(22); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: index === 0 ? wp.pink : wp.orange }
                Text { y: 26; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: wp.fam; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: wp.ink }
                Text { y: 68; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: wp.fam; font.pixelSize: root.fs(26); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: wp.orange }
                Text { y: 102; visible: wp.area >= 124; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"; font.family: wp.fam; font.pixelSize: root.fs(22); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: modelData.rain >= 50 ? wp.pink : wp.ink }
                Text { y: 132; visible: wp.area >= 190; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: root.t(modelData.text || ""); font.family: wp.fam; font.pixelSize: root.fs(20); color: wp.ink }
            } }
        MouseArea { x: 0; y: 0; width: 874; height: wp.area; onClicked: root.go("weather") }
    }

    // ── notebooks ──
    Column {
        id: nb
        visible: wp.mode === "notebooks"; y: wp.hdrH + 2; width: parent.width
        readonly property var docs: wp.mode === "notebooks" ? sys.recentDocuments(4) : []
        Repeater { model: nb.docs.slice(0, Math.max(1, Math.min(4, Math.floor((wp.area - 2) / wp.rowH))))
            Item { width: 874; height: wp.rowH
                Image { x: 2; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; source: "pawo.svg"; sourceSize.width: 56 }
                Text { x: 46; width: parent.width - 46 - 170; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                       text: modelData.name; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: wp.ink }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       text: modelData.pages === 1 ? root.t("1 page") : root.t("%1 pages", modelData.pages); font.family: wp.fam; font.pixelSize: root.fs(22); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: wp.orange }
                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) } } }
        Text { visible: nb.docs.length === 0 && wp.mode === "notebooks"; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
               text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: wp.fam; font.pixelSize: root.fs(26); color: wp.orange }
    }

    // ── today ──
    Item {
        id: td
        visible: wp.mode === "today"; y: wp.headOn ? wp.hdrH : 0; width: parent.width; height: wp.headOn ? wp.area : wp.height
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
        readonly property real attrH: 26
        function avail(rows) { return height - rows * rowH - attrH - 14 }
        readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                      if (!quoteOn) return Math.max(0, Math.floor(height / rowH))
                                      for (var k = n; k > 0; k--) if (avail(k) >= qText.needH) return k
                                      return 0 }
        Column {
            y: 4; width: parent.width
            Repeater { model: 5
                Item { width: 874; height: td.rowH; visible: td.shown(index)
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 150; elide: Text.ElideRight; font.family: wp.fam; font.pixelSize: root.fs(20); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); font.letterSpacing: 2
                           color: index === 0 ? wp.pink : wp.orange; text: [root.t("HOLIDAY"), root.t("SHOPPING"), root.t("EVENTS"), root.t("HABITS"), root.t("REMINDERS")][index] }
                    Text { anchors.verticalCenter: parent.verticalCenter; x: 160; width: parent.width - 160; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: wp.ink
                           text: { var n
                                   if (index === 0) return td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : ""
                                   if (index === 1) return td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list")
                                   if (index === 2) { n = td.nextEv; return n ? (n.days === 0 ? "" : root.fmtDate(n.date, "ddd d") + ": ") + CL.line(n.evs) : "" }
                                   if (index === 3) return root.t("%1 done today", td.habitsDone)
                                   return RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) } } } }
        }
        Column {
            id: qBox; visible: td.quoteOn; anchors.bottom: parent.bottom; width: parent.width; spacing: 4
            Rectangle { width: parent.width; height: 2; radius: 1; color: wp.amber }
            QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fits); color: wp.ink; family: wp.fam; size: 26; weight: Font.Medium; text: "“" + td.q.t + "”"
                       textItem.font.variableAxes: ({"wght": 500}); measItem.font.variableAxes: ({"wght": 500}) }
            Text { width: parent.width; height: td.attrH; elide: Text.ElideRight; font.family: wp.fam; font.pixelSize: root.fs(20); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); font.letterSpacing: 2; color: wp.orange
                   text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
        }
    }
}
