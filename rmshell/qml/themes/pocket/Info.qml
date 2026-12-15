import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
// Pocket information panel: a dotted LCD box with an inverted title bar. mode "headlines", "forecast",
// "notebooks" or "today" (holiday, shopping, events, habits, quote). Adapts to the height it gets.
Item {
    id: pn
    property string mode: "headlines"
    readonly property color bg: "#b9c4a2"
    readonly property color ink: "#1f2a1a"
    readonly property color dim: "#7b8a66"
    FontLoader { id: sk; source: "fonts/Silkscreen-Regular.ttf" }
    FontLoader { id: skb; source: "fonts/Silkscreen-Bold.ttf" }
    FontLoader { id: vtf; source: "fonts/VT323-Regular.ttf" }
    readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
    readonly property real bodyY: headOn ? 46 : 6
    readonly property real bodyH: height - bodyY - 6
    readonly property real bodyW: width - 6
    signal opened()

    Dotted { anchors.fill: parent; ink: pn.ink }
    Rectangle { visible: pn.headOn; x: 3; y: 3; width: parent.width - 6; height: 40; color: pn.ink
        Text { x: 14; anchors.verticalCenter: parent.verticalCenter; font.family: skb.name; font.pixelSize: root.fs(20); color: pn.bg
               text: pn.mode === "headlines" ? root.t("HEADLINES") : pn.mode === "forecast" ? root.t("THIS WEEK") : pn.mode === "notebooks" ? root.t("NOTEBOOKS") : root.t("TODAY") }
        Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; font.family: sk.name; font.pixelSize: root.fs(18); color: pn.bg
               elide: Text.ElideRight; width: Math.min(implicitWidth, 420); horizontalAlignment: Text.AlignRight
               text: pn.mode === "headlines" ? (sys.newsUpdated ? root.t("UPD %1", sys.newsUpdated) : root.t("WAITING"))
                   : pn.mode === "forecast" ? root.caps(sys.config.location ? (sys.config.location.name || "") : "")
                   : pn.mode === "notebooks" ? root.t("OPEN ALL ›") : root.caps(root.longDate(root.now)) }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); pn.opened() } }
    }

    // ── headlines ──
    readonly property int hlRows: Math.max(1, Math.min(3, Math.floor(bodyH / 60)))
    Column {
        visible: pn.mode === "headlines"; x: 3; y: pn.bodyY; width: pn.bodyW
        Repeater {
            model: pn.mode === "headlines" ? (root.newsData || []).slice(0, pn.hlRows) : []
            Item { width: pn.bodyW; height: pn.bodyH / pn.hlRows
                Rectangle { visible: index > 0; x: 12; width: parent.width - 24; height: 2; color: pn.dim }
                Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: ">"; font.family: skb.name; font.pixelSize: root.fs(24); color: pn.ink }
                Text { x: 44; width: parent.width - 60; height: parent.height - 4; y: 2; verticalAlignment: Text.AlignVCenter; text: modelData.title; font.family: vtf.name; font.pixelSize: root.fs(31); lineHeight: 0.85
                       color: pn.ink; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
            }
        }
    }
    Text { visible: pn.mode === "headlines" && (root.newsData || []).length === 0; x: 20; y: pn.bodyY + 6; width: parent.width - 40; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
           text: root.t("No headlines yet. They arrive with the next refresh."); font.family: vtf.name; font.pixelSize: root.fs(32); color: pn.dim }

    // ── forecast ──
    Row {
        visible: pn.mode === "forecast"; x: 3; y: pn.bodyY
        Repeater {
            model: pn.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
            Item { width: pn.bodyW / 7; height: pn.bodyH
                readonly property date d: new Date(modelData.date + "T12:00:00")
                Rectangle { visible: index > 0; x: 0; y: 6; width: 2; height: parent.height - 12; color: pn.dim }
                Text { y: 2; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? root.t("TODAY") : root.caps(root.fmtDate(d, "ddd"))
                       font.family: skb.name; font.pixelSize: root.fs(18); color: pn.ink }
                Text { y: 20; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: vtf.name; font.pixelSize: root.fs(48); color: pn.ink }
                Text { y: 62; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: vtf.name; font.pixelSize: root.fs(32); color: pn.dim }
                Rectangle { x: (parent.width - 70) / 2; y: pn.bodyH - 28; width: 70; height: 24; color: modelData.rain >= 50 ? pn.ink : "transparent"; border.width: 2; border.color: pn.ink
                    Text { anchors.centerIn: parent; text: modelData.rain + "%"; font.family: sk.name; font.pixelSize: root.fs(16); color: modelData.rain >= 50 ? pn.bg : pn.ink } }
            }
        }
    }
    Text { visible: pn.mode === "forecast" && !(root.wxData.daily || []).length; x: 20; y: pn.bodyY + 6; width: parent.width - 40; wrapMode: Text.WordWrap
           text: root.t("Waiting for weather..."); font.family: vtf.name; font.pixelSize: root.fs(32); color: pn.dim }

    // ── notebooks: side by side tiles when short, thumbnail over title when tall ──
    readonly property bool tall: bodyH >= 230
    Row {
        id: nbRow
        visible: pn.mode === "notebooks"; x: 12; y: pn.bodyY + 6; spacing: 10
        readonly property var docs: pn.mode === "notebooks" ? sys.recentDocuments(4) : []
        readonly property real tw: (pn.width - 24 - 30) / 4
        Repeater {
            model: nbRow.docs
            Item { width: nbRow.tw; height: pn.bodyH - 12
                readonly property real th: pn.tall ? height - 80 : height
                readonly property real tiw: pn.tall ? width : Math.min(width * 0.45, th * 0.74)
                Rectangle { id: thumb; width: parent.tiw; height: parent.th; color: pn.bg; border.width: 3; border.color: pn.ink
                    Image { anchors.fill: parent; anchors.margins: 3; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; smooth: false
                            sourceSize: Qt.size(220, 300); source: modelData.thumb ? "file://" + modelData.thumb : "" }
                    Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: sk.name; font.pixelSize: root.fs(pn.tall ? 16 : 12); color: pn.dim } }
                Column {
                    x: pn.tall ? 0 : thumb.width + 8; y: pn.tall ? thumb.height + 4 : 0; width: pn.tall ? parent.width : parent.width - thumb.width - 8
                    Text { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: pn.tall ? 2 : 3; elide: Text.ElideRight; lineHeight: 0.85
                           text: modelData.name; font.family: vtf.name; font.pixelSize: root.fs(27); color: pn.ink }
                    Text { width: parent.width; elide: Text.ElideRight; visible: pn.tall; text: modelData.pages === 1 ? root.t("1 PAGE") : root.t("%1 PAGES", modelData.pages); font.family: sk.name; font.pixelSize: root.fs(16); color: pn.dim }
                }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.openDocument(modelData.id) } }
            }
        }
    }
    Text { visible: pn.mode === "notebooks" && nbRow.docs.length === 0; x: 20; y: pn.bodyY + 6; width: parent.width - 40; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
           text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: vtf.name; font.pixelSize: root.fs(30); color: pn.dim }

    // ── today: the quote is pinned to the bottom, rows that do not fit are dropped from the bottom ──
    Item {
        id: td
        visible: pn.mode === "today"; x: 3; y: pn.bodyY; width: pn.bodyW; height: pn.bodyH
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
        Text { id: qM; visible: false; text: "Ag"; font.family: vtf.name; font.pixelSize: root.fs(29) }
        readonly property real rowH: 32
        readonly property real qFix: 2 + 6 + 20 + 6                     // rule, gaps, author line
        function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
        function avail(rows) { return height - 4 - rows * rowH - qFix }
        readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                      if (!quoteOn) return Math.max(0, Math.floor((height - 4) / rowH))
                                      for (var k = n; k > 0; k--) if (avail(k) >= qText.needH) return k
                                      return 0 }
        Column {
            x: 12; y: 4; width: parent.width - 24
            Repeater {
                model: 5
                Item { width: parent.width; height: td.shown(index) ? td.rowH : 0; visible: td.shown(index)
                    Rectangle { y: 4; width: 124; height: 24; color: pn.ink
                        Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                               text: root.t(["HOLIDAY", "SHOPPING", "EVENTS", "HABITS", "REMINDERS"][index]); font.family: sk.name; font.pixelSize: root.fs(15); color: pn.bg } }
                    Text { x: 138; width: parent.width - 138; height: parent.height; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; font.family: vtf.name; font.pixelSize: root.fs(31); color: pn.ink
                           text: index === 0 ? (td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : "")
                               : index === 1 ? (td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list"))
                               : index === 2 ? (td.nextEv ? (td.nextEv.days === 0 ? "" : root.fmtDate(td.nextEv.date, "ddd d") + ": ") + CL.line(td.nextEv.evs) : "")
                               : index === 3 ? root.t("%1 done today", td.habitsDone)
                               : RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) }
                }
            }
        }
        Column {
            id: qBox; visible: td.quoteOn; anchors.bottom: parent.bottom; x: 12; width: parent.width - 24; spacing: 6
            Rectangle { width: parent.width; height: 2; color: pn.dim }
            QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fits); lineHeight: 0.85; italic: false; family: vtf.name; size: 29; color: pn.ink; text: "“" + td.q.t + "”" }
            Text { width: parent.width; elide: Text.ElideRight; height: 20; font.family: sk.name; font.pixelSize: root.fs(15); color: pn.dim
                   text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
        }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.go("app:Quotes") } }
    }
}
