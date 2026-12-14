import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
// Terminal output for the home screen: mode "headlines", "forecast", "notebooks" or "today".
// Shows as many whole rows as fit in `height`; the quote of the day stays at the bottom and is never cut.
Item {
    id: tp
    property string mode: "headlines"
    property string mono: ""
    property color fg: "#33ff66"
    property color dim: "#1d9c3e"
    property color amber: "#ffb000"
    width: 866
    readonly property int hdrH: 46
    readonly property int rowH: 40
    readonly property int fit: Math.max(0, Math.floor((height - hdrH) / rowH))
    // height this panel would like, and the least it is useful with
    readonly property int wantH: mode === "forecast" ? hdrH + 7 * rowH : mode === "today" ? hdrH + 4 * rowH + 150 : hdrH + 4 * rowH
    readonly property int minH: mode === "today" ? hdrH + 106 : hdrH + 2 * rowH

    readonly property string cmd: mode === "headlines" ? "$ head -n4 news.log" : mode === "forecast" ? "$ forecast --week"
                                : mode === "notebooks" ? "$ ls -t notebooks/" : "$ cat today.txt"
    Text { id: hd; text: tp.cmd; font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.fg }
    Text { visible: tp.mode === "today"; anchors.right: parent.right; anchors.baseline: hd.baseline; text: root.fullDate(root.now); font.family: tp.mono; font.pixelSize: root.fs(34); color: tp.dim }
    MouseArea { width: parent.width; height: tp.hdrH
        onClicked: tp.mode === "notebooks" ? sys.openNotebooks() : tp.mode === "forecast" ? root.go("weather") : tp.mode === "today" ? root.go("app:Quotes") : root.go("news") }

    // ── headlines ──
    Column {
        visible: tp.mode === "headlines"; y: tp.hdrH; width: parent.width
        Repeater { model: tp.mode === "headlines" ? root.newsData.slice(0, Math.min(4, tp.fit)) : []
            Item { width: 866; height: tp.rowH
                Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight
                       text: "> " + modelData.title; font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.fg }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") } } }
        Text { visible: root.newsData.length === 0; text: root.t("(no headlines yet)"); font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.dim }
    }

    // ── forecast: one line per day ──
    Column {
        visible: tp.mode === "forecast"; y: tp.hdrH; width: parent.width
        Repeater { model: tp.mode === "forecast" ? (root.wxData.daily || []).slice(0, Math.min(7, tp.fit)) : []
            Item { width: 866; height: tp.rowH
                readonly property date d: new Date(modelData.date + "T12:00:00")
                readonly property color c: index === 0 ? tp.amber : tp.fg
                Text { x: 0; anchors.verticalCenter: parent.verticalCenter; text: root.fmtDate(parent.d, "ddd").toLowerCase(); font.family: tp.mono; font.pixelSize: root.fs(38); color: parent.c }
                Text { x: 84; anchors.verticalCenter: parent.verticalCenter; text: root.temp(modelData.high); font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.fg }
                Text { x: 190; anchors.verticalCenter: parent.verticalCenter; text: root.temp(modelData.low); font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.dim }
                Text { x: 296; width: 480; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: root.t(modelData.text || ""); font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.fg }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData.rain + "%"; font.family: tp.mono; font.pixelSize: root.fs(38); color: modelData.rain >= 50 ? tp.amber : tp.dim }
                MouseArea { anchors.fill: parent; onClicked: root.go("weather") } } }
        Text { visible: !root.wxData.daily; text: root.t("temp: waiting for data..."); font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.dim }
    }

    // ── notebooks ──
    Column {
        id: nb
        visible: tp.mode === "notebooks"; y: tp.hdrH; width: parent.width
        readonly property var docs: tp.mode === "notebooks" ? sys.recentDocuments(4) : []
        Repeater { model: nb.docs.slice(0, Math.min(4, tp.fit))
            Item { width: 866; height: tp.rowH
                Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 230; elide: Text.ElideRight
                       text: "[" + (index + 1) + "] " + modelData.name; font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.fg }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       text: modelData.pages === 1 ? root.t("1 page") : root.t("%1 pages", modelData.pages); font.family: tp.mono; font.pixelSize: root.fs(34); color: tp.dim }
                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) } } }
        Text { visible: nb.docs.length === 0 && tp.mode === "notebooks"; width: 866; wrapMode: Text.WordWrap; maximumLineCount: Math.max(1, tp.fit); elide: Text.ElideRight
               text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.dim }
    }

    // ── today ──
    Item {
        id: td
        visible: tp.mode === "today"; y: tp.hdrH; width: parent.width; height: tp.height - tp.hdrH
        readonly property var tick: root.now
        readonly property var nextHol: root.nextHoliday(root.now)
        readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
        readonly property var nextEv: { var t = tick; return CL.next(CL.parse(sys.readData("calendar")), root.now, 30) }
        readonly property int habitsDone: { var t = tick; return HL.doneCount(sys.readData("habits_list"), sys.readData("habits"), root.fmtDate(root.now, "yyyy-MM-dd")) }
        QuoteOfDay { id: qod }
        readonly property var q: qod.q
        readonly property bool quoteOn: root.setting("home.todayQuote", true)
        readonly property var want: [root.setting("home.todayHoliday", true) && !!nextHol, root.setting("home.todayShopping", true),
                                     root.setting("home.todayEvents", true) && !!nextEv, root.setting("home.todayHabits", true)]
        function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
        Text { id: qM; visible: false; text: "Ag"; font.family: tp.mono; font.pixelSize: root.fs(36) }
        readonly property real attrH: tp.rowH - 6
        function linesLeft(rows) { return Math.floor((height - rows * tp.rowH - attrH - 16) / qM.implicitHeight) }
        // up to 3 lines when every row fits, else down to 2 to keep rows, 1 when the panel is small
        readonly property int qLines: { var n = want.filter(function (w) { return w }).length
                                        return Math.max(1, Math.min(3, Math.max(linesLeft(n), Math.min(2, linesLeft(1))))) }
        readonly property int fits: Math.max(0, Math.floor((height - (quoteOn ? qBox.height + 4 : 0)) / tp.rowH))
        Column {
            width: parent.width
            Repeater { model: 4
                Item { width: 866; height: tp.rowH; visible: td.shown(index)
                    Text { id: k; anchors.verticalCenter: parent.verticalCenter; width: 150; font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.amber
                           text: [root.t("HOLIDAY"), root.t("SHOPPING"), root.t("EVENTS"), root.t("HABITS")][index].toLowerCase() + ":" }
                    Text { anchors.verticalCenter: parent.verticalCenter; x: 170; width: parent.width - 170; elide: Text.ElideRight; font.family: tp.mono; font.pixelSize: root.fs(38); color: tp.fg
                           text: { var n
                                   if (index === 0) return td.nextHol ? td.nextHol[1] + " · " + root.t(td.nextHol[2]) : ""
                                   if (index === 1) return td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list")
                                   if (index === 2) { n = td.nextEv; return n ? (n.days === 0 ? "" : root.fmtDate(n.date, "ddd d") + ": ") + CL.line(n.evs) : "" }
                                   return root.t("%1 done today", td.habitsDone) } } } }
        }
        Column {
            id: qBox; visible: td.quoteOn; anchors.bottom: parent.bottom; width: parent.width; spacing: 4
            Rectangle { width: parent.width; height: 2; color: tp.dim }
            Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: td.qLines; elide: Text.ElideRight; color: tp.fg
                   font.family: tp.mono; font.pixelSize: root.fs(36); text: "\"" + td.q.t + "\"" }
            Text { width: parent.width; elide: Text.ElideRight; font.family: tp.mono; font.pixelSize: root.fs(32); color: tp.dim
                   text: "-- " + [td.q.a, td.q.b].filter(function (x) { return x }).join(" · ") }
        }
    }
}
