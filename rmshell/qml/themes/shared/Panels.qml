import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
// The information panels of the Space and Plants home screens, in the theme's colours:
// mode "headlines", "forecast", "notebooks" or "today" (holiday, shopping, events, habits, quote).
// The same settings as the standard home screen apply (home.today*, home.quoteSource).
Item {
    id: pn
    property string mode: "headlines"
    property color ink: "white"
    property color dim: "#aaa"
    property color rule: "#666"
    property color hot: "#e8a94a"            // heading dot and the first label colour
    property color cool: "#6fa8e8"
    property color good: "#6fd09a"
    property string head: root.serif         // heading font (numbers, titles)
    property string body: root.serif
    property color card: "transparent"       // behind the notebook thumbnails
    property string label: ""                // heading text; empty = the default for the mode
    width: 858
    height: mode === "headlines" ? 340 : mode === "forecast" ? 296 : mode === "notebooks" ? 306 : 312

    readonly property string title: label !== "" ? label
        : mode === "headlines" ? root.t("HEADLINES") : mode === "forecast" ? root.t("THIS WEEK")
        : mode === "notebooks" ? root.t("NOTEBOOKS") : root.t("TODAY")

    // heading line
    readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
    Rectangle { width: parent.width; height: 3; color: pn.rule }
    Rectangle { visible: pn.headOn; y: 18; width: 12; height: 12; radius: 6; color: pn.hot }
    Text { visible: pn.headOn; x: 24; y: 12; text: pn.title; font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 4; color: pn.ink }
    Text { visible: pn.headOn; y: 14; anchors.right: parent.right; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.dim
           text: pn.mode === "notebooks" ? root.t("OPEN ALL ›") : pn.mode === "forecast" ? root.caps(sys.config.location ? (sys.config.location.name || "") : "")
               : pn.mode === "today" ? root.caps(root.longDate(root.now)) : root.t("NEWS ›") }
    MouseArea { x: 0; y: 0; width: parent.width; height: 52
                onClicked: pn.mode === "notebooks" ? sys.openNotebooks() : pn.mode === "forecast" ? root.go("weather") : pn.mode === "today" ? root.go("app:Quotes") : root.go("news") }

    // ── headlines ──
    Column {
        visible: pn.mode === "headlines"; y: 58; width: parent.width
        Text { visible: root.newsData.length === 0; width: parent.width; height: 120; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
               text: root.t("Waiting for the news..."); font.family: pn.body; font.pixelSize: root.fs(30); font.italic: true; color: pn.dim }
        Repeater {
            model: pn.mode === "headlines" ? root.newsData.slice(0, 3) : []
            Item {
                width: 858; height: 94
                Text { id: ht; width: parent.width; y: 2; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.95
                       text: modelData.title; font.family: pn.head; font.pixelSize: root.fs(26) > 27 ? 27 : root.fs(26); color: pn.ink }   // two lines must stay above the source line at y 72
                Text { y: 72; width: parent.width; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: pn.dim
                       text: root.caps((modelData.feed || "") + (modelData.when ? "  ·  " + root.t(root.ago(modelData.when)) : "")) }
                Rectangle { y: 93; width: parent.width; height: 1; color: pn.rule; opacity: 0.6 }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
            }
        }
    }

    // ── forecast ──
    Row {
        visible: pn.mode === "forecast"; y: 62
        Repeater {
            model: pn.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
            Item {
                width: 858 / 7; height: 230
                readonly property date d: new Date(modelData.date + "T12:00:00")
                Text { y: 4; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? root.t("TODAY") : root.caps(root.fmtDate(d, "ddd"))
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: index === 0 ? pn.hot : pn.dim }
                Text { y: 36; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: pn.head; font.pixelSize: root.fs(46); color: pn.ink }
                Text { y: 96; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: pn.head; font.pixelSize: root.fs(32); color: pn.dim }
                Text { y: 146; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: root.t(modelData.text || ""); font.family: pn.body; font.pixelSize: root.fs(20); color: pn.ink }
                Text { y: 202; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: modelData.rain >= 50 ? pn.cool : pn.dim }
            }
        }
    }

    // ── notebooks ──
    Row {
        id: nbRow
        visible: pn.mode === "notebooks"; y: 62; spacing: 14
        readonly property var docs: pn.mode === "notebooks" ? sys.recentDocuments(4) : []
        Repeater {
            model: nbRow.docs
            Item {
                width: 204; height: 240
                Rectangle { width: 204; height: 150; color: pn.card; border.width: 2; border.color: pn.rule
                    Image { anchors.fill: parent; anchors.margins: 3; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; sourceSize: Qt.size(204, 150)
                            source: modelData.thumb ? "file://" + modelData.thumb : "" }
                    Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: root.sans
                           font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.dim } }
                Text { y: 156; width: 204; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.9
                       text: modelData.name; font.family: pn.head; font.pixelSize: root.fs(22); color: pn.ink }
                Text { y: 214; text: modelData.pages === 1 ? root.t("1 PAGE") : root.t("%1 PAGES", modelData.pages); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: pn.dim }
                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
            }
        }
    }
    Text { visible: pn.mode === "notebooks" && nbRow.docs.length === 0; y: 72; width: parent.width; wrapMode: Text.WordWrap
           text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: pn.body; font.pixelSize: root.fs(30); font.italic: true; color: pn.dim }

    // ── today ──
    Item {                                   // rows on top, the quote pinned at the bottom; rows that don't fit give way
        id: td
        visible: pn.mode === "today"; y: pn.headOn ? 58 : 14; width: parent.width; height: pn.height - (pn.headOn ? 58 : 14) - 8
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
        function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
        Text { id: tdRowM; visible: false; text: "Ag"; font.family: pn.body; font.pixelSize: root.fs(28) }
        function avail(rows) { return height - rows * (tdRowM.implicitHeight + 6) - tdAttr.implicitHeight - 20 }
        readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                      if (!quoteOn) return Math.max(0, Math.floor((height + 6) / (tdRowM.implicitHeight + 6)))
                                      for (var k = n; k > 0; k--) if (avail(k) >= tdQText.needH) return k
                                      return 0 }
        Column { width: parent.width; spacing: 6
            Row { spacing: 14; visible: td.shown(0)
                Text { width: 150; topPadding: 8; text: root.t("HOLIDAY"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.hot }
                Text { width: 694; elide: Text.ElideRight; color: pn.ink; font.family: pn.body; font.pixelSize: root.fs(28)
                       text: td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : "" } }
            Row { spacing: 14; visible: td.shown(1)
                Text { width: 150; topPadding: 8; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("SHOPPING"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.good }
                Text { width: 694; elide: Text.ElideRight; color: pn.ink; font.family: pn.body; font.pixelSize: root.fs(28)
                       text: td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list") } }
            Row { spacing: 14; visible: td.shown(2)
                Text { width: 150; topPadding: 8; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("EVENTS"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.cool }
                Text { width: 694; elide: Text.ElideRight; color: pn.ink; font.family: pn.body; font.pixelSize: root.fs(28)
                       text: { var n = td.nextEv; return n ? (n.days === 0 ? "" : root.fmtDate(n.date, "ddd d") + ": ") + CL.line(n.evs) : "" } } }
            Row { spacing: 14; visible: td.shown(3)
                Text { width: 150; topPadding: 8; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("HABITS"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.hot }
                Text { width: 694; elide: Text.ElideRight; color: pn.ink; font.family: pn.body; font.pixelSize: root.fs(28); text: root.t("%1 done today", td.habitsDone) } }
            Row { spacing: 14; visible: td.shown(4)
                Text { width: 150; topPadding: 8; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("REMINDERS"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: pn.cool }
                Text { width: 694; elide: Text.ElideRight; color: pn.ink; font.family: pn.body; font.pixelSize: root.fs(28)
                       text: RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) } }
        }
        Column { id: tdQ; anchors.bottom: parent.bottom; width: parent.width; spacing: 6; visible: td.quoteOn
            Rectangle { width: parent.width; height: 1; color: pn.rule }
            QuoteFit { id: tdQText; width: parent.width; maxH: td.avail(td.fits); color: pn.ink; lineHeight: 0.95; family: pn.body; size: 28; text: "“" + td.q.t + "”" }
            Text { id: tdAttr; width: parent.width; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2.5; color: pn.dim
                   text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
        }
    }
}
