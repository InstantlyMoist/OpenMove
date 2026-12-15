import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
// Sakura information panel: a comic panel with a black tag. mode "headlines" (speech bubble),
// "forecast", "notebooks" or "today" (holiday, shopping, events, habits, quote). Adapts to its height.
Panel {
    id: pn
    property string mode: "headlines"
    signal opened()
    readonly property color ink: "#111111"
    readonly property color pink: "#f2a7c3"
    readonly property color deep: "#d6336c"
    readonly property string jp: "Noto Sans JP"
    FontLoader { id: bang; source: "fonts/Bangers-Regular.ttf" }
    readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
    readonly property real top0: headOn ? 60 : 16                  // content starts below the tag
    readonly property real bodyH: height - top0 - 12
    readonly property real innerW: width - 36
    readonly property var hl: root.newsData || []

    Tag { visible: pn.headOn; jp: pn.mode === "headlines" ? "ニュース" : pn.mode === "forecast" ? "週間" : pn.mode === "notebooks" ? "ノート" : "今日"
          en: pn.mode === "headlines" ? root.t("NEWS") : pn.mode === "forecast" ? root.t("THIS WEEK") : pn.mode === "notebooks" ? root.t("NOTEBOOKS") : root.t("TODAY") }
    Text { visible: pn.headOn; anchors.right: parent.right; anchors.rightMargin: 24; y: 8; height: 44; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight
           width: Math.min(implicitWidth, 440); font.family: bang.name; font.pixelSize: root.fs(30); font.letterSpacing: 2; color: pn.deep
           text: pn.mode === "headlines" ? "" : pn.mode === "forecast" ? root.caps(sys.config.location ? (sys.config.location.name || "") : "")
               : pn.mode === "notebooks" ? root.t("OPEN ALL ›") : root.caps(root.longDate(root.now)) }
    MouseArea { x: 0; y: 0; width: parent.width; height: 56; onClicked: { root.touch(); pn.opened() } }

    // ── headlines: the first one in a speech bubble, with the mascot ──
    Item {
        visible: pn.mode === "headlines"
        x: 0; y: 0; width: parent.width; height: parent.height
        Canvas {
            id: bubble
            x: 22; y: pn.top0 - 4; width: pn.width - 220; height: pn.bodyH + 4
            renderStrategy: Canvas.Immediate
            onHeightChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                var w = width - 28, h = height, r = 30, sw = 5, mid = h / 2
                c.lineWidth = sw; c.strokeStyle = "#111"; c.fillStyle = "white"; c.lineJoin = "round"
                c.beginPath()
                c.moveTo(sw + r, sw); c.lineTo(w - r, sw); c.quadraticCurveTo(w, sw, w, sw + r)
                c.lineTo(w, mid - 22); c.lineTo(w + 24, mid + 6); c.lineTo(w, mid + 18)
                c.lineTo(w, h - sw - r); c.quadraticCurveTo(w, h - sw, w - r, h - sw)
                c.lineTo(sw + r, h - sw); c.quadraticCurveTo(sw, h - sw, sw, h - sw - r)
                c.lineTo(sw, sw + r); c.quadraticCurveTo(sw, sw, sw + r, sw)
                c.closePath(); c.fill(); c.stroke()
            }
        }
        Text {
            x: 48; y: pn.top0 + 4; width: bubble.width - 76; height: pn.bodyH - 12; verticalAlignment: Text.AlignVCenter
            text: pn.hl.length ? pn.hl[0].title : root.t("No headlines yet. Check back after the next refresh.")
            wrapMode: Text.WordWrap; maximumLineCount: Math.max(1, Math.floor((pn.bodyH - 14) / 30)); elide: Text.ElideRight; lineHeight: 0.95
            font.family: pn.jp; font.weight: Font.Black; font.pixelSize: root.fs(29); color: pn.ink
        }
        MouseArea { x: 22; y: pn.top0 - 4; width: bubble.width; height: bubble.height; enabled: pn.hl.length > 0
                    onClicked: { var m = pn.hl[0]; root.openReader(m.title, m.feed, m.summary || "", m.link || "") } }
        Image { anchors.right: parent.right; anchors.rightMargin: 14; y: pn.top0 - 6; height: pn.bodyH + 4; width: height * 400 / 440; fillMode: Image.PreserveAspectFit
                source: "mascot.svg"; sourceSize: Qt.size(400, 440) }
    }

    // ── forecast ──
    Row {
        visible: pn.mode === "forecast"; x: 18; y: pn.top0 - 4
        Repeater {
            model: pn.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
            Item { width: pn.innerW / 7; height: pn.bodyH + 4
                readonly property date d: new Date(modelData.date + "T12:00:00")
                Rectangle { visible: index === 0; anchors.fill: parent; anchors.margins: 2; radius: 10; color: "#fde9f1" }
                Text { y: 0; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? root.t("TODAY") : root.caps(root.fmtDate(d, "ddd"))
                       font.family: bang.name; font.pixelSize: root.fs(26); font.letterSpacing: 1; color: pn.deep }
                Text { y: 22; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: bang.name; font.pixelSize: root.fs(46); color: pn.ink }
                Text { y: 76; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(24); color: "#777" }
                Text { y: parent.height - 24; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"
                       font.family: root.sans; font.weight: Font.Black; font.pixelSize: root.fs(19); color: modelData.rain >= 50 ? pn.deep : "#777" }
            }
        }
    }
    Text { visible: pn.mode === "forecast" && !(root.wxData.daily || []).length; x: 28; y: pn.top0 + 10; width: parent.width - 56; wrapMode: Text.WordWrap
           text: root.t("Waiting for weather..."); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(28); color: "#777" }

    // ── notebooks: tiles side by side when short, thumbnail over the title when tall ──
    readonly property bool tall: bodyH >= 250
    Row {
        id: nbRow
        visible: pn.mode === "notebooks"; x: 22; y: pn.top0 - 2; spacing: 12
        readonly property var docs: pn.mode === "notebooks" ? sys.recentDocuments(4) : []
        readonly property real tw: (pn.width - 44 - 36) / 4
        Repeater {
            model: nbRow.docs
            Item { width: nbRow.tw; height: pn.bodyH
                readonly property real th: pn.tall ? height - 84 : height
                readonly property real tiw: pn.tall ? width : Math.min(width * 0.4, th * 0.74)
                Rectangle { id: thumb; width: parent.tiw; height: parent.th; color: "white"; border.width: 4; border.color: pn.ink
                    Image { anchors.fill: parent; anchors.margins: 4; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true
                            sourceSize: Qt.size(220, 300); source: modelData.thumb ? "file://" + modelData.thumb : "" }
                    Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: bang.name; font.pixelSize: root.fs(pn.tall ? 22 : 16); color: pn.deep } }
                Column {
                    x: pn.tall ? 2 : thumb.width + 10; y: pn.tall ? thumb.height + 4 : 0; width: pn.tall ? parent.width - 4 : parent.width - thumb.width - 10
                    Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: pn.tall ? 2 : 3; elide: Text.ElideRight; lineHeight: 0.9
                           text: modelData.name; font.family: pn.jp; font.weight: Font.Bold; font.pixelSize: root.fs(pn.tall ? 21 : 19); color: pn.ink }
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.pages === 1 ? root.t("1 PAGE") : root.t("%1 PAGES", modelData.pages)
                           font.family: bang.name; font.pixelSize: root.fs(20); font.letterSpacing: 1; color: pn.deep }
                }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.openDocument(modelData.id) } }
            }
        }
    }
    Text { visible: pn.mode === "notebooks" && nbRow.docs.length === 0; x: 28; y: pn.top0 + 10; width: parent.width - 56; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
           text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(28); color: "#777" }

    // ── today: the quote is pinned to the bottom, rows that do not fit are dropped from the bottom ──
    Item {
        id: td
        visible: pn.mode === "today"; x: 0; y: pn.top0 - 4; width: pn.width; height: pn.bodyH + 4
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
        readonly property real rowH: 36
        readonly property real qFix: 2 + 6 + 24 + 6                      // rule, gaps, author line
        function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
        function avail(rows) { return height - 4 - rows * rowH - qFix }
        readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                      if (!quoteOn) return Math.max(0, Math.floor((height - 4) / rowH))
                                      for (var k = n; k > 0; k--) if (avail(k) >= qText.needH) return k
                                      return 0 }
        Column {
            x: 24; y: 2; width: parent.width - 48
            Repeater {
                model: 5
                Item { width: parent.width; height: td.shown(index) ? td.rowH : 0; visible: td.shown(index)
                    Rectangle { y: 4; width: 140; height: 28; radius: 14; color: index % 2 === 0 ? pn.pink : pn.ink; border.width: 3; border.color: pn.ink
                        Text { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                               text: root.t(["HOLIDAY", "SHOPPING", "EVENTS", "HABITS", "REMINDERS"][index]); font.family: bang.name; font.pixelSize: root.fs(21); font.letterSpacing: 1; color: index % 2 === 0 ? pn.ink : "white" } }
                    Text { x: 156; width: parent.width - 156; height: parent.height; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                           font.family: pn.jp; font.weight: Font.Bold; font.pixelSize: root.fs(24); color: pn.ink
                           text: index === 0 ? (td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : "")
                               : index === 1 ? (td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list"))
                               : index === 2 ? (td.nextEv ? (td.nextEv.days === 0 ? "" : root.fmtDate(td.nextEv.date, "ddd d") + ": ") + CL.line(td.nextEv.evs) : "")
                               : index === 3 ? root.t("%1 done today", td.habitsDone)
                               : RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) }
                }
            }
        }
        Column {
            id: qBox; visible: td.quoteOn; anchors.bottom: parent.bottom; anchors.bottomMargin: 2; x: 24; width: parent.width - 48; spacing: 6
            Rectangle { width: parent.width; height: 2; color: pn.ink }
            QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fits); lineHeight: 0.95; italic: false; family: pn.jp; weight: Font.Bold; size: 24; color: pn.ink; text: "“" + td.q.t + "”" }
            Text { width: parent.width; elide: Text.ElideRight; height: 24; font.family: bang.name; font.pixelSize: root.fs(22); font.letterSpacing: 1.5; color: pn.deep
                   text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
        }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.go("app:Quotes") } }
    }
}
