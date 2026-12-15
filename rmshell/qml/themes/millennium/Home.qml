import QtQuick
import "../.."
import "../../CalendarLib.js" as CL
import "../../HabitsLib.js" as HL
import "../../RemindersLib.js" as RL
Item {
    id: pg
    anchors.fill: parent
    readonly property string ff: root.sans
    readonly property color bar1: "#3d95f5"
    readonly property color bar2: "#0a56c8"
    readonly property var icoCols: ["#e0452f", "#2f8de0", "#37a526", "#f0a21b", "#8a4fc4", "#17a2a8", "#d9459a", "#5a6b7a", "#c46a1a"]
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0

    Image { anchors.fill: parent; source: "wallpaper.svg" }

    // ── window component: rounded blue title bar ──
    component Win: Item {
        property string title: ""
        property alias content: body.data
        Rectangle { anchors.fill: parent; radius: 18; color: "#0a4fc0" }
        Rectangle { id: tb; x: 0; y: 0; width: parent.width; height: 56; radius: 18
            gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 0.5; color: "#1f6fe0" } GradientStop { position: 1; color: "#0a56c8" } }
            Rectangle { x: 0; y: 30; width: parent.width; height: 26; color: "#0a56c8" } }
        Text { x: 22; height: 56; verticalAlignment: Text.AlignVCenter; text: parent.title; color: "white"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(28); style: Text.Raised; styleColor: "#073a90" }
        Row { anchors.right: parent.right; anchors.rightMargin: 14; y: 11; spacing: 8
            Repeater { model: ["_", "□", "×"]
                Rectangle { width: 34; height: 34; radius: 7; color: index === 2 ? "#d8412b" : "#2f7fe8"; border.width: 2; border.color: "white"
                    Text { anchors.centerIn: parent; text: modelData; color: "white"; font.pixelSize: root.fs(22); font.bold: true; font.family: pg.ff } } } }
        Rectangle { x: 5; y: 56; width: parent.width - 10; height: parent.height - 61; color: "#f4f8fe" }
        Item { id: body; x: 5; y: 56; width: parent.width - 10; height: parent.height - 61 }
    }

    // ── Today window ──
    Win { x: 40; y: 48; width: 874; height: 356; title: root.t("Today")
        content: [
            Text { x: 28; y: 6; width: 480; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 50; text: root.clock(root.now); color: "#0a3f9e"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(132, true) },
            Text { x: 32; y: 156; text: root.fmtDate(root.now, "dddd"); color: "#1b2b44"; font.family: pg.ff; font.pixelSize: root.fs(34); font.weight: Font.DemiBold },
            Text { x: 32; y: 200; text: root.fullDate(root.now); color: "#4a5b73"; font.family: pg.ff; font.pixelSize: root.fs(26) },
            Rectangle { x: 520; y: 14; width: 2; height: 228; color: "#c8d8ee" },
            Column { x: 548; y: 12; width: 300; spacing: 2
                Text { visible: live.weather.temp === undefined; text: root.t("Weather\nloading..."); color: "#4a5b73"; font.family: pg.ff; font.pixelSize: root.fs(30) }
                Text { visible: live.weather.temp !== undefined; text: live.weather.temp !== undefined ? root.temp(live.weather.temp) : ""; color: "#0a3f9e"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(88) }
                Text { visible: live.weather.temp !== undefined; width: 290; elide: Text.ElideRight; text: root.t(live.weather.text || ""); color: "#1b2b44"; font.family: pg.ff; font.pixelSize: root.fs(30) }
                Text { visible: live.weather.temp !== undefined; text: live.weather.temp !== undefined ? root.t("H %1   L %2", root.temp(live.weather.high), root.temp(live.weather.low)) : ""; color: "#4a5b73"; font.family: pg.ff; font.pixelSize: root.fs(26) }
            },
            Rectangle { x: 0; y: 244; width: parent ? parent.width : 864; height: 2; color: "#c8d8ee" },
            Rectangle {
                id: strip; x: 14; y: 254; width: 840; height: 36; radius: 8
                color: browser.portal ? "#ffd84a" : "#e4eefb"
                Text { anchors.verticalCenter: parent.verticalCenter; x: 14; width: parent.width - 28; elide: Text.ElideRight
                    text: browser.portal ? root.t("!  Wi-Fi needs login - tap to sign in") :
                          (pg.online ? root.t("Online") : root.t("Offline")) + "     " + (sys.charging ? root.t("Battery %1% (charging)", sys.battery) : root.t("Battery %1%", sys.battery)) + (sys.marker >= 0 ? "     " + root.t("Marker %1%", sys.marker) : "")
                    color: browser.portal ? "#5a3c00" : "#1b2b44"; font.family: pg.ff; font.pixelSize: root.fs(22); font.weight: Font.DemiBold }
                MouseArea { enabled: browser.portal; anchors.fill: parent; anchors.margins: -14; onClicked: root.openBrowser("portal") }
            }
        ]
    }

    // ── panel windows: root.homeTop and root.homeBottom (models falls back to headlines, nearby112 to today) ──
    readonly property string topMode: root.homeTop === "none" ? "" : root.homeTop === "forecast" || root.homeTop === "notebooks" ? root.homeTop : "headlines"
    readonly property string botMode: root.homeBottom === "none" ? "" : root.homeBottom === "notebooks" ? "notebooks" : "today"
    readonly property int nPanels: (topMode !== "" ? 1 : 0) + (botMode !== "" ? 1 : 0)
    readonly property real winH: nPanels === 2 ? 227 : 470
    function modeTitle(m) { return m === "headlines" ? root.t("Headlines") : m === "forecast" ? root.t("This week") : m === "notebooks" ? root.t("Notebooks") : root.t("Daily") }

    // what a panel window holds (864 wide)
    component Pc: Item {
        id: pc
        property string mode: "headlines"
        readonly property bool tall: height >= 300
        readonly property real rowH: tall ? 101 : 80
        readonly property color ink: "#12233d"
        readonly property color dim: "#4a6a99"
        // headlines
        Column {
            visible: pc.mode === "headlines"; width: parent.width
            Repeater {
                model: pc.mode === "headlines" ? root.newsData.slice(0, Math.min(5, Math.floor(pc.height / pc.rowH))) : []
                Rectangle { width: pc.width; height: pc.rowH; color: index % 2 ? "#e9f1fc" : "#f4f8fe"
                    Rectangle { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 44; height: 44; radius: 10; color: pg.icoCols[(index * 2 + 1) % 9]
                        Text { anchors.centerIn: parent; text: (modelData.feed || "N").charAt(0).toUpperCase(); color: "white"; font.bold: true; font.pixelSize: root.fs(26); font.family: pg.ff } }
                    Text { x: 82; y: pc.tall ? 6 : 2; width: 764; height: pc.tall ? pc.rowH - 30 : 56; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight; text: modelData.title; color: pc.ink
                           font.family: pg.ff; font.pixelSize: root.fs(pc.tall ? 25 : 22); font.weight: Font.DemiBold; lineHeight: 0.9; verticalAlignment: Text.AlignVCenter }
                    Text { x: 82; y: pc.tall ? pc.rowH - 26 : 57; width: 764; elide: Text.ElideRight; text: modelData.feed || ""; color: pc.dim; font.family: pg.ff; font.pixelSize: root.fs(pc.tall ? 20 : 18) }
                    MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                } } }
        Text { visible: pc.mode === "headlines" && root.newsData.length === 0; x: 22; y: 18; text: root.t("Waiting for the news..."); color: pc.dim; font.family: pg.ff; font.pixelSize: root.fs(28) }

        // forecast: a list on a tall window, seven cells on a short one
        Column {
            visible: pc.mode === "forecast" && pc.tall; width: parent.width
            Repeater {
                model: pc.mode === "forecast" && pc.tall ? (root.wxData.daily || []).slice(0, 7) : []
                Rectangle { width: pc.width; height: 58; color: index % 2 ? "#e9f1fc" : "#f4f8fe"
                    readonly property date d: new Date(modelData.date + "T12:00:00")
                    Text { x: 22; width: 110; height: 58; verticalAlignment: Text.AlignVCenter; text: index === 0 ? root.t("Today") : root.fmtDate(parent.d, "ddd"); color: index === 0 ? "#0a3f9e" : pc.ink
                           font.family: pg.ff; font.pixelSize: root.fs(28); font.weight: Font.DemiBold }
                    Text { x: 140; width: 190; height: 58; verticalAlignment: Text.AlignVCenter; text: root.temp(modelData.high) + "  /  " + root.temp(modelData.low); color: "#0a3f9e"
                           font.family: pg.ff; font.pixelSize: root.fs(30); font.weight: Font.Bold }
                    Text { x: 350; width: 370; height: 58; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t(modelData.text || ""); color: pc.ink; font.family: pg.ff; font.pixelSize: root.fs(26) }
                    Text { x: 730; width: 110; height: 58; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight; text: modelData.rain + "%"; color: modelData.rain >= 50 ? "#0a56c8" : pc.dim
                           font.family: pg.ff; font.pixelSize: root.fs(26); font.weight: modelData.rain >= 50 ? Font.Bold : Font.Normal }
                } } }
        Row {
            visible: pc.mode === "forecast" && !pc.tall
            Repeater {
                model: pc.mode === "forecast" && !pc.tall ? (root.wxData.daily || []).slice(0, 7) : []
                Rectangle { width: pc.width / 7; height: pc.height; color: index % 2 ? "#e9f1fc" : "#f4f8fe"
                    readonly property date d: new Date(modelData.date + "T12:00:00")
                    Column { anchors.centerIn: parent; spacing: 2
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? root.t("Today") : root.fmtDate(parent.parent.d, "ddd"); color: index === 0 ? "#0a3f9e" : pc.ink
                               font.family: pg.ff; font.pixelSize: root.fs(24); font.weight: Font.DemiBold }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.high); color: "#0a3f9e"; font.family: pg.ff; font.pixelSize: root.fs(38); font.weight: Font.Bold }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.low) + "  " + modelData.rain + "%"; color: pc.dim; font.family: pg.ff; font.pixelSize: root.fs(20) }
                    }
                } } }

        // notebooks: four thumbnails with the name under them
        Row {
            id: nbRow
            visible: pc.mode === "notebooks"; x: 14; y: 10; spacing: 10
            readonly property var docs: pc.mode === "notebooks" ? sys.recentDocuments(4) : []
            readonly property real nameH: pc.tall ? 66 : 30
            Repeater {
                model: nbRow.docs
                Item { width: 204; height: pc.height - 20
                    Rectangle { width: parent.width; height: parent.height - nbRow.nameH - 4; radius: 8; color: "white"; border.width: 2; border.color: "#9ec0ee"
                        Image { anchors.fill: parent; anchors.margins: 4; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; sourceSize: Qt.size(204, 300)
                                source: modelData.thumb ? "file://" + modelData.thumb : "" }
                        Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.t(modelData.type || "notes"); color: pc.dim; font.family: pg.ff; font.pixelSize: root.fs(22) } }
                    Text { y: parent.height - nbRow.nameH; width: parent.width; height: nbRow.nameH; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; maximumLineCount: pc.tall ? 2 : 1; elide: Text.ElideRight; lineHeight: 0.95
                           text: modelData.name; color: pc.ink; font.family: pg.ff; font.pixelSize: root.fs(pc.tall ? 24 : 22); font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
                } } }
        Text { visible: pc.mode === "notebooks" && nbRow.docs.length === 0; x: 22; y: 18; width: 820; wrapMode: Text.WordWrap; color: pc.dim; font.family: pg.ff; font.pixelSize: root.fs(26)
               text: root.t("No notebooks yet. Tap the heading to open the reMarkable app.") }
        MouseArea { visible: pc.mode === "notebooks"; anchors.fill: parent; z: -1; onClicked: sys.openNotebooks() }

        // today: holiday, shopping, events, habits; the quote is pinned to the bottom, rows that don't fit are dropped
        Item {
            id: td
            visible: pc.mode === "today"; x: 18; y: 4; width: pc.width - 36; height: pc.height - 8
            readonly property var tick: root.now
            readonly property var nextHol: root.nextHoliday(root.now)
            readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
            readonly property var nextEv: { var t = tick; return CL.next(CL.parse(sys.readData("calendar")), root.now, 30) }
            readonly property int habitsDone: { var t = tick; return HL.doneCount(sys.readData("habits_list"), sys.readData("habits"), root.fmtDate(root.now, "yyyy-MM-dd")) }
            readonly property var rem: { var t = tick; return RL.next(sys.readData("reminders"), root.now.getTime(), 3) }
            QuoteOfDay { id: qod }
            readonly property var q: qod.q
            readonly property bool quoteOn: root.setting("home.todayQuote", true)
            readonly property int cols: pc.tall ? 1 : 2
            readonly property real cellW: width / cols
            readonly property real rowH: pc.tall ? 52 : 38
            readonly property int qPx: pc.tall ? 25 : 22
            readonly property var want: [root.setting("home.todayHoliday", true) && !!nextHol, root.setting("home.todayShopping", true),
                                         root.setting("home.todayEvents", true) && !!nextEv, root.setting("home.todayHabits", true), root.setting("home.todayReminders", true) && rem.length > 0]
            readonly property int nWant: want.filter(function (w) { return w }).length
            function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
            Text { id: qaM; visible: false; text: "Ag"; font.family: pg.ff; font.pixelSize: root.fs(19); font.weight: Font.DemiBold }
            function avail(lines) { return height - lines * rowH - qaM.implicitHeight - 14 }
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
                        Rectangle { y: (td.rowH - 28) / 2; width: 104; height: 28; radius: 8; color: pg.icoCols[(index * 2 + 1) % 9]
                            Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
                                   text: [root.t("HOLIDAY"), root.t("SHOPPING"), root.t("EVENTS"), root.t("HABITS"), root.t("REMINDERS")][index]
                                   color: "white"; font.family: pg.ff; font.pixelSize: root.fs(16); font.bold: true; font.letterSpacing: 1 } }
                        Text { x: 114; width: parent.width - 114 - (td.cols > 1 ? 10 : 0); height: td.rowH; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                               font.family: pg.ff; font.pixelSize: root.fs(pc.tall ? 28 : 24); font.weight: Font.DemiBold; color: pc.ink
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
                Rectangle { width: parent.width; height: 2; color: "#c8d8ee" }
                QuoteFit { id: qText; width: parent.width; maxH: td.avail(td.fitLines); lineHeight: 0.95; color: pc.ink; family: pg.ff; size: td.qPx; text: "“" + td.q.t + "”" }
                Text { width: parent.width; elide: Text.ElideRight; color: "#0a3f9e"; font.family: pg.ff; font.pixelSize: root.fs(19); font.weight: Font.DemiBold
                       text: [td.q.a, td.q.b].filter(function (x) { return x }).join("  ·  ") }
            }
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.go("app:Quotes") }
        }
    }

    Win { visible: pg.topMode !== ""; x: 40; y: 428; width: 874; height: pg.winH; title: pg.modeTitle(pg.topMode)
        content: [ Pc { mode: pg.topMode; width: parent ? parent.width : 864; height: parent ? parent.height : 400 } ] }
    Win { visible: pg.botMode !== ""; x: 40; y: pg.topMode === "" ? 428 : 428 + 227 + 16; width: 874; height: pg.winH; title: pg.modeTitle(pg.botMode)
        content: [ Pc { mode: pg.botMode; width: parent ? parent.width : 864; height: parent ? parent.height : 400 } ] }

    // ── start-menu panel ──
    Item { x: 40; y: 924; width: 874; height: 666
        Rectangle { anchors.fill: parent; radius: 18; color: "#0a4fc0" }
        Rectangle { x: 0; y: 0; width: parent.width; height: 84; radius: 18
            gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 1; color: "#0a56c8" } }
            Rectangle { x: 0; y: 50; width: parent.width; height: 34; color: "#0a56c8" } }
        Rectangle { x: 18; y: 12; width: 60; height: 60; radius: 30; color: "#ffffff"; border.width: 3; border.color: "#ffd84a"
            Rectangle { x: 14; y: 10; width: 32; height: 32; radius: 16; color: "#37a526" }
            Rectangle { x: 8; y: 36; width: 44; height: 24; radius: 12; color: "#2f8de0" } }
        Text { x: 94; height: 84; verticalAlignment: Text.AlignVCenter; text: root.t("Favourites"); color: "white"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(36); style: Text.Raised; styleColor: "#073a90" }
        Rectangle { x: 5; y: 84; width: 560; height: 577; color: "white" }
        Rectangle { x: 565; y: 84; width: 304; height: 577; color: "#d4e4f9" }
        Column { x: 5; y: 84; width: 560
            Repeater { model: root.homeApps
                Rectangle { width: 560; height: 64; color: "white"
                    Rectangle { x: 16; y: 10; width: 44; height: 44; radius: 10; color: pg.icoCols[index % 9]
                        Text { anchors.centerIn: parent; text: root.t(modelData.label).charAt(0); color: "white"; font.bold: true; font.pixelSize: root.fs(26); font.family: pg.ff } }
                    Text { x: 78; width: 470; height: 64; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t(modelData.label); color: "#12233d"; font.family: pg.ff; font.pixelSize: root.fs(28); font.weight: Font.DemiBold }
                    Rectangle { x: 16; y: 63; width: 528; height: 1; color: "#e1e9f5" }
                    MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
                } } }
        // right column
        Rectangle { x: 581; y: 100; width: 272; height: 96; radius: 14
            gradient: Gradient { GradientStop { position: 0; color: "#5fc23c" } GradientStop { position: 1; color: "#2a8a14" } }
            border.width: 2; border.color: "#1f6d0e"
            Text { anchors.centerIn: parent; text: root.t("All Programs") + "  >"; color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(30); style: Text.Raised; styleColor: "#1f6d0e" }
            MouseArea { anchors.fill: parent; onClicked: root.go("apps") } }
        Text { x: 585; y: 220; text: root.t("Front light"); color: "#0a3f9e"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(24); visible: sys.light >= 0 }
        Grid { x: 581; y: 258; columns: 2; spacing: 8; visible: sys.light >= 0
            Repeater { model: [0, 25, 50, 75, 100]
                Rectangle { width: 132; height: 70; radius: 12; color: Math.abs(sys.light - modelData) <= 12 ? "#0a56c8" : "white"; border.width: 2; border.color: "#0a56c8"
                    Text { anchors.centerIn: parent; text: modelData === 0 ? root.t("Off") : modelData + "%"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(26); color: Math.abs(sys.light - modelData) <= 12 ? "white" : "#0a3f9e" }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = modelData } } } } }
        Rectangle { x: 581; y: 560; width: 272; height: 84; radius: 12; color: "#f4f8fe"; border.width: 2; border.color: "#9ec0ee"
            Text { anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter; color: "#0a3f9e"; font.family: pg.ff; font.pixelSize: root.fs(22); font.weight: Font.DemiBold
                text: { var h = root.nextHoliday(root.now); return h ? h[1] + "\n" + root.t(h[2]) : root.fmtDate(root.now, "MMMM yyyy") } } }
    }

    // ── taskbar ──
    Rectangle { x: 0; y: 1608; width: 954; height: 88
        gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 0.12; color: "#2a78e8" } GradientStop { position: 1; color: "#0a4fc0" } }
        Rectangle { x: 0; y: 0; width: parent.width; height: 2; color: "#8cc4ff" }
        Rectangle { x: 0; y: 0; width: 226; height: 88; radius: 24
            gradient: Gradient { GradientStop { position: 0; color: "#6bd04a" } GradientStop { position: 0.5; color: "#35a01f" } GradientStop { position: 1; color: "#26800f" } }
            Rectangle { x: 0; y: 0; width: 30; height: 30; color: "#6bd04a" }
            Rectangle { x: 20; y: 22; width: 44; height: 44; radius: 22; color: "white"
                Rectangle { x: 12; y: 12; width: 20; height: 20; radius: 10; color: "#35a01f" } }
            Text { x: 80; height: 88; verticalAlignment: Text.AlignVCenter; text: root.t("start"); color: "white"; font.family: pg.ff; font.italic: true; font.bold: true; font.pixelSize: root.fs(44); style: Text.Raised; styleColor: "#1f6d0e" }
            MouseArea { anchors.fill: parent; onClicked: root.go("apps") } }
        Rectangle { x: 560; y: 0; width: 394; height: 88; color: "#1c8fe6"; border.width: 2; border.color: "#0a56c8"
            Column { anchors.centerIn: parent; spacing: 2
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.clock(root.now); color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(34) }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: sys.battery + "%" + (sys.charging ? "+" : "") + "  -  " + (browser.portal ? root.t("login") : pg.online ? root.t("Wi-Fi") : root.t("offline")); color: "#e6f2ff"; font.family: pg.ff; font.pixelSize: root.fs(22) } } }
        Text { x: 250; width: 290; height: 88; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t("Home"); color: "white"; font.family: pg.ff; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; opacity: 0.9 }
    }
}
