import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
Item {
    id: page
    anchors.fill: parent
    clip: true
    readonly property color paper: "#f3eee1"
    readonly property color red: "#d8261f"
    readonly property color yellow: "#f5c400"
    readonly property color blue: "#1f4fa8"
    readonly property color ink: "#111111"
    readonly property var cols: [red, yellow, blue, ink]
    readonly property var colText: ["white", ink, "white", "white"]
    readonly property var favIdx: [0, 1, 2, 3, 0, 1, 2, 3, 0]
    property string hf: head.name
    FontLoader { id: head; source: "fonts/ArchivoBlack-Regular.ttf" }
    Rectangle { anchors.fill: parent; color: page.paper }

    // ── status bar (turns red when the Wi-Fi needs a login) ──
    Rectangle {
        id: bar; width: parent.width; height: 80; color: browser.portal ? page.red : page.ink
        Text {
            x: 40; anchors.verticalCenter: parent.verticalCenter
            visible: !browser.portal
            text: (sys.battery >= 0 ? (sys.charging ? root.t("BATTERY %1% CHG", sys.battery) : root.t("BATTERY %1%", sys.battery)) : root.t("BATTERY --")) + (sys.marker >= 0 ? "   " + root.t("MARKER %1%", sys.marker) : "")
            font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 3
            color: sys.battery >= 0 && sys.battery <= 20 ? "#ff6b5e" : "white"
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
            visible: !browser.portal
            text: sys.network.indexOf("Wi-Fi 1") === 0 ? root.t("ONLINE") : root.t("OFFLINE")
            font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 3
            color: sys.network.indexOf("Wi-Fi 1") === 0 ? page.yellow : "#aaa"
        }
        Text {
            anchors.centerIn: parent; visible: browser.portal
            text: root.t("WI-FI NEEDS LOGIN  >  TAP TO OPEN")
            font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Black; font.letterSpacing: 3; color: "white"
        }
        MouseArea { anchors.fill: parent; enabled: browser.portal; onClicked: root.openBrowser("portal") }
    }

    // ── hero: circle, clock, weather ──
    Rectangle { x: 430; y: 100; width: 560; height: 560; radius: 280; color: page.red }
    Rectangle { x: 0; y: 470; width: 440; height: 190; color: page.yellow }
    Text {
        id: clk
        x: 34; y: 78; width: 886; height: 300
        text: root.clock(root.now)
        font.family: page.hf; font.pixelSize: root.fs(290, true); color: page.ink
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 120
        verticalAlignment: Text.AlignVCenter
    }
    Column {
        x: 40; y: 484; spacing: 4
        Text { text: root.caps(root.fmtDate(root.now, "dddd")); font.family: page.hf; font.pixelSize: root.fs(62); color: page.ink }
        Text { text: root.caps(root.fullDate(root.now)); font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Black; font.letterSpacing: 2; color: page.ink }
    }
    Rectangle { x: 470; y: 380; width: 12; height: 280; color: page.ink; visible: false }
    Rectangle {                                    // weather in a circle
        x: 632; y: 392; width: 290; height: 290; radius: 145; color: page.blue
        Column {
            anchors.centerIn: parent; spacing: 0
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: live.weather.temp !== undefined ? root.temp(live.weather.temp) : "--"
                   font.family: page.hf; font.pixelSize: root.fs(96); color: "white" }
            Text { anchors.horizontalCenter: parent.horizontalCenter; width: 220; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                   text: live.weather.temp !== undefined ? root.caps(root.t(live.weather.text || "")) : root.t("NO WEATHER")
                   font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Black; font.letterSpacing: 2; color: page.yellow }
            Text { anchors.horizontalCenter: parent.horizontalCenter; visible: live.weather.temp !== undefined
                   text: root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low))
                   font.family: root.sans; font.pixelSize: root.fs(21); font.weight: Font.Bold; font.letterSpacing: 1; color: "white" }
        }
    }
    Rectangle { x: 0; y: 660; width: parent.width; height: 12; color: page.ink }

    // ── nine favourites: numbered blocks ──
    Grid {
        id: favs
        y: 672; columns: 3; spacing: 0
        Repeater {
            model: root.homeApps
            Rectangle {
                width: 318; height: 148
                color: page.cols[page.favIdx[index]]
                border.width: 0
                Text { x: 24; y: 10; text: "0" + (index + 1); font.family: page.hf; font.pixelSize: root.fs(62)
                       color: page.colText[page.favIdx[index]] }
                Text { x: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; width: parent.width - 40; elide: Text.ElideRight
                       text: root.t(modelData.label).toUpperCase(); font.family: page.hf; font.pixelSize: root.fs(29)
                       color: page.colText[page.favIdx[index]] }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }
    Rectangle { x: 0; y: 672 + 444; width: parent.width; height: 12; color: page.ink }

    // ── front light ──
    Item {
        id: lightRow; x: 40; y: 1140; width: 874; height: 84
        visible: sys.light >= 0
        Text { id: ll; anchors.verticalCenter: parent.verticalCenter; text: root.t("LIGHT"); font.family: page.hf; font.pixelSize: root.fs(28); color: page.ink }
        Row {
            x: 130; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater {
                model: 10
                Rectangle {
                    width: 58; height: 64
                    color: sys.light >= (index + 1) * 10 - 5 ? page.ink : page.paper
                    border.width: 4; border.color: page.ink
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = (index + 1) * 10 } }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 84; height: 64
            color: sys.light === 0 ? page.red : page.paper; border.width: 4; border.color: page.ink
            Text { anchors.centerIn: parent; text: root.t("OFF"); font.family: page.hf; font.pixelSize: root.fs(24); color: sys.light === 0 ? "white" : page.ink }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } }
        }
    }

    // ── information panels: root.homeTop and root.homeBottom (models falls back to headlines, nearby112 to today) ──
    readonly property bool lightOn: sys.light >= 0
    readonly property real zy: lightOn ? 1224 : 1140
    readonly property string topMode: root.homeTop === "none" ? "" : root.homeTop === "forecast" || root.homeTop === "notebooks" ? root.homeTop : "headlines"
    readonly property string botMode: root.homeBottom === "none" ? "" : root.homeBottom === "notebooks" ? "notebooks" : "today"
    readonly property real zh: 1584 - zy
    readonly property int nPanels: (topMode !== "" ? 1 : 0) + (botMode !== "" ? 1 : 0)

    component Pn: Item {
        id: pn
        property string mode: "headlines"
        property int seed: 0                       // colour offset, so the two panels differ
        readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
        readonly property real hdrH: headOn ? 48 : 14
        readonly property real ch: height - hdrH   // content height under the heading
        readonly property bool compact: ch < 200
        readonly property string title: mode === "headlines" ? root.t("NEWS") : mode === "forecast" ? root.t("THIS WEEK")
                                      : mode === "notebooks" ? root.t("NOTEBOOKS") : root.t("TODAY")
        Rectangle { width: parent.width; height: 8; color: page.ink }
        Rectangle { visible: pn.headOn; x: 40; y: 15; width: 22; height: 22; color: page.cols[pn.seed % 4] }
        Text { visible: pn.headOn; x: 74; y: 10; text: pn.title; font.family: page.hf; font.pixelSize: root.fs(28); color: page.ink }
        Text { visible: pn.headOn; anchors.right: parent.right; anchors.rightMargin: 40; y: 20; font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555"
               text: pn.mode === "headlines" ? (sys.newsUpdated ? root.t("UPDATED %1", sys.newsUpdated) : "")
                   : pn.mode === "forecast" ? root.caps(sys.config.location ? (sys.config.location.name || "") : "")
                   : pn.mode === "notebooks" ? root.t("OPEN ALL ›") : root.caps(root.fullDate(root.now)) }
        MouseArea { x: 0; y: 0; width: parent.width; height: 50
                    onClicked: pn.mode === "notebooks" ? sys.openNotebooks() : pn.mode === "forecast" ? root.go("weather") : pn.mode === "today" ? root.go("app:Quotes") : root.go("news") }

        // headlines: numbered blocks, as many whole rows as fit
        Column {
            visible: pn.mode === "headlines"; x: 40; y: 48
            Repeater {
                model: pn.mode === "headlines" ? root.newsData.slice(0, Math.min(5, Math.floor(pn.ch / 66))) : []
                Item {
                    width: 874; height: 66
                    Rectangle { width: 66; height: 66; color: page.cols[(index + pn.seed) % 4]
                        Text { anchors.centerIn: parent; text: index + 1; font.family: page.hf; font.pixelSize: root.fs(40); color: page.colText[(index + pn.seed) % 4] } }
                    Text { x: 84; width: parent.width - 84; height: parent.height; verticalAlignment: Text.AlignVCenter
                           wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.95
                           text: modelData.title; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Black; color: page.ink }
                    MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                }
            }
        }
        Text { visible: pn.mode === "headlines" && root.newsData.length === 0; x: 40; y: 66; text: root.t("NO HEADLINES YET"); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; color: "#555" }

        // forecast: seven colour blocks
        Row {
            visible: pn.mode === "forecast"; x: 40; y: 48
            Repeater {
                model: pn.mode === "forecast" ? (root.wxData.daily || []).slice(0, 7) : []
                Rectangle {
                    width: 874 / 7; height: Math.min(pn.ch, 230)
                    color: index === 0 ? page.red : page.cols[1 + (index % 3)]
                    readonly property color fg: index === 0 || index % 3 === 2 || index % 3 === 0 ? "white" : page.ink
                    readonly property date d: new Date(modelData.date + "T12:00:00")
                    Column {
                        anchors.centerIn: parent; spacing: 2; width: parent.width
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? root.t("TODAY") : root.caps(root.fmtDate(parent.parent.d, "ddd"))
                               font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Black; font.letterSpacing: 2; color: parent.parent.fg }
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high); font.family: page.hf; font.pixelSize: root.fs(40); color: parent.parent.fg }
                        Text { visible: !pn.compact; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; color: parent.parent.fg; opacity: 0.85 }
                        Text { visible: !pn.compact; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                               text: root.t(modelData.text || ""); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: parent.parent.fg }
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(pn.compact ? 20 : 19); font.weight: pn.compact ? Font.Bold : Font.Black; color: parent.parent.fg
                               text: pn.compact ? root.temp(modelData.low) + "  " + modelData.rain + "%" : modelData.rain + "%" }
                    }
                }
            }
        }

        // notebooks: four cards, thumbnail over the name
        Row {
            id: nbRow
            visible: pn.mode === "notebooks"; x: 40; y: 52; spacing: 10
            readonly property var docs: pn.mode === "notebooks" ? sys.recentDocuments(4) : []
            readonly property real nameH: pn.compact ? 26 : 56
            Repeater {
                model: nbRow.docs
                Item {
                    width: 211; height: pn.ch - 8
                    Rectangle { width: parent.width; height: parent.height - nbRow.nameH - 4; color: "white"; border.width: 3; border.color: page.ink
                        Image { anchors.fill: parent; anchors.margins: 3; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; sourceSize: Qt.size(211, 300)
                                source: modelData.thumb ? "file://" + modelData.thumb : "" }
                        Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: root.sans
                               font.pixelSize: root.fs(18); font.weight: Font.Black; font.letterSpacing: 3; color: "#555" }
                        Rectangle { anchors.right: parent.right; anchors.bottom: parent.bottom; width: pgT.width + 14; height: 28; color: page.cols[(index + pn.seed) % 4]
                            Text { id: pgT; anchors.centerIn: parent; text: modelData.pages; font.family: page.hf; font.pixelSize: root.fs(18); color: page.colText[(index + pn.seed) % 4] } } }
                    Text { y: parent.height - nbRow.nameH; width: parent.width; height: nbRow.nameH; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; maximumLineCount: pn.compact ? 1 : 2; elide: Text.ElideRight; lineHeight: 0.9
                           text: modelData.name; font.family: root.sans; font.pixelSize: root.fs(pn.compact ? 20 : 22); font.weight: Font.Black; color: page.ink }
                    MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
                }
            }
        }
        Text { visible: pn.mode === "notebooks" && nbRow.docs.length === 0; x: 40; y: 66; width: 874; wrapMode: Text.WordWrap
               text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; color: "#555" }

        // today: holiday, shopping, events, habits; the quote is pinned at the bottom, rows that don't fit are dropped
        Item {
            id: td
            visible: pn.mode === "today"; x: 40; y: pn.hdrH; width: 874; height: pn.ch
            readonly property var tick: root.now
            readonly property var nextHol: root.nextHoliday(root.now)
            readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
            readonly property var nextEv: { var t = tick; return CL.next(CL.parse(sys.readData("calendar")), root.now, 30) }
            readonly property int habitsDone: { var t = tick; return HL.doneCount(sys.readData("habits_list"), sys.readData("habits"), root.fmtDate(root.now, "yyyy-MM-dd")) }
            readonly property var rem: { var t = tick; return RL.next(sys.readData("reminders"), root.now.getTime(), 3) }
            QuoteOfDay { id: qod }
            readonly property var q: qod.q
            readonly property bool quoteOn: root.setting("home.todayQuote", true)
            readonly property int cols: pn.compact ? 2 : 1
            readonly property real cellW: width / cols
            readonly property real rowH: 36
            readonly property int qPx: pn.compact ? 22 : 24
            readonly property var want: [root.setting("home.todayHoliday", true) && !!nextHol, root.setting("home.todayShopping", true),
                                         root.setting("home.todayEvents", true) && !!nextEv, root.setting("home.todayHabits", true), root.setting("home.todayReminders", true) && rem.length > 0]
            readonly property int nWant: want.filter(function (w) { return w }).length
            function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
            Text { id: qaM; visible: false; text: "Ag"; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold }
            function avail(lines) { return height - lines * rowH - qaM.implicitHeight - 12 }
            readonly property int fitLines: { if (!quoteOn) return Math.max(0, Math.floor(height / rowH))
                                              for (var l = Math.ceil(nWant / cols); l > 0; l--) if (avail(l) >= qText.needH) return l
                                              return 0 }
            readonly property int fits: fitLines * cols
            Flow {
                width: parent.width
                Repeater {
                    model: 5
                    Item {
                        visible: td.shown(index); width: visible ? td.cellW : 0; height: visible ? td.rowH : 0
                        Rectangle { y: 3; width: 112; height: 30; color: page.cols[(index + pn.seed) % 4]
                            Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
                                   text: [root.t("HOLIDAY"), root.t("SHOPPING"), root.t("EVENTS"), root.t("HABITS"), root.t("REMINDERS")][index]
                                   font.family: root.sans; font.pixelSize: root.fs(16); font.weight: Font.Black; font.letterSpacing: 1.5; color: page.colText[(index + pn.seed) % 4] } }
                        Text { x: 124; width: parent.width - 124 - (td.cols > 1 ? 10 : 0); height: td.rowH; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                               font.family: root.sans; font.pixelSize: root.fs(pn.compact ? 22 : 26); font.weight: Font.Bold; color: page.ink
                               text: index === 0 ? (td.nextHol ? td.nextHol[1] + "  ·  " + root.t(td.nextHol[2]) : "")
                                   : index === 1 ? (td.shop.length ? root.t("%1 to buy: %2", td.shop.length, td.shop.join(", ")) : root.t("Nothing on the list"))
                                   : index === 2 ? (td.nextEv ? (td.nextEv.days === 0 ? "" : root.fmtDate(td.nextEv.date, "ddd d") + ": ") + CL.line(td.nextEv.evs) : "")
                                   : index === 3 ? root.t("%1 done today", td.habitsDone)
                                   : RL.summary(td.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) }
                    }
                }
            }
            Column {
                id: qBox; anchors.bottom: parent.bottom; width: parent.width; spacing: 2; visible: td.quoteOn
                QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fitLines); lineHeight: 0.95; italic: false; family: root.sans; size: td.qPx; weight: Font.Black; color: page.ink; text: "“" + td.q.t + "”" }
                Text { width: parent.width; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555"
                       text: root.caps([td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ")) }
            }
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.go("app:Quotes") }
        }
    }
    Pn { visible: page.topMode !== ""; mode: page.topMode; seed: 0; x: 0; y: page.zy; width: 954; height: page.nPanels === 2 ? page.zh / 2 : page.zh }
    Pn { visible: page.botMode !== ""; mode: page.botMode; seed: 1; x: 0; y: page.topMode === "" ? page.zy : page.zy + page.zh / 2; width: 954; height: page.nPanels === 2 ? page.zh / 2 : page.zh }
    Item {                                           // no panels chosen: a small composition instead
        visible: page.nPanels === 0; y: page.zy; width: parent.width; height: page.zh
        Rectangle { x: 0; y: 0; width: parent.width; height: 8; color: page.ink }
        Rectangle { x: 60; y: 80; width: 150; height: 150; radius: 75; color: page.red }
        Rectangle { x: 250; y: 80; width: 150; height: 150; color: page.yellow }
        Shape { kind: "tri"; fill: page.blue; x: 440; y: 80; width: 150; height: 150 }
        Shape { kind: "quarter"; fill: page.ink; x: 630; y: 80; width: 150; height: 150 }
    }

    // ── bottom: all apps ──
    Rectangle { x: 0; y: 1584; width: parent.width; height: 112; color: page.ink }
    Shape { kind: "tri"; fill: page.yellow; x: 794; y: 1584; width: 160; height: 112 }
    Shape { kind: "half"; fill: page.red; x: 640; y: 1640; width: 112; height: 56 }
    Text { x: 40; anchors.verticalCenter: parent.bottom; anchors.verticalCenterOffset: -56
           text: root.t("ALL APPS"); font.family: page.hf; font.pixelSize: root.fs(54); color: page.yellow }
    Text { x: 380; anchors.verticalCenter: parent.bottom; anchors.verticalCenterOffset: -56; text: ">"; font.family: page.hf; font.pixelSize: root.fs(54); color: "white" }
    MouseArea { x: 0; y: 1584; width: parent.width; height: 112; onClicked: root.go("apps") }
}
