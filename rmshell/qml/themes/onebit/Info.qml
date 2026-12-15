import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
// One-Bit information panel, drawn inside a Win: mode "headlines", "forecast", "notebooks" or "today"
// (holiday, shopping, events, habits, quote). Black and white only; adapts to the height it gets.
Item {
    id: pn
    property string mode: "headlines"
    width: parent ? parent.width : 870
    height: parent ? parent.height : 200
    FontLoader { id: ft; source: "fonts/Silkscreen-Regular.ttf" }
    FontLoader { id: px; source: "fonts/PixelifySans.ttf" }

    // ── headlines ──
    readonly property int hlRows: Math.max(1, Math.min(6, Math.floor((height - 4) / 80)))
    Column {
        visible: pn.mode === "headlines"; y: 2; width: parent.width
        Repeater {
            model: pn.mode === "headlines" ? (root.newsData || []).slice(0, pn.hlRows) : []
            Item { width: pn.width; height: (pn.height - 4) / pn.hlRows
                Rectangle { visible: index > 0; width: parent.width; height: 2; color: "black" }
                Rectangle { x: 26; y: parent.height / 2 - 7; width: 14; height: 14; color: "black" }
                Text { x: 62; width: parent.width - 90; height: parent.height - 8; y: 4; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                       verticalAlignment: Text.AlignVCenter; text: modelData.title; font.family: px.name; font.pixelSize: root.fs(27); lineHeight: 0.9 }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.source || modelData.feed, modelData.summary || "", modelData.link || "") }
            }
        }
    }
    Text { visible: pn.mode === "headlines" && (root.newsData || []).length === 0; x: 30; y: 0; width: parent.width - 60; height: Math.min(parent.height, 120); verticalAlignment: Text.AlignVCenter
           wrapMode: Text.WordWrap; text: root.t("Waiting for the news..."); font.family: px.name; font.pixelSize: root.fs(30) }

    // ── forecast ──
    Row {
        visible: pn.mode === "forecast"
        Repeater {
            model: pn.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
            Item { width: pn.width / 7; height: pn.height
                readonly property date d: new Date(modelData.date + "T12:00:00")
                Rectangle { visible: index > 0; width: 2; height: parent.height; color: "black" }
                Rectangle { x: 2; y: 0; width: parent.width - 2; height: 36; color: index === 0 ? "black" : "white"
                    Text { anchors.centerIn: parent; text: index === 0 ? root.t("TODAY") : root.caps(root.fmtDate(d, "ddd")); font.family: ft.name; font.pixelSize: root.fs(18); color: index === 0 ? "white" : "black" } }
                Rectangle { x: 0; y: 36; width: parent.width; height: 2; color: "black" }
                Text { y: 42; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: px.name; font.pixelSize: root.fs(44); font.weight: Font.Bold }
                Text { y: 96; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: px.name; font.pixelSize: root.fs(30) }
                Text { y: 138; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; maximumLineCount: 1
                       text: root.t(modelData.text || ""); font.family: px.name; font.pixelSize: root.fs(20) }
                Rectangle { visible: pn.height >= 196; x: (parent.width - 72) / 2; y: 168; width: 72; height: 26; color: modelData.rain >= 50 ? "black" : "white"; border.width: 2
                    Text { anchors.centerIn: parent; text: modelData.rain + "%"; font.family: ft.name; font.pixelSize: root.fs(16); color: modelData.rain >= 50 ? "white" : "black" } }
            }
        }
    }
    Text { visible: pn.mode === "forecast" && !(root.wxData.daily || []).length; x: 30; y: 0; width: parent.width - 60; height: Math.min(parent.height, 120); verticalAlignment: Text.AlignVCenter
           wrapMode: Text.WordWrap; text: root.t("Waiting for weather..."); font.family: px.name; font.pixelSize: root.fs(30) }

    // ── notebooks ──
    Row {
        id: nbRow
        visible: pn.mode === "notebooks"; x: 12; y: 10; spacing: 12
        readonly property var docs: pn.mode === "notebooks" ? sys.recentDocuments(4) : []
        Repeater {
            model: nbRow.docs
            Item { width: (pn.width - 24 - 36) / 4; height: pn.height - 20
                Rectangle { id: th; width: parent.width; height: parent.height - 40; color: "white"; border.width: 3
                    Image { anchors.fill: parent; anchors.margins: 3; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; smooth: false
                            sourceSize: Qt.size(220, 300); source: modelData.thumb ? "file://" + modelData.thumb : "" }
                    Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: ft.name; font.pixelSize: root.fs(18) } }
                Text { y: th.height + 4; width: parent.width; elide: Text.ElideRight; text: modelData.name; font.family: px.name; font.pixelSize: root.fs(23); font.weight: Font.Bold }
                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
            }
        }
    }
    Text { visible: pn.mode === "notebooks" && nbRow.docs.length === 0; x: 30; y: 0; width: parent.width - 60; height: Math.min(parent.height, 120); verticalAlignment: Text.AlignVCenter
           wrapMode: Text.WordWrap; text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: px.name; font.pixelSize: root.fs(26) }

    // ── today: the quote is pinned to the bottom, rows that do not fit are dropped from the bottom ──
    Item {
        id: td
        visible: pn.mode === "today"; anchors.fill: parent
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
        readonly property real rowH: 38
        readonly property real qFix: 2 + 10 + 22 + 10          // rule, gaps, author line
        function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
        function avail(rows) { return height - 12 - rows * rowH - qFix }
        readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                      if (!quoteOn) return Math.max(0, Math.floor((height - 12) / rowH))
                                      for (var k = n; k > 0; k--) if (avail(k) >= qText.needH) return k
                                      return 0 }
        Column {
            x: 20; y: 8; width: parent.width - 40
            Repeater {
                model: 5
                Item { width: parent.width; height: td.shown(index) ? td.rowH : 0; visible: td.shown(index)
                    Rectangle { y: 5; width: 150; height: 28; color: "black"
                        Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                               text: root.t(["HOLIDAY", "SHOPPING", "EVENTS", "HABITS", "REMINDERS"][index]); font.family: ft.name; font.pixelSize: root.fs(16); color: "white" } }
                    Text { x: 166; y: 2; width: parent.width - 166; height: 34; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; font.family: px.name; font.pixelSize: root.fs(26)
                           text: index === 0 ? (td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : "")
                               : index === 1 ? (td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list"))
                               : index === 2 ? (td.nextEv ? (td.nextEv.days === 0 ? "" : root.fmtDate(td.nextEv.date, "ddd d") + ": ") + CL.line(td.nextEv.evs) : "")
                               : index === 3 ? root.t("%1 done today", td.habitsDone)
                               : RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) }
                }
            }
        }
        Column {
            id: qBox; visible: td.quoteOn; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; x: 20; width: parent.width - 40; spacing: 10
            Rectangle { width: parent.width; height: 2; color: "black" }
            QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fits); lineHeight: 0.95; italic: false; color: "black"; family: px.name; size: 26; text: "“" + td.q.t + "”" }
            Text { width: parent.width; elide: Text.ElideRight; height: 22; font.family: ft.name; font.pixelSize: root.fs(16)
                   text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
        }
        MouseArea { anchors.fill: parent; onClicked: root.go("app:Quotes") }
    }
}
