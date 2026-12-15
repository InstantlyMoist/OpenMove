import QtQuick
import "CalendarLib.js" as CL
import "HabitsLib.js" as HL
import "RemindersLib.js" as RL
Item {
    // Strings from C++ shown here (translated where shown):
    // t: "P2000 collector not running"
    // t: "P2000 feed offline since %1"
    // t: "within %1 km · last 7 days"
    // t: "within %1 m · last 7 days"
    // t: "notes"
    // t: "notebook"
    // t: "Clear"
    // t: "Mostly clear"
    // t: "Partly cloudy"
    // t: "Overcast"
    // t: "Fog"
    // t: "Drizzle"
    // t: "Freezing drizzle"
    // t: "Light rain"
    // t: "Rain"
    // t: "Heavy rain"
    // t: "Freezing rain"
    // t: "Snow"
    // t: "Snow grains"
    // t: "Showers"
    // t: "Snow showers"
    // t: "Thunderstorm"
    // t: "Thunder & hail"
    // t: "pdf"
    // t: "epub"
    // ── black masthead: time, date, weather, status ──
    Rectangle {
        id: slab
        x: -48; y: -48; width: 954
        // 540 as shipped; the clock/weather block is 348 tall (big) or 215 (compact), the daylight bar adds 70, the status line 44
        height: 78 + (root.compactMast ? 215 : 348) + (root.showDaylight ? 70 : 0) + (statusRow.hasAny ? 44 : 0)
        color: "black"
        Item {
            x: 48; y: 44; width: 858; height: parent.height - 44 - 34
            Text {
                id: dateLine
                text: root.caps(root.fmtDate(root.now, "dddd")) + "   " + root.caps(root.fullDate(root.now))
                font.family: root.sans; font.pixelSize: root.fs(21); font.weight: Font.Bold; font.letterSpacing: 5; color: "#bbb"
            }
            Text {
                id: bigTime
                anchors.top: dateLine.bottom; anchors.topMargin: -26; x: -10
                width: root.showWeather ? 640 : 868
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: 60
                text: root.clock(root.now)
                font.family: root.serif; font.pixelSize: root.fs(root.compactMast ? 150 : 268, true); font.weight: Font.DemiBold; color: "white"
            }
            Column {                                   // first run: no location yet
                anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.topMargin: root.compactMast ? 20 : 60; spacing: 6
                visible: root.showWeather && (!sys.config.location || (sys.config.location.lat === 0 && sys.config.location.lon === 0))
                Text { anchors.right: parent.right; text: root.t("Set your"); font.family: root.serif; font.pixelSize: root.fs(40); color: "white" }
                Text { anchors.right: parent.right; text: root.t("location →"); font.family: root.serif; font.pixelSize: root.fs(40); color: "white" }
                Text { anchors.right: parent.right; text: root.t("FOR WEATHER"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#999" }
            }
            MouseArea {
                visible: root.showWeather && (!sys.config.location || (sys.config.location.lat === 0 && sys.config.location.lon === 0))
                anchors.right: parent.right; y: dateLine.height + 40; width: 260; height: 200; onClicked: root.go("app:Settings")
            }
            Column {                                   // weather
                anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.topMargin: root.compactMast ? 14 : 34
                spacing: root.compactMast ? 2 : 4
                visible: root.showWeather && live.weather.temp !== undefined
                Text { anchors.right: parent.right; text: root.temp(live.weather.temp); font.family: root.serif; font.pixelSize: root.fs(root.compactMast ? 72 : 112); font.weight: Font.DemiBold; color: "white"; height: root.compactMast ? 72 : 112 }
                Text { anchors.right: parent.right; width: Math.min(implicitWidth, 220); horizontalAlignment: Text.AlignRight
                       fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; text: root.t(live.weather.text || ""); font.family: root.serif; font.pixelSize: root.fs(root.compactMast ? 28 : 34); color: "white" }
                Text { anchors.right: parent.right; text: root.t("H %1   L %2", root.temp(live.weather.high), root.temp(live.weather.low))
                       font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2; color: "#bbb" }
                Text { anchors.right: parent.right; text: "↑ " + root.hm(live.weather.sunrise) + "   ↓ " + root.hm(live.weather.sunset)
                       visible: root.showSun
                       font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2; color: "#bbb" }
            }
            Item {                                     // the day in 48 half hours: tall = daylight, white = past
                id: dayStrip
                anchors.bottom: statusRow.hasAny ? slabRule.top : parent.bottom; anchors.bottomMargin: statusRow.hasAny ? 18 : 0
                visible: root.showDaylight
                width: parent.width; height: 52
                readonly property int nowM: root.now.getHours() * 60 + root.now.getMinutes()
                readonly property int rise: root.minutesOf(live.weather.sunrise)
                readonly property int set: root.minutesOf(live.weather.sunset)
                Row {
                    spacing: 6
                    Repeater {
                        model: 48
                        Item {
                            width: (858 - 47 * 6) / 48; height: 34
                            readonly property int m: index * 30 + 15
                            readonly property bool day: dayStrip.rise >= 0 ? (m >= dayStrip.rise && m <= dayStrip.set) : (index >= 16 && index < 34)
                            Rectangle {
                                anchors.bottom: parent.bottom; width: parent.width
                                height: parent.day ? 34 : 12
                                color: index * 30 <= dayStrip.nowM ? (Math.floor(dayStrip.nowM / 30) === index ? root.accent : "white") : (day ? "#8a6a14" : "#4a4a4a")
                            }
                        }
                    }
                }
                Repeater {
                    model: ["00", "06", "12", "18", "24"]
                    Text { x: index === 4 ? parent.width - width : index * parent.width / 4 - (index ? width / 2 : 0); y: 38
                           text: modelData; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 1; color: "#888" }
                }
            }
            Rectangle { id: slabRule; visible: statusRow.hasAny; anchors.bottom: statusRow.top; anchors.bottomMargin: 18; width: parent.width; height: 2; color: "#777" }
            Row {
                visible: root.showMoon
                anchors.right: parent.right; anchors.verticalCenter: statusRow.verticalCenter; spacing: 12
                Canvas {                               // tonight's moon
                    id: moon
                    width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter
                    property real age: root.moonAge(root.now)
                    onAgeChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"), r = 12, cx = 13, cy = 13
                        c.reset()
                        c.fillStyle = "#333"; c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI); c.fill()
                        var f = age / 29.530588853, k = Math.cos(f * 2 * Math.PI)      // 1 new … -1 full
                        c.fillStyle = "white"; c.beginPath()
                        var waxing = f < 0.5
                        c.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, !waxing)
                        c.ellipse(cx - Math.abs(k) * r, cy - r, 2 * Math.abs(k) * r, 2 * r)
                        c.fill()
                        if (k > 0) { c.fillStyle = "#333"; c.beginPath(); c.ellipse(cx - k * r, cy - r, 2 * k * r, 2 * r); c.fill() }
                        c.strokeStyle = "#888"; c.lineWidth = 1; c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI); c.stroke()
                    }
                }
                Text { text: root.t(root.moonName(moon.age)); anchors.verticalCenter: parent.verticalCenter
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#bbb" }
            }
            Row {
                id: statusRow
                readonly property bool hasAny: root.showBattery || root.showNetwork || root.showDayOfYear || root.showMoon
                anchors.bottom: parent.bottom; spacing: 14
                height: Math.max(childrenRect.height, 26)
                Row {                                  // battery
                    visible: root.showBattery; spacing: 14
                    Item {                             // battery glyph
                        width: 46; height: 22; anchors.verticalCenter: parent.verticalCenter
                        visible: sys.battery >= 0
                        Rectangle { width: 42; height: 22; radius: 4; color: "transparent"; border.color: "white"; border.width: 2 }
                        Rectangle { x: 42; y: 7; width: 4; height: 8; color: "white" }
                        Rectangle { x: 4; y: 4; height: 14; radius: 1; color: "white"; width: Math.max(2, 34 * sys.battery / 100) }
                    }
                    Text { visible: sys.battery >= 0; text: sys.charging ? root.t("%1%  CHARGING", sys.battery) : sys.battery + "%"; font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2.5
                           color: sys.charging ? root.lightGreen : sys.battery <= 20 ? root.accent : "white" }
                    Text { visible: sys.marker >= 0 && sys.battery >= 0; text: "·"; font.pixelSize: root.fs(19); color: "#888" }
                    Text { visible: sys.marker >= 0                    // the Marker's battery (from the pen holder)
                           text: sys.markerCharging ? root.t("MARKER %1%  CHARGING", sys.marker) : root.t("MARKER %1%", sys.marker)
                           font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2.5
                           color: sys.markerCharging ? root.lightGreen : sys.marker <= 15 ? root.accent : "white" }
                }
                Row {                                  // network (or: this Wi-Fi needs a login in the Browser)
                    visible: root.showNetwork || browser.portal; spacing: 14
                    Text { visible: root.showBattery && sys.battery >= 0; text: "·"; font.pixelSize: root.fs(19); color: "#888" }
                    Text { text: browser.portal ? root.t("WI-FI NEEDS LOGIN · OPEN ›") : sys.network.indexOf("Wi-Fi 1") === 0 ? root.t("ONLINE") : root.t("OFFLINE"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2.5
                           color: browser.portal ? "#ffc233" : sys.network.indexOf("Wi-Fi 1") === 0 ? root.lightGreen : root.accent
                           MouseArea { enabled: browser.portal; anchors.fill: parent; anchors.margins: -26; onClicked: root.openBrowser("portal") } }
                }
                Row {                                  // day of the year
                    visible: root.showDayOfYear; spacing: 14
                    Text { visible: (root.showBattery && sys.battery >= 0) || root.showNetwork; text: "·"; font.pixelSize: root.fs(19); color: "#888" }
                    Text { text: root.t("DAY %1  %2%", root.dayOfYear(root.now), Math.round(100 * root.dayOfYear(root.now) / 365))
                           font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2.5; color: "white" }
                }
            }
        }
    }

    // ── front light: tap a segment ──
    Item {
        id: lightRow
        anchors.top: slab.bottom; anchors.topMargin: root.showLightRow ? 26 : 0
        width: 858; height: root.showLightRow ? 64 : 0
        visible: root.showLightRow && sys.light >= 0
        Text { id: lightLabel; anchors.verticalCenter: parent.verticalCenter; text: root.t("LIGHT"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 4 }
        Row {
            anchors.left: lightLabel.right; anchors.leftMargin: 26; anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: 10
                Rectangle {
                    width: 56; height: 54; radius: 6
                    color: sys.light >= (index + 1) * 10 - 5 ? "black" : "white"
                    border.color: "black"; border.width: 2
                    MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: { root.touch(); sys.light = (index + 1) * 10 } }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: 86; height: 54; radius: 6; color: sys.light === 0 ? "black" : "white"; border.color: "black"; border.width: 2
            Text { anchors.centerIn: parent; text: root.t("OFF"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2; color: sys.light === 0 ? "white" : "black" }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } }
        }
    }

    // ── apps: a numbered index ──
    Grid {
        id: appGrid
        anchors.top: lightRow.bottom; anchors.topMargin: 22
        columns: 3; columnSpacing: 18; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item {
                width: (858 - 36) / 3; height: 100
                Rectangle { width: parent.width; height: 3; color: "black" }
                Text { y: 14; visible: root.tileNumbers; text: "0" + (index + 1); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#777" }
                Text { y: 12; anchors.right: parent.right; visible: root.tileNumbers; text: "→"; font.family: root.sans; font.pixelSize: root.fs(24); color: "#777" }
                Text { y: root.tileNumbers ? 36 : 22; width: parent.width; elide: Text.ElideRight; text: root.t(modelData.label); font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold }
                MouseArea {
                    anchors.fill: parent
                    onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page)
                }
            }
        }
    }

    Component {
        id: modelsPanel
        Item {
            width: 858; height: models.y + models.height
            Item {
                id: modelsHead
                                width: 858; height: 44
                Rectangle { width: parent.width; height: 3; color: "black" }
                Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                Text { x: 22; y: 14; text: root.t("NEW MODELS"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 4 }
                Text { y: 14; anchors.right: parent.right
                       text: !live.aiUpdated ? root.t("CHECKING") : root.ago(live.aiUpdated) === "now" ? root.t("LIVE") : root.t("CHECKED %1 AGO", root.caps(root.t(root.ago(live.aiUpdated))))
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            }
            Item {                                   // the latest drop, big
                id: hero
                anchors.top: modelsHead.bottom; anchors.topMargin: 10
                width: 858; height: root.aiData.length ? 132 : 0
                visible: root.aiData.length > 0
                property var m: root.aiData.length ? root.aiData[0] : ({})
                Text { text: root.t("LATEST DROP  ·  %1  ·  %2", root.caps(hero.m.source || ""), root.caps(root.t(root.ago(hero.m.when || ""))))
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent }
                Text { y: 22; width: parent.width; elide: Text.ElideRight; text: hero.m.title || ""
                       font.family: root.serif; font.pixelSize: root.fs(84); font.weight: Font.DemiBold }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(hero.m.title, hero.m.source, hero.m.summary || "", hero.m.link || "") }
            }
            Column {
                id: models
                anchors.top: hero.bottom; anchors.topMargin: 0
                Repeater {
                    model: root.aiData.slice(1, 4)
                    Item {
                        width: 858; height: 60
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc"; visible: index < 2 }
                        Text { id: idx; anchors.verticalCenter: parent.verticalCenter; width: 62
                               text: "0" + (index + 2); font.family: root.serif; font.pixelSize: root.fs(30); color: "#666" }
                        Text { anchors.left: idx.right; anchors.right: meta.left; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                               elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
                        Column {
                            id: meta; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            Text { anchors.right: parent.right; text: root.caps(modelData.source); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2 }
                            Text { anchors.right: parent.right; text: root.caps(root.t(root.ago(modelData.when))); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#666" }
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.source, modelData.summary || "", modelData.link || "") }
                    }
                }
            }
        }
    }
    Component {                              // top headlines from rmnews (feeds.conf)
        id: headlinesPanel
        Item {
            width: 858; height: hlRows.y + hlRows.height
            readonly property var hl: root.newsData
            Item {
                id: hlHead; width: 858; height: 44
                Rectangle { width: parent.width; height: 3; color: "black" }
                Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                Text { x: 22; y: 14; text: root.t("HEADLINES"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 4 }
                Text { y: 14; anchors.right: parent.right; text: sys.newsUpdated ? root.t("UPDATED %1", sys.newsUpdated) : root.t("WAITING FOR NEWS")
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            }
            Item {
                id: hlHero; anchors.top: hlHead.bottom; anchors.topMargin: 10; width: 858; height: parent.hl.length ? 150 : 0
                visible: parent.hl.length > 0
                property var m: parent.hl.length ? parent.hl[0] : ({})
                Text { text: root.caps(hlHero.m.feed || "") + (hlHero.m.when ? "  ·  " + root.caps(root.t(root.ago(hlHero.m.when))) : "")
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent }
                Text { y: 26; width: parent.width; height: 116; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: hlHero.m.title || ""; font.family: root.serif; font.pixelSize: root.fs(50); font.weight: Font.DemiBold; lineHeight: 0.95 }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(hlHero.m.title, hlHero.m.feed, hlHero.m.summary || "", hlHero.m.link || "") }
            }
            Column {
                id: hlRows; anchors.top: hlHero.bottom
                Repeater {
                    model: parent.parent.hl.slice(1, root.headlineCount)
                    Item {
                        width: 858; height: 60
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc"; visible: index < root.headlineCount - 2 }
                        Text { anchors.left: parent.left; anchors.right: hm.left; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                               elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                        Text { id: hm; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.caps(modelData.feed || "")
                               font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: "#666" }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                    }
                }
                Serif { visible: parent.parent.hl.length === 0; width: 858; font.pixelSize: root.fs(30); color: "#777"; topPadding: 20
                        text: root.t("No headlines yet. They arrive with the next news refresh (hourly, or right after Wi-Fi connects).") ; wrapMode: Text.WordWrap }
            }
        }
    }
    Component {                              // 7-day forecast strip
        id: forecastPanel
        Item {
            width: 858; height: 340
            readonly property var days: (root.wxData.daily || []).slice(0, 7)
            Rectangle { width: parent.width; height: 3; color: "black" }
            Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.blue }
            Text { x: 22; y: 14; text: root.t("THIS WEEK"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 4 }
            Text { y: 14; anchors.right: parent.right; text: root.caps(sys.config.location.name || root.t("set location in settings"))
                   font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            Row {
                y: 60
                Repeater {
                    model: parent.parent.days
                    Item {
                        width: 858 / 7; height: 270
                        readonly property date d: new Date(modelData.date + "T12:00:00")
                        Rectangle { visible: index > 0; width: 1; height: parent.height; color: "#ddd" }
                        Text { y: 6; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? root.t("TODAY") : root.caps(root.fmtDate(d, "ddd"))
                               font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: index === 0 ? root.accent : "black" }
                        Text { y: 40; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high)
                               font.family: root.serif; font.pixelSize: root.fs(56); font.weight: Font.DemiBold; color: root.tempColor(modelData.high) }
                        Text { y: 110; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low)
                               font.family: root.serif; font.pixelSize: root.fs(34); color: "#777" }
                        Text { y: 160; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2
                               text: root.t(modelData.text || ""); font.family: root.serif; font.pixelSize: root.fs(22); color: "#444" }
                        Text { y: 230; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"
                               font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; color: modelData.rain >= 50 ? root.blue : "#666" }
                    }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
        }
    }
    Component {                              // most recent reMarkable notebooks (top panel: light, bottom panel: black)
        id: notebooksPanel
        Item {
            id: nbp
            property bool dark: false
            width: 858; height: dark ? (parent ? parent.height : 600) : nbHead.height + 10 + 330
            readonly property var docs: sys.recentDocuments(4)
            Item {
                id: nbHead; width: 858; height: 44
                Rectangle { width: parent.width; height: 3; color: nbp.dark ? "white" : "black" }
                Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                Text { x: 22; y: 14; text: root.t("NOTEBOOKS"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 4; color: nbp.dark ? "white" : "black" }
                Text { y: 14; anchors.right: parent.right; text: root.t("OPEN ALL ›"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: nbp.dark ? "#999" : "#777" }
                MouseArea { anchors.fill: parent; onClicked: sys.openNotebooks() }
            }
            Row {
                anchors.top: nbHead.bottom; anchors.topMargin: 10; spacing: 14
                Repeater {
                    model: nbp.docs
                    Item {
                        width: 204; height: 330
                        Rectangle { width: 204; height: 250; color: nbp.dark ? "#222" : "#f1f1ee"; border.width: 1; border.color: nbp.dark ? "#666" : "#bbb"
                            Image { anchors.fill: parent; anchors.margins: 2; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true; sourceSize: Qt.size(204, 250)
                                    source: modelData.thumb ? "file://" + modelData.thumb : "" }
                            Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: root.sans
                                   font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: nbp.dark ? "#888" : "#666" }
                        }
                        Text { y: 256; width: 204; height: 48; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.9
                               text: modelData.name; font.family: root.serif; font.pixelSize: root.fs(24); font.weight: Font.DemiBold; color: nbp.dark ? "white" : "black" }
                        Text { y: 306; text: modelData.pages === 1 ? root.t("1 PAGE") : root.t("%1 PAGES", modelData.pages); font.family: root.sans; font.pixelSize: root.fs(18)
                               font.weight: Font.Bold; font.letterSpacing: 2; color: "#666" }
                        MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
                    }
                }
            }
            Serif { visible: nbp.docs.length === 0; y: 70; width: 858; font.pixelSize: root.fs(30); color: "#777"; wrapMode: Text.WordWrap
                    text: root.t("No notebooks yet. Tap the heading to open the reMarkable app.") }
        }
    }
    Loader {
        id: topPanel
        anchors.top: appGrid.bottom; anchors.topMargin: 24
        width: 858
        sourceComponent: root.homeTop === "none" ? null : ({ models: modelsPanel, forecast: forecastPanel, notebooks: notebooksPanel })[root.homeTop] || headlinesPanel
    }

    // ── 112 nearby: halftone fade, then a black panel to the bottom edge ──
    Canvas {
        id: halftone
        anchors.top: topPanel.bottom; anchors.topMargin: 6
        visible: root.homeBottom !== "none"
        x: -48; width: 954; height: 66
        onPaint: {
            var c = getContext("2d"), step = 10
            c.reset(); c.fillStyle = "black"
            for (var y = step / 2; y < height; y += step) {
                var t = y / height, r = Math.max(0.8, t * t * step * 0.78)
                for (var x = ((y / step) % 2 ? step / 2 : 0); x < width + step; x += step) {
                    c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill()
                }
            }
        }
    }
    Rectangle {
        visible: root.homeBottom !== "none"
        anchors.top: halftone.bottom
        anchors.bottom: parent.bottom; anchors.bottomMargin: -48
        x: -48; width: 954
        color: "black"
        Component { id: nearbyPanel
            Item {
                width: 858; height: parent ? parent.height : 600
                Text { id: p112; text: "112"; font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; color: root.accent }
                Text { anchors.left: p112.right; anchors.leftMargin: 18; anchors.baseline: p112.baseline
                       text: root.t("NEARBY"); font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 5; color: "white" }
                Text { anchors.right: parent.right; anchors.baseline: p112.baseline
                       text: root.caps(root.t(live.p2000Status)); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                Item {
                    anchors.top: p112.bottom; anchors.topMargin: 14; anchors.bottom: parent.bottom
                    width: parent.width; clip: true
                    Column {
                        visible: live.p2000.length === 0
                        spacing: 6
                        Text { text: root.t("All quiet."); font.family: root.serif; font.pixelSize: root.fs(54); color: "white" }
                        Text { width: 858; wrapMode: Text.WordWrap; color: "#aaa"; font.family: root.sans; font.pixelSize: root.fs(22)
                               text: root.t("No emergency calls with a street address near home in the last 7 days.") }
                    }
                    Item {                       // only whole entries: one that would run off the bottom is left out
                        id: nbRows; anchors.fill: parent
                        Repeater {
                            model: live.p2000.slice(0, 8)
                            P2000Row { alert: modelData; lines: 1; inverted: true; y: index * (height + 14); visible: y + height <= nbRows.height }
                        }
                    }
                }
            }
        }
        Component {                          // "Today": next holiday, shopping list, habits, quote of the day
            id: todayPanel
            Item {
                width: 858; height: parent ? parent.height : 600
                readonly property var tick: root.now
                readonly property var nextHol: root.nextHoliday(root.now)
                readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
                readonly property var nextEv: { var t = tick; return CL.next(CL.parse(sys.readData("calendar")), root.now, 30) }   // today's or the next event within a month
                readonly property int habitsDone: { var t = tick; return HL.doneCount(sys.readData("habits_list"), sys.readData("habits"), root.fmtDate(root.now, "yyyy-MM-dd")) }
                readonly property var rem: { var t = tick; return RL.next(sys.readData("reminders"), root.now.getTime(), 3) }
                QuoteOfDay { id: qod }
                readonly property var q: qod.q
                // the quote sits at the bottom with all the room it needs; the rows above it are dropped from the bottom when they don't fit
                readonly property bool quoteOn: root.setting("home.todayQuote", true)
                readonly property bool headOn: root.setting("home.todayHeader", true)
                readonly property var want: [root.setting("home.todayHoliday", true) && !!nextHol, root.setting("home.todayShopping", true),
                                             root.setting("home.todayEvents", true) && !!nextEv, root.setting("home.todayHabits", true), root.setting("home.todayReminders", true) && rem.length > 0]
                function shown(i) { var r = 0; for (var j = 0; j < i; j++) if (want[j]) r++; return want[i] && r < fits }
                Text { id: rowM; visible: false; text: "Ag"; font.family: root.serif; font.pixelSize: root.fs(34) }
                readonly property bool tight: height < 300
                readonly property int gap: tight ? 8 : 14
                readonly property real top0: headOn ? tdh.height + (tight ? 4 : 16) : 0
                function avail(rows) { return height - top0 - rows * (rowM.implicitHeight + 14) - qAttr.implicitHeight - 2 * gap - 5 }
                readonly property int fits: { var n = want.filter(function (w) { return w }).length
                                              if (!quoteOn) return Math.max(0, Math.floor((height - top0 + 14) / (rowM.implicitHeight + 14)))
                                              for (var k = n; k > 0; k--) if (avail(k) >= qText.needH) return k
                                              return 0 }
                Text { id: tdh; visible: headOn; text: root.t("Today"); font.family: root.serif; font.pixelSize: root.fs(height < 300 ? 44 : 64); font.weight: Font.DemiBold; color: "white" }
                Text { visible: headOn; anchors.right: parent.right; anchors.baseline: tdh.baseline; text: root.caps(root.longDate(root.now))
                       font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                Column {
                    y: parent.top0; width: 858; spacing: 14
                    Row { spacing: 18; visible: parent.parent.shown(0)
                        Text { width: 150; text: root.t("HOLIDAY"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: root.fs(34)
                               text: parent.parent.parent.nextHol ? parent.parent.parent.nextHol[1] + "  ·  " + root.t(parent.parent.parent.nextHol[2]) : "" } }
                    Row { spacing: 18; visible: parent.parent.shown(1)
                        Text { width: 150; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("SHOPPING"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: root.lightGreen; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: root.fs(34)
                               text: parent.parent.parent.shop.length ? root.t("%1 to buy: %2", parent.parent.parent.shop.length, parent.parent.parent.shop.join(", ")) : root.t("Nothing on the list") } }
                    Row { spacing: 18; visible: parent.parent.shown(2)
                        Text { width: 150; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("EVENTS"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#ddd"; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: root.fs(34)
                               text: { var n = parent.parent.parent.nextEv; return n ? (n.days === 0 ? "" : root.fmtDate(n.date, "ddd d") + ": ") + CL.line(n.evs) : "" } } }
                    Row { spacing: 18; visible: parent.parent.shown(3)
                        Text { width: 150; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("HABITS"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: root.amber; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: root.fs(34)
                               text: root.t("%1 done today", parent.parent.parent.habitsDone) } }
                    Row { spacing: 18; visible: parent.parent.shown(4)
                        Text { width: 150; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; text: root.t("REMINDERS"); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#7fb0ff"; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: root.fs(34)
                               text: RL.summary(parent.parent.parent.rem, root.now.getTime(), root.t, root.fmtDate, root.clock24) } }
                }
                Column {
                    id: qBox; anchors.bottom: parent.bottom; width: 858; spacing: parent.gap; visible: parent.quoteOn
                    Rectangle { width: 858; height: 1; color: "#444" }
                    QuoteFit { id: qText; width: 858; maxH: qBox.parent.avail(qBox.parent.fits); text: "“" + qBox.parent.q.t + "”"; size: 36 }
                    Text { id: qAttr; width: 858; elide: Text.ElideRight; text: root.caps([qBox.parent.q.a, qBox.parent.q.b].filter(function (x) { return x }).join("  ·  ")); font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                }
            }
        }
        Loader {
            x: 48; y: 30; width: 858; height: parent.height - 60
            sourceComponent: root.homeBottom === "nearby112" ? nearbyPanel : root.homeBottom === "notebooks" ? notebooksPanel : todayPanel
            onLoaded: if (root.homeBottom === "notebooks") item.dark = true
        }
        MouseArea { anchors.fill: parent; enabled: root.homeBottom !== "notebooks"; onClicked: root.go(root.homeBottom === "nearby112" ? "p2000" : "app:Quotes") }
    }
}
