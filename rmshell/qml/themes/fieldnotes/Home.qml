import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
Item {
    id: page
    anchors.fill: parent
    readonly property color paper: "#fbf6e6"
    readonly property color ink: "#26357a"
    readonly property color red: "#d0453b"
    readonly property color rule: "#b6d2ea"
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    FontLoader { id: hand; source: "fonts/PatrickHand-Regular.ttf" }

    Rectangle { anchors.fill: parent; color: page.paper }
    Repeater { model: 30; Rectangle { x: 0; y: 58 + index * 56; width: 954; height: 2; color: page.rule } }
    Rectangle { x: 108; y: 0; width: 3; height: 1696; color: page.red; opacity: 0.8 }
    Rectangle { x: 114; y: 0; width: 2; height: 1696; color: page.red; opacity: 0.35 }
    Repeater { model: [260, 848, 1436]
        Rectangle { x: 28; y: modelData; width: 40; height: 40; radius: 20; color: "#d9d2bd"; border.width: 2; border.color: "#c2b99c" } }

    // ── date + time ──
    Text { x: 140; y: 44; text: root.fmtDate(root.now, "dddd") + ", " + root.fullDate(root.now)
           font.family: hand.name; font.pixelSize: root.fs(40); color: page.ink }
    Image { x: 140; y: 94; width: 360; height: 16; sourceSize: Qt.size(360, 16); source: "underline.svg" }
    Text { x: 130; y: 96; width: 450; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 50; text: root.clock(root.now); font.family: hand.name; font.pixelSize: root.fs(190, true); color: page.ink }
    Image { x: 140; y: 330; width: 190; height: 22; sourceSize: Qt.size(190, 22); source: "doodle-squiggle.svg" }
    Image { x: 360; y: 292; width: 56; height: 56; sourceSize: Qt.size(56, 56); source: "star.svg"; rotation: 12 }

    // ── weather polaroid, taped ──
    Item {
        x: 600; y: 70; width: 290; height: 330; rotation: 3
        Rectangle { x: 6; y: 8; width: parent.width; height: parent.height; color: "#e3dcc6" }
        Rectangle { width: parent.width; height: parent.height; color: "#fffefa"; border.width: 2; border.color: "#d8d0b8"
            Rectangle { x: 18; y: 26; width: 254; height: 214; color: "#dbeaf5"
                Image { x: 8; y: 6; width: 110; height: 110; sourceSize: Qt.size(110, 110); source: "sun.svg" }
                Text { visible: live.weather.temp !== undefined; anchors.right: parent.right; anchors.rightMargin: 14; y: 14
                       text: live.weather.temp === undefined ? "" : root.temp(live.weather.temp)
                       font.family: hand.name; font.pixelSize: root.fs(84); color: page.ink }
                Text { visible: live.weather.temp === undefined; anchors.right: parent.right; anchors.rightMargin: 14; y: 28; horizontalAlignment: Text.AlignRight
                       text: root.t("weather\nloading"); font.family: hand.name; font.pixelSize: root.fs(30); color: page.ink }
                Text { x: 14; y: 130; width: parent.width - 28; height: 40; elide: Text.ElideRight; text: root.t(live.weather.text || "")
                       font.family: hand.name; font.pixelSize: root.fs(32); color: page.ink }
                Text { x: 14; y: 168; visible: live.weather.temp !== undefined
                       text: root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low))
                       font.family: hand.name; font.pixelSize: root.fs(30); color: page.red }
            }
            Text { x: 18; y: 252; width: 254; horizontalAlignment: Text.AlignHCenter; font.family: hand.name; font.pixelSize: root.fs(30); color: "#555"
                   text: live.weather.sunrise ? root.t("up %1  down %2", root.hm(live.weather.sunrise), root.hm(live.weather.sunset)) : root.t("outside, today") }
        }
        Rectangle { x: 90; y: -22; width: 120; height: 44; color: "#f0b94a"; opacity: 0.9; rotation: -7 }
        MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
    }

    // ── status line ──
    Row {
        x: 140; y: 392; spacing: 22
        Item { width: 64; height: 36; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: 52; height: 30; y: 3; radius: 5; color: "transparent"; border.width: 3; border.color: page.ink
                Rectangle { x: 5; y: 5; height: 14; width: Math.max(2, 34 * Math.min(100, Math.max(0, sys.battery)) / 100); color: sys.battery <= 20 ? page.red : sys.charging ? "#2f8f6b" : page.ink } }
            Rectangle { x: 54; y: 11; width: 6; height: 14; color: page.ink } }
        Text { text: sys.charging ? root.t("%1% charging", sys.battery) : sys.battery + "%"; font.family: hand.name; font.pixelSize: root.fs(30); color: page.ink; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: sys.marker >= 0; text: root.t("pen %1%", sys.marker); font.family: hand.name; font.pixelSize: root.fs(30); color: sys.marker <= 15 ? page.red : page.ink; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: !browser.portal; text: page.online ? root.t("online") : root.t("offline"); font.family: hand.name; font.pixelSize: root.fs(30); anchors.verticalCenter: parent.verticalCenter
               color: page.online ? "#2f8f6b" : page.red }
    }

    // ── front light, or the login sticky note ──
    Row {
        x: 140; y: 452; spacing: 8; visible: sys.light >= 0 && !browser.portal
        Text { text: root.t("light"); font.family: hand.name; font.pixelSize: root.fs(30); color: page.ink; width: 90; anchors.verticalCenter: parent.verticalCenter }
        Repeater { model: 10
            Rectangle { width: 46; height: 52; radius: 4; color: sys.light >= (index + 1) * 10 - 5 ? "#f0b94a" : "#fffdf5"; border.width: 2; border.color: page.ink
                MouseArea { anchors.fill: parent; anchors.margins: -2; onClicked: { root.touch(); sys.light = (index + 1) * 10 } } } }
        Rectangle { width: 64; height: 52; radius: 4; color: sys.light === 0 ? page.ink : "#fffdf5"; border.width: 2; border.color: page.ink
            Text { anchors.centerIn: parent; text: root.t("off"); font.family: hand.name; font.pixelSize: root.fs(26); color: sys.light === 0 ? "white" : page.ink }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } } }
    }
    Rectangle {
        visible: browser.portal; x: 140; y: 448; width: 700; height: 64; color: "#fde68a"; border.width: 3; border.color: page.red; rotation: -1
        Text { anchors.centerIn: parent; text: root.t("! Wi-Fi needs login: tap here"); font.family: hand.name; font.pixelSize: root.fs(34); color: page.red }
        MouseArea { anchors.fill: parent; onClicked: root.openBrowser("portal") }
    }

    // ── to do: favourites ──
    Text { x: 140; y: 548; text: root.t("to do:"); font.family: hand.name; font.pixelSize: root.fs(54); color: page.red }
    Image { x: 140; y: 608; width: 170; height: 14; sourceSize: Qt.size(170, 14); source: "underline.svg" }
    Grid {
        x: 140; y: 636; columns: 2; columnSpacing: 20; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item { width: 380; height: 80
                Image { x: 0; y: 18; width: 44; height: 44; sourceSize: Qt.size(44, 44); source: "box.svg" }
                Text { x: 66; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 70; elide: Text.ElideRight
                       text: root.t(modelData.label); font.family: hand.name; font.pixelSize: root.fs(44); color: modelData.page === "apps" ? page.red : page.ink }
                Image { visible: modelData.page === "apps"; x: 52; y: 6; width: 290; height: 68; sourceSize: Qt.size(290, 68); source: "circle.svg" }
                Text { visible: modelData.page === "apps"; x: 212; anchors.verticalCenter: parent.verticalCenter; text: "→"; font.family: hand.name; font.pixelSize: root.fs(44); color: page.red }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }

    // ── notes below the favourites: root.homeTop and root.homeBottom (models falls back to headlines, nearby112 to today) ──
    readonly property string topMode: root.homeTop === "none" ? "" : root.homeTop === "forecast" || root.homeTop === "notebooks" ? root.homeTop : "headlines"
    readonly property string botMode: root.homeBottom === "none" ? "" : root.homeBottom === "notebooks" ? "notebooks" : "today"
    readonly property int nPanels: (topMode !== "" ? 1 : 0) + (botMode !== "" ? 1 : 0)
    readonly property real zy: 1062
    readonly property real zh: 1624 - zy

    component Pn: Item {
        id: pn
        property string mode: "headlines"
        readonly property bool headOn: mode !== "today" || root.setting("home.todayHeader", true)
        readonly property real hdrH: headOn ? 66 : 12
        readonly property real ch: height - hdrH               // content height under the heading
        readonly property bool tall: ch >= 400
        readonly property string title: mode === "headlines" ? root.t("today I read:")
            : mode === "forecast" ? root.t("THIS WEEK").toLowerCase() + ":"
            : mode === "notebooks" ? root.t("NOTEBOOKS").toLowerCase() + ":" : root.t("TODAY").toLowerCase() + ":"
        Text { id: hd; visible: pn.headOn; x: 140; y: 0; text: pn.title; font.family: hand.name; font.pixelSize: root.fs(50); color: page.red }
        Image { visible: pn.headOn; x: 140; y: 52; width: Math.max(120, hd.implicitWidth + 10); height: 14; sourceSize: Qt.size(280, 14); source: "underline.svg" }
        Text { anchors.right: parent.right; anchors.rightMargin: 60; y: 14; font.family: hand.name; font.pixelSize: root.fs(28); color: "#7a7560"
               text: pn.mode === "headlines" ? (sys.newsUpdated ? "~ " + sys.newsUpdated : "")
                   : pn.mode === "forecast" ? (sys.config.location ? (sys.config.location.name || "") : "")
                   : pn.mode === "notebooks" ? root.t("OPEN ALL ›").toLowerCase() : "" }
        MouseArea { x: 140; y: 0; width: 760; height: 62
                    onClicked: pn.mode === "notebooks" ? sys.openNotebooks() : pn.mode === "forecast" ? root.go("weather") : pn.mode === "today" ? root.go("app:Quotes") : root.go("news") }

        // headlines: starred lines, whole rows only
        Column {
            visible: pn.mode === "headlines"; x: 140; y: 66
            Repeater {
                model: pn.mode === "headlines" ? root.newsData.slice(0, Math.min(5, Math.floor(pn.ch / 104))) : []
                Item { width: 760; height: 104
                    Text { x: 0; y: 6; text: "★"; font.pixelSize: root.fs(30); color: "#e0a526" }
                    Text { id: tt; x: 46; y: 0; width: 714; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.8
                           text: modelData.title; font.family: hand.name; font.pixelSize: root.fs(32); color: page.ink }
                    Text { x: 46; y: 78; width: 714; elide: Text.ElideRight; text: "~ " + (modelData.feed || "") + (modelData.when ? ", " + root.t(root.ago(modelData.when)) : "")
                           font.family: root.sans; font.pixelSize: root.fs(20); color: "#7a7560" }
                    MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                }
            }
        }
        Text { visible: pn.mode === "headlines" && root.newsData.length === 0; x: 140; y: 80; text: root.t("(nothing yet, waiting for news)"); font.family: hand.name; font.pixelSize: root.fs(36); color: "#777" }

        // forecast: a table on the ruled lines when there is room, else seven little columns
        Column {
            visible: pn.mode === "forecast" && pn.tall; x: 140; y: 70
            Repeater {
                model: pn.mode === "forecast" && pn.tall ? (root.wxData.daily || []).slice(0, 7) : []
                Item { width: 760; height: 56
                    readonly property date d: new Date(modelData.date + "T12:00:00")
                    Text { x: 0; width: 120; height: 56; verticalAlignment: Text.AlignVCenter; text: index === 0 ? root.t("TODAY").toLowerCase() : root.fmtDate(parent.d, "ddd").toLowerCase()
                           font.family: hand.name; font.pixelSize: root.fs(34); color: index === 0 ? page.red : page.ink }
                    Text { x: 130; width: 150; height: 56; verticalAlignment: Text.AlignVCenter; text: root.temp(modelData.high) + " / " + root.temp(modelData.low)
                           font.family: hand.name; font.pixelSize: root.fs(36); color: page.ink }
                    Text { x: 300; width: 340; height: 56; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t(modelData.text || "")
                           font.family: hand.name; font.pixelSize: root.fs(30); color: "#555" }
                    Text { x: 650; width: 110; height: 56; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight; text: modelData.rain + "%"
                           font.family: hand.name; font.pixelSize: root.fs(32); color: modelData.rain >= 50 ? "#2a62b0" : "#7a7560" }
                }
            }
        }
        Row {
            visible: pn.mode === "forecast" && !pn.tall; x: 140; y: 70
            Repeater {
                model: pn.mode === "forecast" && !pn.tall ? (root.wxData.daily || []).slice(0, 7) : []
                Item { width: 760 / 7; height: Math.min(pn.ch, 160)
                    readonly property date d: new Date(modelData.date + "T12:00:00")
                    Column { anchors.horizontalCenter: parent.horizontalCenter; spacing: 0
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? root.t("TODAY").toLowerCase() : root.fmtDate(parent.parent.d, "ddd").toLowerCase()
                               font.family: hand.name; font.pixelSize: root.fs(30); color: index === 0 ? page.red : page.ink }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.high); font.family: hand.name; font.pixelSize: root.fs(44); color: page.ink }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.low); font.family: hand.name; font.pixelSize: root.fs(32); color: page.red }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain + "%"; font.family: hand.name; font.pixelSize: root.fs(26); color: modelData.rain >= 50 ? "#2a62b0" : "#7a7560" }
                    }
                }
            }
        }

        // notebooks: taped thumbnails with the name under them
        Row {
            id: nbRow
            visible: pn.mode === "notebooks"; x: 140; y: 78; spacing: 20
            readonly property var docs: pn.mode === "notebooks" ? sys.recentDocuments(4) : []
            readonly property real nameH: pn.tall ? 96 : 40
            Repeater {
                model: nbRow.docs
                Item { width: 175; height: pn.ch - 28
                    Rectangle { x: 4; y: 5; width: parent.width - 8; height: parent.height - nbRow.nameH - 4; color: "#e3dcc6" }
                    Rectangle { width: parent.width - 8; height: parent.height - nbRow.nameH - 4; color: "#fffefa"; border.width: 2; border.color: "#d8d0b8"
                        Image { anchors.fill: parent; anchors.margins: 6; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; sourceSize: Qt.size(175, 340)
                                source: modelData.thumb ? "file://" + modelData.thumb : "" }
                        Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.t(modelData.type || "notes"); font.family: hand.name; font.pixelSize: root.fs(30); color: "#777" }
                        Rectangle { x: 40; y: -10; width: 80; height: 22; color: "#f0b94a"; opacity: 0.9; rotation: index % 2 ? 5 : -5 } }
                    Text { y: parent.height - nbRow.nameH; width: parent.width; height: nbRow.nameH; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; maximumLineCount: pn.tall ? 2 : 1; elide: Text.ElideRight; lineHeight: 0.9
                           text: modelData.name; font.family: hand.name; font.pixelSize: root.fs(pn.tall ? 32 : 28); color: page.ink }
                    MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
                }
            }
        }
        Text { visible: pn.mode === "notebooks" && nbRow.docs.length === 0; x: 140; y: 80; width: 760; wrapMode: Text.WordWrap
               text: root.t("No notebooks yet. Tap the heading to open the reMarkable app."); font.family: hand.name; font.pixelSize: root.fs(34); color: "#777" }

        // today: holiday, shopping, events, habits; the quote is pinned to the bottom, rows that don't fit are dropped
        Item {
            id: td
            visible: pn.mode === "today"; x: 140; y: pn.headOn ? 68 : pn.hdrH; width: 760; height: pn.ch
            readonly property var tick: root.now
            readonly property var nextHol: root.nextHoliday(root.now)
            readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
            readonly property var nextEv: { var t = tick; return CL.next(CL.parse(sys.readData("calendar")), root.now, 30) }
            readonly property int habitsDone: { var t = tick; return HL.doneCount(sys.readData("habits_list"), sys.readData("habits"), root.fmtDate(root.now, "yyyy-MM-dd")) }
            readonly property var rem: { var t = tick; return RL.next(sys.readData("reminders"), root.now.getTime(), 3) }
            QuoteOfDay { id: qod }
            readonly property var q: qod.q
            readonly property bool quoteOn: root.setting("home.todayQuote", true)
            readonly property real rowH: pn.tall ? 52 : 44
            readonly property int qPx: pn.tall ? 34 : 30
            readonly property var want: [root.setting("home.todayHoliday", true) && !!nextHol, root.setting("home.todayShopping", true),
                                         root.setting("home.todayEvents", true) && !!nextEv, root.setting("home.todayHabits", true), root.setting("home.todayReminders", true) && rem.length > 0]
            readonly property int nWant: want.filter(function (w) { return w }).length
            function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
            Text { id: qaM; visible: false; text: "Ag"; font.family: root.sans; font.pixelSize: root.fs(20) }
            function avail(rows) { return height - rows * rowH - qaM.implicitHeight - 12 }
            readonly property int fits: { if (!quoteOn) return Math.max(0, Math.floor(height / rowH))
                                          for (var k = nWant; k > 0; k--) if (avail(k) >= qText.needH) return k
                                          return 0 }
            Column {
                width: parent.width
                Repeater {
                    model: 5
                    Item {
                        visible: td.shown(index); width: parent.width; height: visible ? td.rowH : 0
                        Text { id: lb; height: td.rowH; verticalAlignment: Text.AlignVCenter; font.family: hand.name; font.pixelSize: root.fs(30); color: page.red
                               text: [root.t("HOLIDAY"), root.t("SHOPPING"), root.t("EVENTS"), root.t("HABITS"), root.t("REMINDERS")][index].toLowerCase() + ":" }
                        Text { x: 150; width: parent.width - 150; height: td.rowH; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                               font.family: hand.name; font.pixelSize: root.fs(pn.tall ? 36 : 32); color: page.ink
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
                QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fits); lineHeight: 0.95; italic: false; family: hand.name; size: td.qPx; color: page.ink; text: "“" + td.q.t + "”" }
                Text { width: parent.width; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(20); color: "#7a7560"
                       text: "~ " + [td.q.a, td.q.b].filter(function (x) { return x }).join(", ") }
            }
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.go("app:Quotes") }
        }
    }
    Pn { visible: page.topMode !== ""; mode: page.topMode; x: 0; y: page.zy; width: 954; height: page.nPanels === 2 ? page.zh / 2 : page.zh }
    Pn { visible: page.botMode !== ""; mode: page.botMode; x: 0; y: page.topMode === "" ? page.zy : page.zy + page.zh / 2; width: 954; height: page.nPanels === 2 ? page.zh / 2 : page.zh }
    Item {                                           // nothing chosen: a doodle on the empty page
        visible: page.nPanels === 0; x: 140; y: page.zy + 60; width: 760; height: 400
        Image { x: 0; y: 40; width: 190; height: 22; sourceSize: Qt.size(190, 22); source: "doodle-squiggle.svg" }
        Image { x: 300; y: 100; width: 120; height: 120; sourceSize: Qt.size(120, 120); source: "sun.svg" }
        Image { x: 520; y: 30; width: 56; height: 56; sourceSize: Qt.size(56, 56); source: "star.svg"; rotation: -8 }
    }
    Text { x: 140; y: 1630; text: "Field Notes"; font.family: hand.name; font.pixelSize: root.fs(26); color: "#a49c80" }
}
