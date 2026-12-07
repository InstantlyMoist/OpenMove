// rmshell UI — e-ink first: high contrast, no animation, no scrolling, big targets.
import QtQuick
import Rmshell 1.0
import "QuotesData.js" as QD

Rectangle {
    id: root
    width: 954; height: 1696
    color: "white"

    property string page: startPage.indexOf("app:") === 0 ? startPage : (startPage.split(/[:#]/)[0] || "home")
    property date now: new Date()
    property double lastTick: Date.now()
    property double lastInput: Date.now()
    property double wokeAt: 0
    readonly property string serif: "EB Garamond"
    readonly property string sans: "Noto Sans"

    function touch() { lastInput = Date.now() }
    // Settings › Apps & games: hidden apps (page ids) and the page shown at start
    function appHidden(p) { return setting("apps.hidden", []).indexOf(p) >= 0 }
    Component.onCompleted: {
        var sp = setting("apps.startPage", "home")
        if ((startPage === "" || startPage === "home") && sp !== "home") page = sp
        if (startPage.indexOf("#quick") >= 0) quick.open()          // screenshot hook: "home#quick"
    }

    // ── settings: sys.config (config.json) read/write by dotted path ─────────
    //   root.setting("power.autoSleep", 15)      value, or the default if unset
    //   root.setSetting("power.autoSleep", 30)   merges into config.json (arrays are replaced whole)
    function setting(path, dflt) {
        var o = sys.config, ks = path.split(".")
        for (var i = 0; i < ks.length; i++) { if (o === undefined || o === null) return dflt; o = o[ks[i]] }
        return o === undefined || o === null ? dflt : o
    }
    function setSetting(path, v) {
        var ks = path.split("."), m = {}, cur = m
        for (var i = 0; i < ks.length - 1; i++) { cur[ks[i]] = {}; cur = cur[ks[i]] }
        cur[ks[ks.length - 1]] = v
        sys.setConfig(m)
    }

    // ── staying awake ────────────────────────────────────────────────────────
    // Auto-sleep after power.autoSleep idle minutes (0 = never). These pages keep the tablet awake,
    // and any app can set root.appKeepAwake = true while it needs to (reset on every page change).
    readonly property var awakePages: ["timer", "editor", "app:Pomodoro", "app:Stopwatch", "app:DeskClock", "app:ChessClock", "app:Doom"]
    property bool appKeepAwake: false
    onPageChanged: appKeepAwake = false
    function mustStayAwake() {
        return awakePages.indexOf(page) >= 0 || appKeepAwake || web.running || llm.status === "thinking" || engine.busy
            || (sys.charging && !sys.lidClosed && setting("power.awakeCharging", false))
    }
    function go(p) { touch(); page = p }
    property date sleptAt: new Date()
    function goSleep() {
        quick.visible = false
        sleptAt = new Date()
        page = "sleep"
        sleepDelay.restart()            // let the sleep screen reach the glass first
    }
    function woke() {
        // opened by the pen magnet (same sensor) or a stray wake while the cover is shut: sleep on
        if (sys.lidClosed && setting("power.coverSleep", true)) { sys.suspend(); return }
        sleepDelay.stop(); sys.cancelSuspend()
        wokeAt = Date.now(); lastInput = Date.now()
        now = new Date()
        sys.refresh()
        page = "home"
    }

    Timer {                             // 1 s heartbeat: clock (per minute), wake + idle detection
        interval: 1000; running: true; repeat: true
        onTriggered: {
            var t = Date.now()
            if (t - root.lastTick > 5000 && root.page === "sleep") root.woke()
            root.lastTick = t
            var mins = root.setting("power.autoSleep", 15)
            if (mins > 0 && root.page !== "sleep" && sys.idleSeconds() >= mins * 60 && !root.mustStayAwake()) root.goSleep()
            var d = new Date()
            if (d.getMinutes() !== root.now.getMinutes() || d.getHours() !== root.now.getHours()) root.now = d
        }
    }
    Timer { interval: 30 * 1000; running: root.page !== "sleep" && root.page !== "editor"; repeat: true; onTriggered: sys.refresh() }
    Timer { id: sleepDelay; interval: 1500; onTriggered: sys.suspend() }

    Connections {
        target: sys
        function onLidChanged() {
            if (sys.lidClosed && root.setting("power.coverSleep", true) && root.page !== "sleep") root.goSleep()
            else if (!sys.lidClosed && root.page === "sleep") root.woke()
        }
        function onPowerPressed() {
            if (root.page === "sleep") root.woke()
            else if (Date.now() - root.wokeAt > 2500) root.goSleep()
        }
    }

    // ── building blocks ─────────────────────────────────────────────────────
    component Button: Rectangle {
        id: b
        property string label
        property int size: 34
        property bool filled: false
        signal clicked
        height: 96; radius: 14
        color: filled ? "black" : "white"
        border.color: "black"; border.width: 3
        Text {
            anchors.centerIn: parent
            text: b.label; font.family: root.sans; font.pixelSize: b.size; font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            color: b.filled ? "white" : "black"
        }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); b.clicked() } }
    }

    component Tile: Rectangle {
        id: t
        property string label
        property string sub
        property int size: 54
        signal clicked
        height: 168; radius: 18
        border.color: "black"; border.width: 4
        Column {
            anchors.left: parent.left; anchors.leftMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text { text: t.label; font.family: root.serif; font.pixelSize: t.size; font.weight: Font.DemiBold }
            Text { text: t.sub; font.family: root.sans; font.pixelSize: 24; color: "#444"; visible: t.sub !== "" }
        }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); t.clicked() } }
    }

    component SectionHead: Item {
        id: sh
        property string title
        property string note
        width: 858; height: 58
        Rectangle { width: parent.width; height: 3; color: "black" }
        Text { anchors.bottom: parent.bottom; text: sh.title; font.family: root.serif; font.pixelSize: 40; font.weight: Font.DemiBold }
        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 6; anchors.right: parent.right
               text: sh.note; font.family: root.sans; font.pixelSize: 20; color: "#555" }
    }

    component P2000Row: Column {
        id: pr
        property var alert
        property int lines: 1
        property bool inverted: false
        width: 858; spacing: 0
        Text {
            text: root.clock(new Date(pr.alert.when)) + "  ·  " + pr.alert.kind.toUpperCase() + "  ·  " + root.distM(pr.alert.dist)
                  + (new Date(pr.alert.when).toDateString() !== root.now.toDateString() ? "  ·  " + Qt.formatDate(new Date(pr.alert.when), "d MMM") : "")
            font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 1.5; color: pr.inverted ? "#aaa" : "#555"
        }
        Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: pr.lines; elide: Text.ElideRight
               text: pr.alert.msg; font.family: root.sans; font.pixelSize: 27; color: pr.inverted ? "white" : "black" }
    }

    component Header: Item {
        id: h
        property string title
        width: parent.width; height: 120
        Button { id: back; label: "‹ Home"; width: 220; anchors.verticalCenter: parent.verticalCenter; onClicked: root.go("home") }
        Text {
            anchors.left: back.right; anchors.leftMargin: 36; anchors.verticalCenter: parent.verticalCenter
            text: h.title; font.family: root.serif; font.pixelSize: 64; font.weight: Font.DemiBold
        }
    }

    function ago(iso) { var tick = root.now; return live.ago(iso) }   // re-evaluated every minute
    // ── region formatting (Settings › Location & region). Use these instead of hard-coding units. ──
    readonly property bool clock24: setting("region.clock24", true)
    readonly property bool imperial: setting("region.units", "metric") === "imperial"
    readonly property int weekStart: setting("region.weekStart", 1)          // 0 Sunday, 1 Monday, 6 Saturday
    function clock(d) { return Qt.formatTime(d, clock24 ? "HH:mm" : "h:mm AP") }
    function temp(c) { return c === undefined || c === null || isNaN(c) ? "–" : Math.round(imperial ? c * 9 / 5 + 32 : c) + "°" }
    function tempUnit() { return imperial ? "°F" : "°C" }
    function dist(km, digits) { var v = imperial ? km * 0.621371 : km; return v.toFixed(digits === undefined ? (v < 10 ? 1 : 0) : digits) + (imperial ? " mi" : " km") }
    function speed(kmh) { return Math.round(imperial ? kmh * 0.621371 : kmh) + (imperial ? " mph" : " km/h") }
    function rain(mm) { return imperial ? (mm / 25.4).toFixed(2) + " in" : mm.toFixed(1) + " mm" }
    function shortDate(d) {
        var f = setting("region.dateFormat", "dmy")
        return Qt.formatDate(d, f === "mdy" ? "MMM d, yyyy" : f === "ymd" ? "yyyy-MM-dd" : "d MMM yyyy")
    }
    function longDate(d) {
        var f = setting("region.dateFormat", "dmy")
        return Qt.formatDate(d, f === "mdy" ? "dddd MMMM d" : f === "ymd" ? "dddd yyyy-MM-dd" : "dddd d MMMM")
    }
    function fullDate(d) {              // date with the month spelled out (home masthead)
        var f = setting("region.dateFormat", "dmy")
        return Qt.formatDate(d, f === "mdy" ? "MMMM d, yyyy" : f === "ymd" ? "yyyy-MM-dd" : "d MMMM yyyy")
    }
    function hm(s) {                    // "07:45" (as delivered by the weather feed) in the chosen clock style
        var m = minutesOf(s)
        return m < 0 ? (s || "") : clock(new Date(2000, 0, 1, Math.floor(m / 60), m % 60))
    }
    function hourLabel(h) {             // "15" -> "15" or "3p"
        var n = parseInt(h)
        return clock24 || isNaN(n) ? h : (n % 12 || 12) + (n < 12 ? "a" : "p")
    }
    function distM(m) {                 // metres: short distances in m / ft, long ones in km / mi
        return m >= 1000 ? dist(m / 1000, 1) : imperial ? Math.round(m * 3.28084) + " ft" : m + " m"
    }
    function statusLine() {
        var s = sys.battery >= 0 ? "Battery " + sys.battery + "%" + (sys.charging ? " · charging" : "") : ""
        return s + (s ? "   ·   " : "") + sys.network
    }

    Loader {
        anchors.fill: parent
        anchors.margins: root.page === "editor" || root.page === "app:Doom" ? 0 : 48
        sourceComponent: root.page.indexOf("app:") === 0 ? appFilePage
                       : root.page === "apps" ? appsPage
                       : root.page === "news" ? newsPage
                       : root.page === "notes" ? notesPage
                       : root.page === "weather" ? weatherPage
                       : root.page === "calendar" ? calendarPage
                       : root.page === "sudoku" ? sudokuPage
                       : root.page === "editor" ? editorPage
                       : root.page === "timer" ? timerPage
                       : root.page === "calc" ? calcPage
                       : root.page === "system" ? systemPage
                       : root.page === "sleep" ? sleepPage
                       : root.page === "reader" ? readerPage
                       : root.page === "p2000" ? p2000Page
                       : homePage
    }

    // ── home ────────────────────────────────────────────────────────────────
    function caps(t) { return String(t === undefined || t === null ? "" : t).toUpperCase() }
    // home panels and region come from config.json (Settings app)
    //   home.top / home.bottom / home.favourites / home.clockStyle / home.show* ... (Settings › Home screen)
    readonly property string homeTop: setting("home.top", "headlines")
    readonly property string homeBottom: setting("home.bottom", "today")
    readonly property bool compactMast: setting("home.clockStyle", "big") === "compact"
    readonly property bool showWeather: setting("home.showWeather", true)
    readonly property bool showSun: setting("home.showSun", true)
    readonly property bool showDaylight: setting("home.showDaylight", true)
    readonly property bool showBattery: setting("home.showBattery", true)
    readonly property bool showNetwork: setting("home.showNetwork", true)
    readonly property bool showDayOfYear: setting("home.showDayOfYear", true)
    readonly property bool showMoon: setting("home.showMoon", true)
    readonly property bool showLightRow: setting("home.showLight", true)
    readonly property bool tileNumbers: setting("home.tileNumbers", true)
    readonly property int headlineCount: Math.max(1, Math.min(4, setting("home.headlineCount", 4)))
    readonly property var homeApps: {   // the nine favourite tiles: [{ label, page }], missing slots fall back to the defaults
        var f = setting("home.favourites", []), out = []
        for (var i = 0; i < 9; i++) {
            var e = f && f.length > i ? f[i] : null
            out.push(e && e.length >= 2 ? { label: String(e[0]), page: String(e[1]) } : { label: apps[i].label, page: apps[i].page })
        }
        return out
    }
    function nextHoliday(d) {           // [date, name, "today" | "in N days"] within 60 days, or null
        var t0 = new Date(d.getFullYear(), d.getMonth(), d.getDate()), best = null
        var hs = holidays(d.getFullYear()).concat(holidays(d.getFullYear() + 1))
        for (var i = 0; i < hs.length; i++) { var n = Math.round((hs[i][0] - t0) / 86400000); if (n >= 0 && n <= 60 && (!best || n < best[3])) best = [hs[i][0], hs[i][1], n === 0 ? "today" : n === 1 ? "tomorrow" : "in " + n + " days", n] }
        return best
    }
    readonly property color accent: "#d4141c"            // Gallery 3 colour panel: a few colours, used where they mean something
    readonly property color green: "#178a3c"
    readonly property color blue: "#1f5fbf"
    readonly property color amber: "#e09a00"
    readonly property color lightGreen: "#5fd17f"         // readable on the black masthead
    function tempColor(t) { return t <= 0 ? "#1f5fbf" : t <= 8 ? "#3f8fd0" : t <= 15 ? "#178a3c" : t <= 22 ? "#e09a00" : "#d4141c" }
    function minutesOf(hhmm) { var p = (hhmm || "").split(":"); return p.length < 2 ? -1 : parseInt(p[0]) * 60 + parseInt(p[1]) }
    function dayOfYear(d) { return Math.floor((d - new Date(d.getFullYear(), 0, 0)) / 86400000) }
    function moonAge(d) { return ((d.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000 % 29.530588853 + 29.530588853) % 29.530588853 }
    function moonName(a) {
        return a < 1.85 ? "NEW MOON" : a < 5.54 ? "WAXING CRESCENT" : a < 9.23 ? "FIRST QUARTER" : a < 12.92 ? "WAXING GIBBOUS"
             : a < 16.61 ? "FULL MOON" : a < 20.3 ? "WANING GIBBOUS" : a < 23.99 ? "LAST QUARTER" : a < 27.68 ? "WANING CRESCENT" : "NEW MOON"
    }
    readonly property var apps: [
        { n: "01", label: "Notes",      page: "notes" },
        { n: "02", label: "News",       page: "news" },
        { n: "03", label: "Weather",    page: "weather" },
        { n: "04", label: "Calendar",   page: "calendar" },
        { n: "05", label: "Timer",      page: "timer" },
        { n: "06", label: "Sudoku",     page: "sudoku" },
        { n: "07", label: "Calculator", page: "calc" },
        { n: "08", label: "System",     page: "system" },
        { n: "09", label: "All apps",   page: "apps" } ]
    readonly property var appTabs: [
        ["Apps", [
            ["Everyday", [["Notes", "notes"], ["Notebooks", "app:Notebooks"], ["Chat (AI)", "app:Chat"], ["Shopping", "app:Shopping"], ["Habits", "app:Habits"], ["Tally", "app:Tally"], ["Calculator", "calc"], ["Sensors", "app:Sensors"], ["Converter", "app:Converter"], ["Tip & Split", "app:TipSplit"], ["Currency", "app:Currency"], ["Graph", "app:Graph"], ["Flashcards", "app:Flashcards"], ["Typing", "app:TypingTrainer"]]],
            ["Time", [["Calendar", "calendar"], ["Timer", "timer"], ["Stopwatch", "app:Stopwatch"], ["Pomodoro", "app:Pomodoro"], ["World Clock", "app:WorldClock"], ["Countdowns", "app:Countdowns"], ["Desk Clock", "app:DeskClock"], ["Chess Clock", "app:ChessClock"]]],
            ["Calm", [["Journal", "app:Journal"], ["Breathe", "app:Breathe"], ["Quotes", "app:Quotes"], ["Dice & Coin", "app:Dice"], ["Oracle Ball", "app:OracleBall"], ["Settings", "app:Settings"], ["System", "system"], ["Sleep", "sleep"]]] ]],
        ["Know", [
            ["Live", [["News", "news"], ["Weather", "weather"], ["Air Quality", "app:AirQuality"]].concat(sys.config.nl112 ? [["112 Nearby", "p2000"]] : []).concat([["Markets", "app:Markets"], ["Earth Live", "app:EarthLive"], ["Launches", "app:SpaceLaunches"], ["Hacker News", "app:HackerNews"]])],
            ["Read & learn", [["Books", "app:Books"], ["Ask Wiki", "app:AskWiki"], ["Random Article", "app:RandomArticle"], ["On This Day", "app:OnThisDay"], ["Countries", "app:Countries"], ["History", "app:HistoryTimeline"], ["Inventions", "app:Inventions"], ["Dinosaurs", "app:Dinosaurs"], ["Solar System", "app:SolarSystem"], ["Night Sky", "app:NightSky"], ["Sun & Moon", "app:SunMoon"], ["Periodic Table", "app:PeriodicTable"], ["Math", "app:MathCheatSheet"]]],
            ["Survival", [["Survival Guide", "app:SurvivalGuide"], ["First Aid", "app:FirstAid"], ["Wild Edibles", "app:WildEdibles"], ["Field Nav", "app:FieldNav"], ["Knots", "app:KnotBook"], ["Morse Code", "app:MorseTrainer"]]] ]],
        ["Games", [
            ["Board", [["Chess", "app:ChessGame"], ["Draughts", "app:Draughts"], ["Checkers", "app:Checkers"], ["Backgammon", "app:BackgammonGame"], ["Go 9×9", "app:GoNine"], ["Mill", "app:Mill"], ["Mancala", "app:Mancala"], ["Reversi", "app:Reversi"], ["Hex", "app:HexConnect"], ["Walls", "app:Walls"], ["Breakthrough", "app:Breakthrough"], ["Konane", "app:Konane"], ["Four in a Row", "app:FourRow"], ["Gomoku", "app:Gomoku"], ["Fox & Geese", "app:FoxGeese"], ["Nim", "app:Nim"], ["Dots & Boxes", "app:DotsBoxes"], ["Sea Battle", "app:SeaBattle"], ["Noughts 3D", "app:Noughts3D"], ["Ult. Noughts", "app:UltimateNoughts"], ["Noughts", "app:Noughts"]]],
            ["Action & fun", [["Doom", "app:Doom"], ["Adventure", "app:Adventure"], ["Story Time", "app:StoryTime"], ["Snake", "app:Snake"], ["Colour Echo", "app:ColourEcho"], ["Life", "app:Life"], ["Cell Rules", "app:CellRules"], ["Fractals", "app:Fractals"], ["Gear Draw", "app:GearDraw"], ["Pixel Art", "app:PixelArt"]]] ]],
        ["Cards", [
            ["Card games", [["Hearts", "app:Hearts"], ["Crazy Eights", "app:CrazyEights"], ["Gin Rummy", "app:GinRummy"]]],
            ["Solitaire", [["Klondike", "app:Solitaire"], ["Spider", "app:Spider"], ["FreeCell", "app:FreeCell"], ["Yukon", "app:Yukon"], ["Forty Thieves", "app:FortyThieves"], ["Canfield", "app:Canfield"], ["Baker's Dozen", "app:BakersDozen"], ["Pyramid", "app:Pyramid"], ["Golf", "app:GolfSolitaire"], ["TriPeaks", "app:TriPeaks"], ["Accordion", "app:Accordion"], ["Clock", "app:ClockSolitaire"]]],
            ["Casino & dice", [["Blackjack", "app:Blackjack"], ["Hold'em", "app:Holdem"], ["Video Poker", "app:VideoPoker"], ["Roulette", "app:Roulette"], ["Craps", "app:Craps"], ["Keno", "app:Keno"], ["Chuck-a-Luck", "app:ChuckALuck"], ["Liar's Dice", "app:LiarsDice"], ["Yacht", "app:Yacht"], ["Farkle", "app:Farkle"], ["Pig", "app:Pig"]]] ]],
        ["Puzzles", [
            ["Number & grid", [["Sudoku", "sudoku"], ["Killer Sudoku", "app:KillerSudoku"], ["Kakuro", "app:KakuroGame"], ["Calcudoku", "app:Calcudoku"], ["Futoshiki", "app:Futoshiki"], ["Skyscrapers", "app:Skyscrapers"], ["Nonograms", "app:Nonogram"], ["Binary", "app:Binary"], ["Hitori", "app:Hitori"], ["Star Battle", "app:StarBattle"], ["Tents", "app:Tents"], ["Light Up", "app:LightUp"], ["Bridges", "app:Bridges"], ["Mines", "app:Mines"]]],
            ["Spatial & colour", [["Box Pusher", "app:BoxPusher"], ["Traffic Jam", "app:TrafficJam"], ["Pipes", "app:PipeFlow"], ["Water Sort", "app:WaterSort"], ["Maze", "app:MazeWalk"], ["Lights Out", "app:LightsOut"], ["2048", "app:Merge2048"], ["Colour Clear", "app:ColourClear"], ["Flood Fill", "app:FloodFill"], ["Knight's Tour", "app:KnightsTour"], ["Eight Queens", "app:EightQueens"], ["Hanoi", "app:Hanoi"], ["Slide Puzzle", "app:SlidePuzzle"], ["Peg Solitaire", "app:PegSolitaire"], ["Mahjong", "app:Mahjong"], ["Code Breaker", "app:CodeBreaker"], ["Memory", "app:Memory"]]] ]],
        ["Words", [
            ["Word games", [["Five Letters", "app:FiveLetters"], ["Word Hive", "app:WordHive"], ["Word Grid", "app:WordGrid"], ["Word Ladder", "app:WordLadder"], ["Jumble", "app:Jumble"], ["Cryptogram", "app:Cryptogram"], ["Word Chain", "app:WordChain"], ["Ghost", "app:Ghost"], ["Word Search", "app:WordSearch"], ["Hangman", "app:Hangman"]]],
            ["Quiz", [["Trivia", "app:Trivia"]]] ]] ]
    property int appsTab: startPage.indexOf("apps#") === 0 ? parseInt(startPage.split("#")[1]) || 0 : 0
    Component {
        id: appFilePage
        Loader {
            source: Qt.resolvedUrl(root.page.slice(4).split("#")[0] + ".qml")
            onStatusChanged: if (status === Loader.Error) console.log("[rmshell] app failed: " + root.page)
        }
    }
    Component {
        id: appsPage
        Item {
            Header { id: aph; title: root.appsTab === 0 ? "All apps" : root.appTabs[root.appsTab][0] }
            Row {
                id: apTabs; anchors.top: aph.bottom; anchors.topMargin: 4; spacing: 6
                Repeater { model: root.appTabs
                    Rectangle { width: 128; height: 76; radius: 14; color: root.appsTab === index ? "black" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 26; color: root.appsTab === index ? "white" : "black" }
                        MouseArea { anchors.fill: parent; onClicked: root.appsTab = index } } } }
            Column {
                anchors.top: apTabs.bottom; anchors.topMargin: 20; spacing: 14
                Repeater {
                    model: root.appTabs[root.appsTab][1].map(function (sec) { return [sec[0], sec[1].filter(function (a) { return !root.appHidden(a[1]) })] })
                                                      .filter(function (sec) { return sec[1].length > 0 })
                    Column {
                        spacing: 6
                        Row {
                            spacing: 14
                            Rectangle { width: 14; height: 14; radius: 7; color: [root.accent, root.blue, root.green, root.amber][(index + root.appsTab) % 4]; anchors.verticalCenter: parent.verticalCenter }
                            Caps { text: modelData[0].toUpperCase() }
                        }
                        Grid {
                            columns: 4; columnSpacing: 12; rowSpacing: 0
                            Repeater {
                                model: modelData[1]
                                Item {
                                    width: (858 - 36) / 4; height: 84
                                    Rectangle { width: parent.width; height: 2; color: "black" }
                                    Text { anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 4; width: parent.width - 10; elide: Text.ElideRight
                                           text: modelData[0]; font.family: root.serif; font.pixelSize: 36; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 28 }
                                    MouseArea { anchors.fill: parent
                                                onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: homePage
        Item {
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
                        text: root.caps(Qt.formatDate(root.now, "dddd")) + "   " + root.caps(root.fullDate(root.now))
                        font.family: root.sans; font.pixelSize: 21; font.weight: Font.Bold; font.letterSpacing: 5; color: "#bbb"
                    }
                    Text {
                        id: bigTime
                        anchors.top: dateLine.bottom; anchors.topMargin: -26; x: -10
                        text: root.clock(root.now)
                        font.family: root.serif; font.pixelSize: root.compactMast ? 150 : 268; font.weight: Font.DemiBold; color: "white"
                    }
                    Column {                                   // first run: no location yet
                        anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.topMargin: root.compactMast ? 20 : 60; spacing: 6
                        visible: root.showWeather && (!sys.config.location || (sys.config.location.lat === 0 && sys.config.location.lon === 0))
                        Text { anchors.right: parent.right; text: "Set your"; font.family: root.serif; font.pixelSize: 40; color: "white" }
                        Text { anchors.right: parent.right; text: "location →"; font.family: root.serif; font.pixelSize: 40; color: "white" }
                        Text { anchors.right: parent.right; text: "FOR WEATHER"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#999" }
                    }
                    MouseArea {
                        visible: root.showWeather && (!sys.config.location || (sys.config.location.lat === 0 && sys.config.location.lon === 0))
                        anchors.right: parent.right; y: dateLine.height + 40; width: 260; height: 200; onClicked: root.go("app:Settings")
                    }
                    Column {                                   // weather
                        anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.topMargin: root.compactMast ? 14 : 34
                        spacing: root.compactMast ? 2 : 4
                        visible: root.showWeather && live.weather.temp !== undefined
                        Text { anchors.right: parent.right; text: root.temp(live.weather.temp); font.family: root.serif; font.pixelSize: root.compactMast ? 72 : 112; font.weight: Font.DemiBold; color: "white"; height: root.compactMast ? 72 : 112 }
                        Text { anchors.right: parent.right; text: live.weather.text || ""; font.family: root.serif; font.pixelSize: root.compactMast ? 28 : 34; color: "white" }
                        Text { anchors.right: parent.right; text: "H " + root.temp(live.weather.high) + "   L " + root.temp(live.weather.low)
                               font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2; color: "#bbb" }
                        Text { anchors.right: parent.right; text: "↑ " + root.hm(live.weather.sunrise) + "   ↓ " + root.hm(live.weather.sunset)
                               visible: root.showSun
                               font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2; color: "#bbb" }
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
                                   text: modelData; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 1; color: "#888" }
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
                        Text { text: root.moonName(moon.age); anchors.verticalCenter: parent.verticalCenter
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#bbb" }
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
                            Text { text: sys.battery + "%" + (sys.charging ? "  CHARGING" : ""); font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5
                                   color: sys.charging ? root.lightGreen : sys.battery <= 20 ? root.accent : "white" }
                        }
                        Row {                                  // network
                            visible: root.showNetwork; spacing: 14
                            Text { visible: root.showBattery; text: "·"; font.pixelSize: 19; color: "#888" }
                            Text { text: sys.network.indexOf("Wi-Fi 1") === 0 ? "ONLINE" : "OFFLINE"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5
                                   color: sys.network.indexOf("Wi-Fi 1") === 0 ? root.lightGreen : root.accent }
                        }
                        Row {                                  // day of the year
                            visible: root.showDayOfYear; spacing: 14
                            Text { visible: root.showBattery || root.showNetwork; text: "·"; font.pixelSize: 19; color: "#888" }
                            Text { text: "DAY " + root.dayOfYear(root.now) + "  " + Math.round(100 * root.dayOfYear(root.now) / 365) + "%"
                                   font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "white" }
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
                Text { id: lightLabel; anchors.verticalCenter: parent.verticalCenter; text: "LIGHT"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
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
                    Text { anchors.centerIn: parent; text: "OFF"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2; color: sys.light === 0 ? "white" : "black" }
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
                        Text { y: 14; visible: root.tileNumbers; text: "0" + (index + 1); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: "#777" }
                        Text { y: 12; anchors.right: parent.right; visible: root.tileNumbers; text: "→"; font.family: root.sans; font.pixelSize: 24; color: "#777" }
                        Text { y: root.tileNumbers ? 36 : 22; width: parent.width; elide: Text.ElideRight; text: modelData.label; font.family: root.serif; font.pixelSize: 44; font.weight: Font.DemiBold }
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
                        Text { x: 22; y: 14; text: "NEW MODELS"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
                        Text { y: 14; anchors.right: parent.right
                               text: !live.aiUpdated ? "CHECKING" : root.ago(live.aiUpdated) === "now" ? "LIVE" : "CHECKED " + root.caps(root.ago(live.aiUpdated)) + " AGO"
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
                    }
                    Item {                                   // the latest drop, big
                        id: hero
                        anchors.top: modelsHead.bottom; anchors.topMargin: 10
                        width: 858; height: live.ai.length ? 132 : 0
                        visible: live.ai.length > 0
                        property var m: live.ai.length ? live.ai[0] : ({})
                        Text { text: "LATEST DROP  ·  " + root.caps(hero.m.source || "") + "  ·  " + root.caps(root.ago(hero.m.when || ""))
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent }
                        Text { y: 22; width: parent.width; elide: Text.ElideRight; text: hero.m.title || ""
                               font.family: root.serif; font.pixelSize: 84; font.weight: Font.DemiBold }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(hero.m.title, hero.m.source, hero.m.summary || "", hero.m.link || "") }
                    }
                    Column {
                        id: models
                        anchors.top: hero.bottom; anchors.topMargin: 0
                        Repeater {
                            model: live.ai.slice(1, 4)
                            Item {
                                width: 858; height: 60
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc"; visible: index < 2 }
                                Text { id: idx; anchors.verticalCenter: parent.verticalCenter; width: 62
                                       text: "0" + (index + 2); font.family: root.serif; font.pixelSize: 30; color: "#999" }
                                Text { anchors.left: idx.right; anchors.right: meta.left; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                                       elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: 36; font.weight: Font.DemiBold }
                                Column {
                                    id: meta; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.right: parent.right; text: root.caps(modelData.source); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2 }
                                    Text { anchors.right: parent.right; text: root.caps(root.ago(modelData.when)); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: "#888" }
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
                    readonly property var hl: sys.headlines
                    Item {
                        id: hlHead; width: 858; height: 44
                        Rectangle { width: parent.width; height: 3; color: "black" }
                        Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                        Text { x: 22; y: 14; text: "HEADLINES"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
                        Text { y: 14; anchors.right: parent.right; text: sys.newsUpdated ? "UPDATED " + sys.newsUpdated : "WAITING FOR NEWS"
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
                    }
                    Item {
                        id: hlHero; anchors.top: hlHead.bottom; anchors.topMargin: 10; width: 858; height: parent.hl.length ? 150 : 0
                        visible: parent.hl.length > 0
                        property var m: parent.hl.length ? parent.hl[0] : ({})
                        Text { text: root.caps(hlHero.m.feed || "") + (hlHero.m.when ? "  ·  " + root.caps(root.ago(hlHero.m.when)) : "")
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent }
                        Text { y: 26; width: parent.width; height: 116; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                               text: hlHero.m.title || ""; font.family: root.serif; font.pixelSize: 50; font.weight: Font.DemiBold; lineHeight: 0.95 }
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
                                       elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: 34; font.weight: Font.DemiBold }
                                Text { id: hm; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.caps(modelData.feed || "")
                                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: "#888" }
                                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                            }
                        }
                        Serif { visible: parent.parent.hl.length === 0; width: 858; font.pixelSize: 30; color: "#777"; topPadding: 20
                                text: "No headlines yet. They arrive with the next news refresh (hourly, or right after Wi-Fi connects)." ; wrapMode: Text.WordWrap }
                    }
                }
            }
            Component {                              // 7-day forecast strip
                id: forecastPanel
                Item {
                    width: 858; height: 340
                    readonly property var days: (live.weather.daily || []).slice(0, 7)
                    Rectangle { width: parent.width; height: 3; color: "black" }
                    Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.blue }
                    Text { x: 22; y: 14; text: "THIS WEEK"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
                    Text { y: 14; anchors.right: parent.right; text: root.caps(sys.config.location.name || "set location in settings")
                           font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
                    Row {
                        y: 60
                        Repeater {
                            model: parent.parent.days
                            Item {
                                width: 858 / 7; height: 270
                                readonly property date d: new Date(modelData.date + "T12:00:00")
                                Rectangle { visible: index > 0; width: 1; height: parent.height; color: "#ddd" }
                                Text { y: 6; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? "TODAY" : root.caps(Qt.formatDate(d, "ddd"))
                                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: index === 0 ? root.accent : "black" }
                                Text { y: 40; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high)
                                       font.family: root.serif; font.pixelSize: 56; font.weight: Font.DemiBold; color: root.tempColor(modelData.high) }
                                Text { y: 110; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low)
                                       font.family: root.serif; font.pixelSize: 34; color: "#777" }
                                Text { y: 160; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2
                                       text: modelData.text; font.family: root.serif; font.pixelSize: 22; color: "#444" }
                                Text { y: 230; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"
                                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; color: modelData.rain >= 50 ? root.blue : "#999" }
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
                        Text { x: 22; y: 14; text: "NOTEBOOKS"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4; color: nbp.dark ? "white" : "black" }
                        Text { y: 14; anchors.right: parent.right; text: "OPEN ALL ›"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: nbp.dark ? "#999" : "#777" }
                        MouseArea { anchors.fill: parent; onClicked: sys.openNotebooks() }
                    }
                    Row {
                        anchors.top: nbHead.bottom; anchors.topMargin: 10; spacing: 14
                        Repeater {
                            model: nbp.docs
                            Item {
                                width: 204; height: 330
                                Rectangle { width: 204; height: 250; color: nbp.dark ? "#222" : "#f1f1ee"; border.width: 1; border.color: nbp.dark ? "#666" : "#bbb"
                                    Image { anchors.fill: parent; anchors.margins: 2; fillMode: Image.PreserveAspectFit; asynchronous: false
                                            source: modelData.thumb ? "file://" + modelData.thumb : "" }
                                    Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(modelData.type || "notes"); font.family: root.sans
                                           font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#888" }
                                }
                                Text { y: 256; width: 204; height: 48; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.9
                                       text: modelData.name; font.family: root.serif; font.pixelSize: 24; font.weight: Font.DemiBold; color: nbp.dark ? "white" : "black" }
                                Text { y: 306; text: modelData.pages + (modelData.pages === 1 ? " PAGE" : " PAGES"); font.family: root.sans; font.pixelSize: 18
                                       font.weight: Font.Bold; font.letterSpacing: 2; color: "#888" }
                                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
                            }
                        }
                    }
                    Serif { visible: nbp.docs.length === 0; y: 70; width: 858; font.pixelSize: 30; color: "#777"; wrapMode: Text.WordWrap
                            text: "No notebooks yet. Tap the heading to open the reMarkable app." }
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
                        Text { id: p112; text: "112"; font.family: root.serif; font.pixelSize: 64; font.weight: Font.DemiBold; color: root.accent }
                        Text { anchors.left: p112.right; anchors.leftMargin: 18; anchors.baseline: p112.baseline
                               text: "NEARBY"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 5; color: "white" }
                        Text { anchors.right: parent.right; anchors.baseline: p112.baseline
                               text: root.caps(live.p2000Status); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                        Item {
                            anchors.top: p112.bottom; anchors.topMargin: 14; anchors.bottom: parent.bottom
                            width: parent.width; clip: true
                            Column {
                                visible: live.p2000.length === 0
                                spacing: 6
                                Text { text: "All quiet."; font.family: root.serif; font.pixelSize: 54; color: "white" }
                                Text { width: 858; wrapMode: Text.WordWrap; color: "#aaa"; font.family: root.sans; font.pixelSize: 22
                                       text: "No emergency calls with a street address near home in the last 7 days." }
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
                        readonly property int habitsDone: { var t = tick, n = 0, k = Qt.formatDate(root.now, "yyyy-MM-dd"); try { var o = JSON.parse(sys.readData("habits") || "{}"); for (var x in o) if (x.indexOf(k) === 0) n++ } catch (e) {} return n }
                        readonly property var q: QD.QUOTES[QD.qotd(root.now)]
                        Text { id: tdh; text: "Today"; font.family: root.serif; font.pixelSize: 64; font.weight: Font.DemiBold; color: "white" }
                        Text { anchors.right: parent.right; anchors.baseline: tdh.baseline; text: root.caps(root.longDate(root.now))
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                        Column {
                            anchors.top: tdh.bottom; anchors.topMargin: 16; width: 858; spacing: 14
                            Row { spacing: 18; visible: root.setting("home.todayHoliday", true) && !!parent.parent.nextHol
                                Text { width: 150; text: "HOLIDAY"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent; topPadding: 8 }
                                Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: 34
                                       text: parent.parent.parent.nextHol ? parent.parent.parent.nextHol[1] + "  ·  " + parent.parent.parent.nextHol[2] : "" } }
                            Row { spacing: 18; visible: root.setting("home.todayShopping", true)
                                Text { width: 150; text: "SHOPPING"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.lightGreen; topPadding: 8 }
                                Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: 34
                                       text: parent.parent.parent.shop.length ? parent.parent.parent.shop.length + " to buy: " + parent.parent.parent.shop.join(", ") : "Nothing on the list" } }
                            Row { spacing: 18; visible: root.setting("home.todayHabits", true)
                                Text { width: 150; text: "HABITS"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.amber; topPadding: 8 }
                                Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: 34
                                       text: parent.parent.parent.habitsDone + " done today" } }
                            Rectangle { width: 858; height: 1; color: "#444"; visible: root.setting("home.todayQuote", true) }
                            Text { visible: root.setting("home.todayQuote", true); width: 858; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; color: "white"
                                   font.family: root.serif; font.pixelSize: 36; font.italic: true; text: "“" + parent.parent.q[0] + "”" }
                            Text { visible: root.setting("home.todayQuote", true); text: root.caps(parent.parent.q[1]); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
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
    }

    // ── reader: summary first, then the full article when it arrives ────────
    property var reader: ({ title: "", source: "", summary: "", link: "" })
    property string readerBack: "home"
    function openReader(title, source, summary, link) {
        reader = { title: title, source: source, summary: summary, link: link }
        readerBack = page === "reader" ? "home" : page
        go("reader")
    }
    Component {
        id: readerPage
        Item {
            id: rp
            property string body: root.reader.summary
            property string state2: root.reader.link ? "loading" : "summary"
            property int pageNo: 0
            readonly property int lineH: 46
            // whole lines per page, measured as on page 1 (which has the title above it) so every page has the same size
            property real top0: 0
            readonly property int pageH: Math.max(lineH, Math.floor((rp.height - rnav.height - 20 - top0) / lineH) * lineH)
            Connections { target: bodyArea; function onYChanged() { if (rp.pageNo === 0) rp.top0 = bodyArea.y } }
            readonly property int pages: Math.max(1, Math.ceil(bodyText.contentHeight / Math.max(1, pageH)))
            Component.onCompleted: {
                // "reader#demo" (README screenshots): open the top headline and summarise it with the local AI
                if (startPage === "reader#demo" && !root.reader.link && sys.headlines.length) {
                    var h = sys.headlines[0]; root.reader = { title: h.title, source: h.feed, summary: h.summary || "", link: h.link || "" }
                    demoSum.start()
                }
                if (root.reader.link) live.fetchArticle(root.reader.link)
            }
            Timer { id: demoSum; interval: 8000; onTriggered: rp.summarise() }
            property string aiSum: ""
            property bool aiBusy: false
            function summarise() {
                if (aiBusy) { llm.stop(); aiBusy = false; return }
                aiSum = ""; aiBusy = true
                var sample = (" " + rp.body.slice(0, 1500) + " ").toLowerCase(), nl = 0, en = 0
                ;[" de ", " het ", " een ", " van ", " en ", " niet ", " zijn "].forEach(function(w) { nl += sample.split(w).length - 1 })
                ;[" the ", " and ", " of ", " to ", " is ", " was ", " that "].forEach(function(w) { en += sample.split(w).length - 1 })
                var prompt = nl > en ? "Je vat nieuwsartikelen samen in 2 of 3 korte, eenvoudige zinnen in het Nederlands. Geen inleiding."
                                     : "You summarise news articles in 2 or 3 short, plain English sentences. No preamble."
                llm.ask([{ role: "system", content: prompt },
                         { role: "user", content: root.reader.title + "\n\n" + rp.body.slice(0, 2400) }], 160, 0.3)
            }
            Connections {
                target: llm
                function onToken(t) { if (rp.aiBusy) rp.aiSum += t }
                function onFinished(t) { rp.aiBusy = false }
                function onFailed(e) { if (rp.aiBusy) { rp.aiSum = "AI unavailable: " + e; rp.aiBusy = false } }
            }
            Connections {
                target: live
                function onArticleReady(url, text, ok) {
                    if (url !== root.reader.link) return
                    if (ok) { rp.body = text; rp.state2 = "full"; rp.pageNo = 0 }
                    else rp.state2 = "failed"
                }
            }
            Item {
                id: rh; width: parent.width; height: 120
                Button { id: rback; label: "‹ Back"; width: 220; anchors.verticalCenter: parent.verticalCenter; onClicked: root.go(root.readerBack) }
                Text { anchors.left: rback.right; anchors.leftMargin: 30; anchors.verticalCenter: parent.verticalCenter
                       text: root.reader.source.toUpperCase(); font.family: root.sans; font.pixelSize: 24; font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
                Button { visible: llm.available && rp.state2 !== "loading"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 230
                         label: rp.aiBusy ? "Stop" : "AI summary"; onClicked: { rp.pageNo = 0; rp.summarise() } }
            }
            Text {
                id: rtitle; anchors.top: rh.bottom; anchors.topMargin: 16; width: parent.width
                visible: rp.pageNo === 0; height: visible ? implicitHeight : 0
                wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight
                text: root.reader.title; font.family: root.serif; font.pixelSize: 50; font.weight: Font.DemiBold
            }
            Text {
                id: rstatus; anchors.top: rtitle.bottom; anchors.topMargin: 10; width: parent.width
                visible: rp.pageNo === 0 && rp.state2 !== "full" && rp.state2 !== "summary"; height: visible ? 32 : 0
                text: rp.state2 === "loading" ? "Loading the full article…" : "Couldn't load the full article; showing the summary."
                font.family: root.sans; font.pixelSize: 24; color: "#555"
            }
            Rectangle {
                id: aiBox; anchors.top: rstatus.bottom; anchors.topMargin: 16; width: parent.width
                visible: rp.pageNo === 0 && (rp.aiBusy || rp.aiSum !== ""); height: visible ? aiText.height + 40 : 0
                color: "#eef3fb"; radius: 14; border.width: 3; border.color: root.blue
                Text { id: aiText; x: 20; y: 20; width: parent.width - 40; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: 31
                       text: rp.aiSum || (llm.status === "loading" ? "Waking up the AI…" : "Reading the article…"); color: rp.aiSum ? "black" : "#555" }
                Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: "AI · MAY BE WRONG"
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: root.blue }
            }
            Item {
                id: bodyArea; clip: true
                anchors.top: aiBox.bottom; anchors.topMargin: 24; anchors.bottom: rnav.top; anchors.bottomMargin: 20
                width: parent.width
                Item {
                    width: parent.width; height: rp.pageH; clip: true
                    Text {
                        id: bodyText; width: parent.width; y: -rp.pageNo * rp.pageH
                        wrapMode: Text.WordWrap; text: rp.body
                        font.family: root.serif; font.pixelSize: 31
                        lineHeightMode: Text.FixedHeight; lineHeight: rp.lineH
                    }
                }
            }
            Row {
                id: rnav; anchors.bottom: parent.bottom; spacing: 22
                Button { label: "‹ Prev"; width: 260; onClicked: rp.pageNo = Math.max(0, rp.pageNo - 1) }
                Text { text: (rp.pageNo + 1) + " / " + rp.pages; font.family: root.sans; font.pixelSize: 32; width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
                Button { label: "Next ›"; width: 260; onClicked: rp.pageNo = Math.min(rp.pages - 1, rp.pageNo + 1) }
            }
        }
    }

    // ── all nearby P2000 alerts ─────────────────────────────────────────────
    Component {
        id: p2000Page
        Item {
            id: pp
            property int pageNo: 0
            readonly property int perPage: 9
            readonly property int pages: Math.max(1, Math.ceil(live.p2000.length / perPage))
            Header { id: ph; title: "112 Nearby" }
            Text { id: pst; anchors.top: ph.bottom; anchors.topMargin: 6; text: live.p2000Status; font.family: root.sans; font.pixelSize: 24; color: "#555" }
            Column {
                anchors.top: pst.bottom; anchors.topMargin: 24; spacing: 22
                Text { visible: live.p2000.length === 0; text: "No alerts within range yet."; font.family: root.sans; font.pixelSize: 30 }
                Repeater {
                    model: live.p2000.slice(pp.pageNo * pp.perPage, (pp.pageNo + 1) * pp.perPage)
                    P2000Row { alert: modelData; lines: 3 }
                }
            }
            Row {
                anchors.bottom: parent.bottom; spacing: 22
                Button { label: "‹ Prev"; width: 260; onClicked: pp.pageNo = Math.max(0, pp.pageNo - 1) }
                Text { text: (pp.pageNo + 1) + " / " + pp.pages; font.family: root.sans; font.pixelSize: 32; width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
                Button { label: "Next ›"; width: 260; onClicked: pp.pageNo = Math.min(pp.pages - 1, pp.pageNo + 1) }
            }
        }
    }

    // ── news ────────────────────────────────────────────────────────────────
    Component {
        id: newsPage
        Item {
            id: np
            property int pageNo: 0
            readonly property int perPage: 5
            readonly property int pages: Math.max(1, Math.ceil(sys.headlines.length / perPage))
            Header { id: hdr; title: "News" }
            Column {
                anchors.top: hdr.bottom; anchors.topMargin: 20
                width: parent.width; spacing: 26
                Text {
                    visible: sys.headlines.length === 0
                    text: "No headlines yet. Connect to Wi-Fi and tap Refresh."
                    font.family: root.sans; font.pixelSize: 32; width: parent.width; wrapMode: Text.WordWrap
                }
                Repeater {
                    model: sys.headlines.slice(np.pageNo * np.perPage, (np.pageNo + 1) * np.perPage)
                    Item {
                        width: 858; height: nc.height
                        Column {
                        id: nc; width: 858; spacing: 4
                        Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                        Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                               text: modelData.title; font.family: root.serif; font.pixelSize: 40; font.weight: Font.DemiBold }
                        Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                               text: modelData.summary || ""; visible: text !== "" && text !== modelData.title
                               font.family: root.sans; font.pixelSize: 24; color: "#333" }
                    }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                    }
                }
            }
            Row {
                anchors.bottom: parent.bottom; spacing: 22
                Button { label: "‹ Prev"; width: 230; onClicked: np.pageNo = Math.max(0, np.pageNo - 1) }
                Text { text: (np.pageNo + 1) + " / " + np.pages; font.family: root.sans; font.pixelSize: 32; width: 150; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
                Button { label: "Next ›"; width: 230; onClicked: np.pageNo = Math.min(np.pages - 1, np.pageNo + 1) }
                Button { label: "Refresh"; width: 182; size: 28; onClicked: { sys.refreshNews(); reload.restart() } }
            }
            Timer { id: reload; interval: 25000; onTriggered: { sys.refresh(); np.pageNo = 0 } }
        }
    }

    // ── notes library ───────────────────────────────────────────────────────
    property string noteId: startPage.split(":")[1] || ""
    function openNote(id) { noteId = id; go("editor") }
    Component {
        id: notesPage
        Item {
            id: lib
            property var items: notes.list()
            property int pageNo: 0
            property string confirmDelete: ""
            readonly property int perPage: 6
            readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
            Header { id: nh; title: "Notes" }
            Row {
                id: newRow
                anchors.top: nh.bottom; anchors.topMargin: 18; spacing: 16
                Text { text: "New"; font.family: root.sans; font.pixelSize: 30; font.weight: Font.DemiBold; width: 86; anchors.verticalCenter: parent.verticalCenter }
                Repeater {
                    model: [["Blank", "blank"], ["Lined", "lined"], ["Grid", "grid"], ["Dots", "dots"]]
                    Button { width: 168; height: 86; size: 30; filled: true; label: modelData[0]
                             onClicked: root.openNote(notes.create(modelData[1])) }
                }
            }
            Text {
                anchors.top: newRow.bottom; anchors.topMargin: 60; width: parent.width
                visible: lib.items.length === 0; wrapMode: Text.WordWrap
                text: "No notes yet. Pick a paper above and start writing with the pen."
                font.family: root.serif; font.pixelSize: 40; color: "#444"
            }
            Grid {
                anchors.top: newRow.bottom; anchors.topMargin: 30
                columns: 3; spacing: 21
                Repeater {
                    model: lib.items.slice(lib.pageNo * lib.perPage, (lib.pageNo + 1) * lib.perPage)
                    Rectangle {
                        width: 272; height: 560; radius: 14
                        border.color: "black"; border.width: 3
                        Rectangle {
                            id: paper
                            x: 14; y: 14; width: 244; height: 434
                            border.color: "#999"; border.width: 1
                            Image {
                                anchors.fill: parent; anchors.margins: 1
                                source: modelData.thumb; cache: false
                                fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop
                                visible: modelData.thumb !== ""
                            }
                        }
                        Column {
                            anchors.top: paper.bottom; anchors.topMargin: 12; x: 16; spacing: 2
                            Text { text: modelData.title; font.family: root.serif; font.pixelSize: 30; font.weight: Font.DemiBold; width: 240; elide: Text.ElideRight }
                            Text { text: modelData.pages + (modelData.pages === 1 ? " page" : " pages") + " · " + root.ago(modelData.modified)
                                   font.family: root.sans; font.pixelSize: 20; color: "#555" }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.openNote(modelData.id)
                            onPressAndHold: lib.confirmDelete = modelData.id
                        }
                        Rectangle {                         // long-press: delete?
                            anchors.fill: parent; radius: 14; color: "white"
                            border.color: "black"; border.width: 3
                            visible: lib.confirmDelete === modelData.id
                            Column {
                                anchors.centerIn: parent; spacing: 20
                                Text { text: "Delete this note?"; font.family: root.serif; font.pixelSize: 34; anchors.horizontalCenter: parent.horizontalCenter }
                                Button { width: 220; filled: true; label: "Delete"; anchors.horizontalCenter: parent.horizontalCenter
                                         onClicked: { notes.remove(modelData.id); lib.confirmDelete = ""; lib.items = notes.list() } }
                                Button { width: 220; label: "Keep"; anchors.horizontalCenter: parent.horizontalCenter; onClicked: lib.confirmDelete = "" }
                            }
                        }
                    }
                }
            }
            Row {
                anchors.bottom: parent.bottom; spacing: 22
                visible: lib.pages > 1
                Button { label: "‹ Prev"; width: 260; onClicked: lib.pageNo = Math.max(0, lib.pageNo - 1) }
                Text { text: (lib.pageNo + 1) + " / " + lib.pages; font.family: root.sans; font.pixelSize: 32; width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
                Button { label: "Next ›"; width: 260; onClicked: lib.pageNo = Math.min(lib.pages - 1, lib.pageNo + 1) }
            }
            Text {
                anchors.bottom: parent.bottom; anchors.bottomMargin: lib.pages > 1 ? 110 : 0
                text: "Hold a note to delete it"; font.family: root.sans; font.pixelSize: 22; color: "#777"
                visible: lib.items.length > 0
            }
        }
    }

    // ── editor ──────────────────────────────────────────────────────────────
    component Tool: Rectangle {
        id: tl
        property string label
        property bool active: false
        property bool enabled2: true
        signal clicked
        height: 84; radius: 10
        color: active ? "black" : "white"
        border.color: enabled2 ? "black" : "#bbb"; border.width: 2
        Text { anchors.centerIn: parent; text: tl.label; font.family: root.sans; font.pixelSize: tl.label.length > 5 ? 22 : 25; font.weight: Font.DemiBold
               color: tl.active ? "white" : (tl.enabled2 ? "black" : "#aaa") }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); if (tl.enabled2) tl.clicked() } }
    }
    Component {
        id: editorPage
        Item {
            Row {
                id: bar
                x: 3; y: 6; spacing: 3
                Tool { width: 100; label: "‹ Notes"; onClicked: { canvas.close(); root.go("notes") } }
                Tool { width: 84; label: "Pen"; active: canvas.tool === "pen"; onClicked: canvas.tool = "pen" }
                Tool { width: 100; label: "Eraser"; active: canvas.tool === "eraser"; onClicked: canvas.tool = "eraser" }
                Tool { width: 92; label: ["Fine", "Medium", "Bold"][canvas.size]; onClicked: canvas.size = (canvas.size + 1) % 3 }
                Tool { width: 90; label: "Undo"; enabled2: canvas.canUndo; onClicked: canvas.undo() }
                Tool { width: 90; label: "Redo"; enabled2: canvas.canRedo; onClicked: canvas.redo() }
                Tool { width: 56; label: "‹"; enabled2: canvas.page > 0; onClicked: canvas.gotoPage(canvas.page - 1) }
                Item {
                    width: 76; height: 84
                    Text { anchors.centerIn: parent; text: (canvas.page + 1) + "/" + canvas.pageCount; font.family: root.sans; font.pixelSize: 26; font.weight: Font.DemiBold }
                }
                Tool { width: 56; label: "›"; enabled2: canvas.page < canvas.pageCount - 1; onClicked: canvas.gotoPage(canvas.page + 1) }
                Tool { width: 56; label: "+"; onClicked: canvas.addPage() }
                Tool { id: sendBtn; width: 88; label: sendMsg !== "" ? sendMsg : "Send"; property string sendMsg: ""
                       onClicked: { var e = canvas.sendToLibrary(); sendMsg = e === "" ? "Sent" : "Failed"; sendReset.restart() }
                       Timer { id: sendReset; interval: 3000; onTriggered: sendBtn.sendMsg = "" } }
            }
            Rectangle { id: rule; anchors.top: bar.bottom; anchors.topMargin: 6; width: parent.width; height: 2; color: "black" }
            InkCanvas {
                id: canvas
                anchors.top: rule.bottom; anchors.bottom: parent.bottom; width: parent.width
                Component.onCompleted: Qt.callLater(function() { canvas.open(root.noteId) })
            }
            Item {                                      // pen calibration (first use)
                anchors.fill: canvas
                visible: canvas.calibrationStep >= 0
                Rectangle { anchors.fill: parent; color: "white" }
                Column {
                    anchors.centerIn: parent; spacing: 16; width: 760
                    Text { text: "Set up the pen"; font.family: root.serif; font.pixelSize: 64; font.weight: Font.DemiBold; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                           text: "Tap the centre of the circle with the pen tip (" + (canvas.calibrationStep + 1) + " of 2)."
                           font.family: root.sans; font.pixelSize: 30 }
                }
                Item {
                    property point c: canvas.calibrationTarget(Math.max(0, canvas.calibrationStep))
                    x: c.x - 50; y: c.y - 50; width: 100; height: 100
                    Rectangle { anchors.fill: parent; radius: 50; color: "white"; border.color: "black"; border.width: 4 }
                    Rectangle { anchors.centerIn: parent; width: 100; height: 3; color: "black" }
                    Rectangle { anchors.centerIn: parent; width: 3; height: 100; color: "black" }
                }
            }
        }
    }

    // ── weather ─────────────────────────────────────────────────────────────
    function rainSummary(steps) {
        if (!steps || !steps.length) return "No radar data"
        var first = -1, last = -1
        for (var i = 0; i < steps.length; i++) if (steps[i].mmh >= 0.1) { if (first < 0) first = i; last = i }
        if (first < 0) return "Dry for the next 2 hours"
        if (first === 0) return last === steps.length - 1 ? "Rain for the next 2 hours" : "Raining · dry from " + hm(steps[Math.min(last + 1, steps.length - 1)].time)
        return "Rain from " + hm(steps[first].time)
    }
    Component {
        id: weatherPage
        Item {
            id: wp
            property var w: live.weather
            Header { id: wh; title: "Weather" }
            Row {
                id: nowRow
                anchors.top: wh.bottom; anchors.topMargin: 10; spacing: 30
                Text { text: root.temp(wp.w.temp); font.family: root.serif; font.pixelSize: 170; font.weight: Font.DemiBold; height: 180
                       color: wp.w.temp !== undefined ? root.tempColor(wp.w.temp) : "black" }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Text { text: wp.w.text || ""; font.family: root.serif; font.pixelSize: 48 }
                    Caps { text: "FEELS " + root.temp(wp.w.feels) + "   WIND " + root.caps(root.speed(wp.w.wind)); color: "#555" }
                    Caps { text: "H " + root.temp(wp.w.high) + "   L " + root.temp(wp.w.low) + "   ↑ " + root.hm(wp.w.sunrise) + "   ↓ " + root.hm(wp.w.sunset); color: "#555" }
                }
            }
            Item {
                id: rainBox
                anchors.top: nowRow.bottom; anchors.topMargin: (wp.w.rain2h || []).length ? 24 : 0; width: 858; height: (wp.w.rain2h || []).length ? 230 : 0
                visible: (wp.w.rain2h || []).length > 0
                Rectangle { width: parent.width; height: 3; color: "black" }
                Caps { y: 14; text: "RAIN · NEXT 2 HOURS" }
                Text { y: 10; anchors.right: parent.right; text: root.rainSummary(wp.w.rain2h); font.family: root.serif; font.pixelSize: 28; color: root.accent }
                Row {
                    y: 56; height: 130; spacing: 4
                    Repeater {
                        model: wp.w.rain2h || []
                        Item {
                            width: (858 - 4 * 23) / 24; height: 130
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width
                                        height: Math.max(2, 130 * Math.min(1, Math.sqrt(modelData.mmh / 8))); color: modelData.mmh >= 2 ? root.blue : modelData.mmh >= 0.1 ? "#6fa3e0" : "#ccc" }
                        }
                    }
                }
                Repeater {
                    model: (wp.w.rain2h || []).length ? [0, 6, 12, 18, 23] : []
                    Caps { y: 196; x: index === 4 ? 858 - width : index * 858 / 4 - (index ? width / 2 : 0)
                           text: root.hm(wp.w.rain2h[modelData].time); font.pixelSize: 18; color: "#777" }
                }
            }
            Item {
                id: hours
                anchors.top: rainBox.bottom; anchors.topMargin: 18; width: 858; height: 250
                Rectangle { width: parent.width; height: 3; color: "black" }
                Caps { y: 14; text: "NEXT 12 HOURS" }
                Row {
                    y: 56
                    Repeater {
                        model: wp.w.hourly || []
                        Column {
                            width: 858 / 12; spacing: 6
                            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.hourLabel(modelData.hour); font.pixelSize: 18; color: "#777" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.temp); font.family: root.serif; font.pixelSize: 36; font.weight: Font.DemiBold }
                            Item {
                                width: parent.width; height: 70
                                Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 22
                                            height: Math.max(2, 70 * modelData.rain / 100); color: modelData.rain >= 50 ? root.blue : "#8fb6e6" }
                            }
                            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain + "%"; font.pixelSize: 18; color: "#555" }
                        }
                    }
                }
            }
            Item {
                anchors.top: hours.bottom; anchors.topMargin: 18; width: 858; height: 520
                Rectangle { width: parent.width; height: 3; color: "black" }
                Caps { y: 14; text: "7 DAYS" }
                Column {
                    y: 50
                    property var days: wp.w.daily || []
                    property int lo: { var m = 99; for (var i = 0; i < days.length; i++) m = Math.min(m, days[i].low); return m }
                    property int hi: { var m = -99; for (var i = 0; i < days.length; i++) m = Math.max(m, days[i].high); return m }
                    id: week
                    Repeater {
                        model: week.days
                        Item {
                            width: 858; height: 64
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ddd" }
                            Text { anchors.verticalCenter: parent.verticalCenter; width: 150
                                   text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date + "T12:00"), "dddd")
                                   font.family: root.serif; font.pixelSize: 32; font.weight: index === 0 ? Font.DemiBold : Font.Normal }
                            Text { x: 160; anchors.verticalCenter: parent.verticalCenter; width: 250; elide: Text.ElideRight
                                   text: modelData.text; font.family: root.sans; font.pixelSize: 22; color: "#444" }
                            Caps { x: 420; anchors.verticalCenter: parent.verticalCenter; text: modelData.rain + "%"; color: modelData.rain >= 50 ? root.blue : "#999"; font.pixelSize: 18 }
                            Text { x: 500; anchors.verticalCenter: parent.verticalCenter; width: 56; horizontalAlignment: Text.AlignRight
                                   text: root.temp(modelData.low); font.family: root.sans; font.pixelSize: 24; color: "#777" }
                            Item {
                                x: 570; width: 210; height: 10; anchors.verticalCenter: parent.verticalCenter
                                Rectangle { width: parent.width; height: 2; anchors.verticalCenter: parent.verticalCenter; color: "#ddd" }
                                Rectangle {
                                    readonly property real span: Math.max(1, week.hi - week.lo)
                                    x: parent.width * (modelData.low - week.lo) / span
                                    width: Math.max(10, parent.width * (modelData.high - modelData.low) / span); height: 12; radius: 6
                                    gradient: Gradient { orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: root.tempColor(modelData.low) }
                                        GradientStop { position: 1; color: root.tempColor(modelData.high) } }
                                }
                            }
                            Text { x: 790; anchors.verticalCenter: parent.verticalCenter; width: 68; horizontalAlignment: Text.AlignRight
                                   text: root.temp(modelData.high); font.family: root.sans; font.pixelSize: 24; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
        }
    }

    // ── calendar ────────────────────────────────────────────────────────────
    function isoWeek(d) {
        var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        var day = t.getUTCDay() || 7
        t.setUTCDate(t.getUTCDate() + 4 - day)
        var y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
        return Math.ceil(((t - y0) / 86400000 + 1) / 7)
    }
    function easter(y) {                                   // anonymous Gregorian algorithm
        var a = y % 19, b = Math.floor(y / 100), c = y % 100, d = Math.floor(b / 4), e = b % 4
        var f = Math.floor((b + 8) / 25), g = Math.floor((b - f + 1) / 3), h = (19 * a + b - d - g + 15) % 30
        var i = Math.floor(c / 4), k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((a + 11 * h + 22 * l) / 451)
        var month = Math.floor((h + l - 7 * m + 114) / 31), day = ((h + l - 7 * m + 114) % 31) + 1
        return new Date(y, month - 1, day)
    }
    // Public holidays for the region chosen in Settings (config.json "holidays": nl, uk, us, de, fr, be, ca, au, ie, es, it, at, ch or none)
    function nthWeekday(y, m, wd, n) {        // n-th weekday wd (0 = Sunday) of month m; n = -1 for the last one
        if (n > 0) { var d = new Date(y, m, 1); return new Date(y, m, 1 + (wd - d.getDay() + 7) % 7 + (n - 1) * 7) }
        var e = new Date(y, m + 1, 0); return new Date(y, m, e.getDate() - (e.getDay() - wd + 7) % 7)
    }
    function holidays(y) {
        var region = sys.config.holidays || "none"
        if (region === "none") return []
        var e = easter(y), add = function(n) { return new Date(e.getFullYear(), e.getMonth(), e.getDate() + n) }
        var common = [[new Date(y, 0, 1), "New Year's Day"], [new Date(y, 11, 25), "Christmas Day"]]
        if (region === "nl") {
            var king = new Date(y, 3, 27); if (king.getDay() === 0) king = new Date(y, 3, 26)
            return common.concat([[add(-2), "Good Friday"], [e, "Easter Sunday"], [add(1), "Easter Monday"], [king, "King's Day"],
                [new Date(y, 4, 5), "Liberation Day"], [add(39), "Ascension Day"], [add(49), "Whit Sunday"], [add(50), "Whit Monday"],
                [new Date(y, 11, 5), "Sinterklaas"], [new Date(y, 11, 26), "Boxing Day"], [new Date(y, 11, 31), "New Year's Eve"]])
        }
        if (region === "uk") return common.concat([[add(-2), "Good Friday"], [add(1), "Easter Monday"], [nthWeekday(y, 4, 1, 1), "Early May bank holiday"],
                [nthWeekday(y, 4, 1, -1), "Spring bank holiday"], [nthWeekday(y, 7, 1, -1), "Summer bank holiday"], [new Date(y, 11, 26), "Boxing Day"]])
        if (region === "us") return common.concat([[nthWeekday(y, 0, 1, 3), "Martin Luther King Jr. Day"], [nthWeekday(y, 1, 1, 3), "Presidents' Day"],
                [nthWeekday(y, 4, 1, -1), "Memorial Day"], [new Date(y, 5, 19), "Juneteenth"], [new Date(y, 6, 4), "Independence Day"],
                [nthWeekday(y, 8, 1, 1), "Labor Day"], [nthWeekday(y, 9, 1, 2), "Columbus Day"], [new Date(y, 10, 11), "Veterans Day"],
                [nthWeekday(y, 10, 4, 4), "Thanksgiving"]])
        if (region === "de") return common.concat([[add(-2), "Karfreitag"], [add(1), "Ostermontag"], [new Date(y, 4, 1), "Tag der Arbeit"],
                [add(39), "Christi Himmelfahrt"], [add(50), "Pfingstmontag"], [new Date(y, 9, 3), "Tag der Deutschen Einheit"], [new Date(y, 11, 26), "2. Weihnachtstag"]])
        var D = function(m, d) { return new Date(y, m, d) }, N = nthWeekday
        var mondayBefore = function(m, d) { var x = new Date(y, m, d); return new Date(y, m, d - (x.getDay() + 6) % 7 - (x.getDay() === 1 ? 7 : 0)) }
        if (region === "fr") return common.concat([[add(1), "Lundi de Paques"], [D(4, 1), "Fete du Travail"], [D(4, 8), "Victoire 1945"],
                [add(39), "Ascension"], [add(50), "Lundi de Pentecote"], [D(6, 14), "Fete nationale"], [D(7, 15), "Assomption"],
                [D(10, 1), "Toussaint"], [D(10, 11), "Armistice 1918"]])
        if (region === "be") return common.concat([[add(1), "Paasmaandag"], [D(4, 1), "Dag van de Arbeid"], [add(39), "O.L.H. Hemelvaart"],
                [add(50), "Pinkstermaandag"], [D(6, 21), "Nationale feestdag"], [D(7, 15), "O.L.V. Hemelvaart"], [D(10, 1), "Allerheiligen"], [D(10, 11), "Wapenstilstand"]])
        if (region === "ca") return common.concat([[add(-2), "Good Friday"], [mondayBefore(4, 25), "Victoria Day"], [D(6, 1), "Canada Day"],
                [N(y, 8, 1, 1), "Labour Day"], [D(8, 30), "Truth and Reconciliation"], [N(y, 9, 1, 2), "Thanksgiving"], [D(10, 11), "Remembrance Day"], [D(11, 26), "Boxing Day"]])
        if (region === "au") {
            var ny = D(0, 1), au = [[ny, "New Year's Day"], [D(0, 26), "Australia Day"], [add(-2), "Good Friday"], [add(-1), "Easter Saturday"], [e, "Easter Sunday"], [add(1), "Easter Monday"],
                [D(3, 25), "ANZAC Day"], [D(11, 25), "Christmas Day"], [D(11, 26), "Boxing Day"]]
            return au
        }
        if (region === "ie") {
            var brig = D(1, 1); brig = brig.getDay() === 5 ? brig : N(y, 1, 1, 1)
            return common.concat([[brig, "St Brigid's Day"], [D(2, 17), "St Patrick's Day"], [add(1), "Easter Monday"], [N(y, 4, 1, 1), "May bank holiday"],
                [N(y, 5, 1, 1), "June bank holiday"], [N(y, 7, 1, 1), "August bank holiday"], [N(y, 9, 1, -1), "October bank holiday"], [D(11, 26), "St Stephen's Day"]])
        }
        if (region === "es") return common.concat([[D(0, 6), "Epifania"], [add(-2), "Viernes Santo"], [D(4, 1), "Dia del Trabajo"], [D(7, 15), "Asuncion"],
                [D(9, 12), "Fiesta Nacional"], [D(10, 1), "Todos los Santos"], [D(11, 6), "Dia de la Constitucion"], [D(11, 8), "Inmaculada Concepcion"]])
        if (region === "it") return common.concat([[D(0, 6), "Epifania"], [e, "Pasqua"], [add(1), "Lunedi dell'Angelo"], [D(3, 25), "Festa della Liberazione"],
                [D(4, 1), "Festa del Lavoro"], [D(5, 2), "Festa della Repubblica"], [D(7, 15), "Ferragosto"], [D(10, 1), "Ognissanti"],
                [D(11, 8), "Immacolata"], [D(11, 26), "Santo Stefano"]])
        if (region === "at") return common.concat([[D(0, 6), "Heilige Drei Koenige"], [add(1), "Ostermontag"], [D(4, 1), "Staatsfeiertag"], [add(39), "Christi Himmelfahrt"],
                [add(50), "Pfingstmontag"], [add(60), "Fronleichnam"], [D(7, 15), "Mariae Himmelfahrt"], [D(9, 26), "Nationalfeiertag"],
                [D(10, 1), "Allerheiligen"], [D(11, 8), "Mariae Empfaengnis"], [D(11, 26), "Stefanitag"]])
        if (region === "ch") return common.concat([[D(0, 2), "Berchtoldstag"], [add(-2), "Karfreitag"], [add(1), "Ostermontag"], [add(39), "Auffahrt"],
                [add(50), "Pfingstmontag"], [D(7, 1), "Bundesfeier"], [D(11, 26), "Stephanstag"]])
        return common
    }
    function sameDay(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate() }
    Component {
        id: calendarPage
        Item {
            id: cal
            property int offset: 0
            readonly property date first: new Date(root.now.getFullYear(), root.now.getMonth() + offset, 1)
            readonly property var hol: root.holidays(first.getFullYear())
            readonly property date gridStart: new Date(first.getFullYear(), first.getMonth(), 1 - ((first.getDay() - root.weekStart + 7) % 7))
            function holidayOf(d) { for (var i = 0; i < hol.length; i++) if (root.sameDay(hol[i][0], d)) return hol[i][1]; return "" }
            Header { id: chh; title: "Calendar" }
            Item {
                id: monthBar
                anchors.top: chh.bottom; anchors.topMargin: 10; width: 858; height: 100
                Text { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(cal.first, "MMMM"); font.family: root.serif; font.pixelSize: 76; font.weight: Font.DemiBold }
                Caps { anchors.right: navRow.left; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; text: cal.first.getFullYear(); color: "#777"; font.pixelSize: 22 }
                Row {
                    id: navRow; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                    Button { width: 90; label: "‹"; size: 44; onClicked: cal.offset-- }
                    Button { width: 120; label: "Today"; size: 26; onClicked: cal.offset = 0 }
                    Button { width: 90; label: "›"; size: 44; onClicked: cal.offset++ }
                }
            }
            Grid {
                id: monthGrid
                anchors.top: monthBar.bottom; anchors.topMargin: 24
                columns: 8
                Repeater {
                    model: { var n = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"], r = ["WK"]; for (var i = 0; i < 7; i++) r.push(n[(root.weekStart + i) % 7]); return r }
                    Item { width: index === 0 ? 74 : 112; height: 44
                           Caps { anchors.centerIn: parent; text: modelData; font.pixelSize: 18; color: index === 0 ? "#999" : (modelData === "SAT" || modelData === "SUN" ? "#777" : "black") } }
                }
                Repeater {
                    model: 6 * 8
                    Item {
                        readonly property int row: Math.floor(index / 8)
                        readonly property int col: index % 8
                        readonly property date d: new Date(cal.gridStart.getFullYear(), cal.gridStart.getMonth(), cal.gridStart.getDate() + row * 7 + Math.max(0, col - 1))
                        readonly property bool inMonth: d.getMonth() === cal.first.getMonth()
                        readonly property bool today: root.sameDay(d, root.now)
                        readonly property string hname: col > 0 ? cal.holidayOf(d) : ""
                        width: col === 0 ? 74 : 112; height: 118
                        Rectangle { visible: col > 0; width: parent.width; height: 1; color: "#ccc" }
                        Caps { visible: col === 0; anchors.centerIn: parent; text: root.isoWeek(new Date(d.getFullYear(), d.getMonth(), d.getDate() + (8 - root.weekStart) % 7)); color: "#aaa"; font.pixelSize: 18 }
                        Rectangle {
                            visible: col > 0 && today
                            anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: "black"
                        }
                        Text {
                            visible: col > 0
                            anchors.centerIn: parent
                            text: d.getDate()
                            font.family: root.serif; font.pixelSize: 44; font.weight: today || hname ? Font.DemiBold : Font.Normal
                            color: today ? "white" : !inMonth ? "#ccc" : hname ? root.accent : (d.getDay() === 0 || d.getDay() === 6 ? "#666" : "black")
                        }
                        Rectangle { visible: hname !== "" && inMonth && !today; width: 8; height: 8; radius: 4; color: root.accent
                                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 }
                    }
                }
            }
            Column {
                anchors.top: monthGrid.bottom; anchors.topMargin: 24; spacing: 12
                Rectangle { width: 858; height: 3; color: "black" }
                Caps { text: "WEEK " + root.isoWeek(root.now) + "  ·  DAY " + root.dayOfYear(root.now) + " OF " + (root.now.getFullYear() % 4 === 0 ? 366 : 365) }
                Repeater {
                    model: cal.hol.filter(function(h) { return h[0].getMonth() === cal.first.getMonth() })
                    Row {
                        spacing: 20
                        Text { width: 140; text: Qt.formatDate(modelData[0], "ddd d"); font.family: root.serif; font.pixelSize: 32; color: root.accent; font.weight: Font.DemiBold }
                        Text { text: modelData[1]; font.family: root.serif; font.pixelSize: 32 }
                    }
                }
            }
        }
    }

    // ── sudoku (state lives on root so it survives leaving the page) ────────
    property var sdkSol: []
    property var sdkGiven: []
    property var sdkVal: []
    property var sdkWrong: []
    property int sdkSel: -1
    property int sdkLevel: 1
    readonly property var sdkLevels: [["Easy", 40], ["Medium", 32], ["Hard", 27]]
    function shuffled(a) { a = a.slice(); for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t } return a }
    function sdkCount(g, limit) {                          // number of solutions, up to limit
        var best = -1, bestMask = 0, bestN = 10
        for (var i = 0; i < 81; i++) {
            if (g[i]) continue
            var r = Math.floor(i / 9), c = i % 9, br = r - r % 3, bc = c - c % 3, used = 0
            for (var k = 0; k < 9; k++) {
                used |= 1 << g[r * 9 + k]; used |= 1 << g[k * 9 + c]
                used |= 1 << g[(br + Math.floor(k / 3)) * 9 + bc + k % 3]
            }
            var mask = ~used & 0x3fe, n = 0
            for (var v = 1; v <= 9; v++) if (mask & (1 << v)) n++
            if (n === 0) return 0
            if (n < bestN) { bestN = n; best = i; bestMask = mask; if (n === 1) break }
        }
        if (best < 0) return 1
        var total = 0
        for (var v2 = 1; v2 <= 9 && total < limit; v2++) {
            if (!(bestMask & (1 << v2))) continue
            g[best] = v2; total += sdkCount(g, limit - total); g[best] = 0
        }
        return total
    }
    function sdkNew() {
        var rows = [], cols = []
        var bands = shuffled([0, 1, 2]), stacks = shuffled([0, 1, 2])
        for (var b = 0; b < 3; b++) { var rr = shuffled([0, 1, 2]), cc = shuffled([0, 1, 2]); for (var k = 0; k < 3; k++) { rows.push(bands[b] * 3 + rr[k]); cols.push(stacks[b] * 3 + cc[k]) } }
        var digits = shuffled([1, 2, 3, 4, 5, 6, 7, 8, 9]), sol = []
        for (var r = 0; r < 9; r++) for (var c = 0; c < 9; c++) sol.push(digits[(3 * (rows[r] % 3) + Math.floor(rows[r] / 3) + cols[c]) % 9])
        var puz = sol.slice(), target = sdkLevels[sdkLevel][1], givens = 81, t0 = Date.now()
        var idx = []; for (var q = 0; q < 81; q++) idx.push(q)
        var order = shuffled(idx)
        for (var i = 0; i < 81 && givens > target && Date.now() - t0 < 4000; i++) {
            var p = order[i], keep = puz[p]
            puz[p] = 0
            if (sdkCount(puz.slice(), 2) !== 1) puz[p] = keep; else givens--
        }
        sdkSol = sol; sdkGiven = puz; sdkVal = puz.slice(); sdkWrong = []; sdkSel = -1
    }
    function sdkSet(v) {
        if (sdkSel < 0 || sdkGiven[sdkSel]) return
        var a = sdkVal.slice(); a[sdkSel] = v; sdkVal = a; sdkWrong = []
    }
    function sdkSolved() { if (sdkVal.length !== 81) return false; for (var i = 0; i < 81; i++) if (sdkVal[i] !== sdkSol[i]) return false; return true }
    Component {
        id: sudokuPage
        Item {
            Component.onCompleted: if (root.sdkSol.length !== 81) {
                var lv = ["easy", "medium", "hard"].indexOf(root.setting("games.sudoku.level", "medium"))
                root.sdkLevel = lv >= 0 ? lv : 1
                root.sdkNew()
            }
            AppHeader { id: sdh; title: "Sudoku"; back: "home"; note: root.sdkSolved() ? "SOLVED" : root.caps(root.sdkLevels[root.sdkLevel][0]) }
            Item {
                id: board
                anchors.top: sdh.bottom; anchors.topMargin: 20; width: 858; height: 858
                Grid {
                    x: 3; y: 3; columns: 9
                    Repeater {
                        model: 81
                        Rectangle {
                            readonly property int v: root.sdkVal[index] || 0
                            readonly property bool given: (root.sdkGiven[index] || 0) !== 0
                            readonly property bool sel: root.sdkSel === index
                            readonly property bool same: root.setting("games.sudoku.highlight", true) && !sel && v !== 0 && root.sdkSel >= 0 && root.sdkVal[root.sdkSel] === v
                            width: 94; height: 94
                            color: sel ? "black" : same ? "#ddd" : "white"
                            border.color: "#bbb"; border.width: 1
                            Text {
                                anchors.centerIn: parent; visible: parent.v !== 0; text: parent.v
                                font.family: parent.given ? root.sans : root.serif; font.pixelSize: parent.given ? 46 : 56
                                font.weight: parent.given ? Font.Bold : Font.Normal
                                color: parent.sel ? "white" : (root.sdkWrong.indexOf(index) >= 0 || (root.setting("games.sudoku.mistakes", false) && !parent.given && parent.v !== 0 && parent.v !== root.sdkSol[index])) ? root.accent : (parent.given ? "black" : root.blue)
                            }
                            MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.sdkSel = index } }
                        }
                    }
                }
                Repeater {                                     // the 3×3 box lines
                    model: 4
                    Rectangle { x: index * 282; y: 0; width: 6; height: 852; color: "black" }
                }
                Repeater {
                    model: 4
                    Rectangle { x: 0; y: index * 282; width: 852; height: 6; color: "black" }
                }
            }
            Row {
                id: pad
                anchors.top: board.bottom; anchors.topMargin: 26; spacing: 8
                Repeater {
                    model: 9
                    Button { width: (858 - 8 * 9) / 10; height: 100; size: 44; label: index + 1; onClicked: root.sdkSet(index + 1) }
                }
                Button { width: (858 - 8 * 9) / 10; height: 100; size: 30; label: "Del"; onClicked: root.sdkSet(0) }
            }
            Row {
                anchors.top: pad.bottom; anchors.topMargin: 18; spacing: 18
                Button { width: 274; label: "New · " + root.sdkLevels[root.sdkLevel][0]; size: 28; filled: true; onClicked: root.sdkNew() }
                Button { width: 274; label: "Level"; size: 28; onClicked: root.sdkLevel = (root.sdkLevel + 1) % 3 }
                Button { width: 274; label: "Check"; size: 28
                         onClicked: { var w = []; for (var i = 0; i < 81; i++) if (root.sdkVal[i] && root.sdkVal[i] !== root.sdkSol[i]) w.push(i); root.sdkWrong = w } }
            }
        }
    }

    // ── timer ───────────────────────────────────────────────────────────────
    Component {
        id: timerPage
        Item {
            id: tp
            property int total: 25 * 60
            property int remaining: total
            property bool running: false
            readonly property bool done: remaining === 0
            function fmt(s) { var m = Math.floor(s / 60), r = s % 60; return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r }
            Timer {
                interval: 1000; repeat: true; running: tp.running
                onTriggered: { tp.remaining = Math.max(0, tp.remaining - 1); if (tp.remaining === 0) tp.running = false }
            }
            Header { id: th; title: "Timer" }
            Rectangle {
                id: face
                anchors.top: th.bottom; anchors.topMargin: 40
                width: parent.width; height: 420; radius: 24
                color: tp.done ? "black" : "white"; border.color: "black"; border.width: 4
                Text {
                    anchors.centerIn: parent
                    text: tp.done ? "Time's up" : tp.fmt(tp.remaining)
                    font.family: root.serif; font.pixelSize: tp.done ? 150 : 230; font.weight: Font.DemiBold
                    color: tp.done ? "white" : "black"
                }
            }
            Grid {
                anchors.top: face.bottom; anchors.topMargin: 40
                columns: 3; spacing: 22
                Repeater {
                    model: [1, 5, 10, 15, 25, 45]
                    Button { width: (858 - 44) / 3; label: modelData + " min"
                             onClicked: { tp.running = false; tp.total = modelData * 60; tp.remaining = tp.total } }
                }
            }
            Row {
                anchors.bottom: parent.bottom; spacing: 22
                Button { width: 418; filled: true; label: tp.running ? "Pause" : (tp.remaining === tp.total ? "Start" : "Resume")
                         onClicked: { if (tp.done) tp.remaining = tp.total; tp.running = !tp.running } }
                Button { width: 418; label: "Reset"; onClicked: { tp.running = false; tp.remaining = tp.total } }
            }
        }
    }

    // ── calculator ──────────────────────────────────────────────────────────
    Component {
        id: calcPage
        Item {
            id: cp
            property string expr: ""
            property string result: ""
            function press(k) {
                if (k === "C") { expr = ""; result = ""; return }
                if (k === "Del") { expr = expr.slice(0, -1); return }
                if (k === "=") { evaluate(); return }
                if (result !== "" && expr === "") expr = /[+−×÷]/.test(k) ? result : ""
                expr += k
            }
            function evaluate() {
                var js = expr.replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-")
                if (!/^[0-9+\-*/(). ]+$/.test(js)) { result = "error"; return }
                try {
                    var v = Function('"use strict"; return (' + js + ')')()
                    result = (typeof v === "number" && isFinite(v)) ? String(parseFloat(v.toPrecision(12))) : "error"
                } catch (e) { result = "error" }
                expr = ""
            }
            Header { id: ch; title: "Calculator" }
            Rectangle {
                id: display
                anchors.top: ch.bottom; anchors.topMargin: 30
                width: parent.width; height: 260; radius: 18; border.color: "black"; border.width: 4
                Text { anchors.right: parent.right; anchors.rightMargin: 30; anchors.top: parent.top; anchors.topMargin: 24
                       text: cp.expr === "" && cp.result !== "" ? "=" : cp.expr; font.family: root.sans; font.pixelSize: 44; color: "#444"
                       width: parent.width - 60; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft }
                Text { anchors.right: parent.right; anchors.rightMargin: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 18
                       text: cp.result === "" ? "0" : cp.result; font.family: root.serif; font.pixelSize: 110; font.weight: Font.DemiBold
                       width: parent.width - 60; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft }
            }
            Grid {
                anchors.top: display.bottom; anchors.topMargin: 36
                columns: 4; spacing: 20
                Repeater {
                    model: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "0", ".", "Del", "="]
                    Button { width: (858 - 60) / 4; height: 150; size: 56; label: modelData; filled: modelData === "="
                             onClicked: cp.press(modelData) }
                }
            }
        }
    }

    // ── system ──────────────────────────────────────────────────────────────
    Component {
        id: systemPage
        Item {
            id: sp
            property var info: sys.systemInfo()
            property bool confirmOff: false
            property bool bootLauncher: sys.bootToLauncher()
            property bool cpuFast: sys.cpuFast()
            Header { id: sh; title: "System" }
            Column {
                anchors.top: sh.bottom; anchors.topMargin: 30
                spacing: 18
                Repeater {
                    model: [["Battery", sys.battery + "%" + (sys.charging ? ", charging" : "")], ["Network", sys.network],
                            ["Storage", sp.info.storage], ["Temperature", sp.info.temperature], ["Uptime", sp.info.uptime],
                            ["OS build", sp.info.os], ["Kernel", sp.info.kernel], ["News", sys.newsUpdated ? "updated " + sys.newsUpdated : "never"]]
                    Row {
                        Text { text: modelData[0]; width: 290; font.family: root.sans; font.pixelSize: 32; color: "#555" }
                        Text { text: modelData[1]; width: 568; font.family: root.sans; font.pixelSize: 32; elide: Text.ElideRight }
                    }
                }
            }
            Column {
                anchors.bottom: parent.bottom; spacing: 22
                Button { width: 858; label: "Open the reMarkable app"; onClicked: sys.openNotebooks() }
                Button { width: 858; label: "Start up in: " + (sp.bootLauncher ? "this launcher" : "reMarkable home")
                         onClicked: { sys.setBootToLauncher(!sp.bootLauncher); sp.bootLauncher = sys.bootToLauncher() } }
                Row {
                    spacing: 22
                    Button { width: 418; size: 30; label: "CPU: " + (sp.cpuFast ? "full speed" : "power saving")
                             onClicked: { sys.setCpuFast(!sp.cpuFast); sp.cpuFast = sys.cpuFast() } }
                    Button { width: 418; size: 30; label: "Refresh news now"; onClicked: sys.refreshNews() }
                }
                Row {
                    spacing: 22
                    Button { width: 418; label: "Restart"; onClicked: sys.reboot() }
                    Button { width: 418; filled: sp.confirmOff; label: sp.confirmOff ? "Tap again: power off" : "Power off"
                             onClicked: { if (sp.confirmOff) sys.poweroff(); else { sp.confirmOff = true; disarm.restart() } } }
                }
            }
            Timer { id: disarm; interval: 4000; onTriggered: sp.confirmOff = false }
        }
    }

    // ── sleep screen (stays on the glass while suspended) ───────────────────
    // home.sleepScreen: "headlines" (default) | "clock" | "quote" | "minimal" | "today"; home.sleepCount: headlines shown
    // Preview without sleeping: RMSHELL_PAGE=sleep#today (any mode name after the #)
    // Everything here is frozen at the moment of sleeping (root.sleptAt): a redraw would keep the tablet from suspending.
    Component {
        id: sleepPage
        Column {
            id: sl
            spacing: 30
            readonly property string mode: startPage.indexOf("sleep#") === 0 ? startPage.split("#")[1] : root.setting("home.sleepScreen", "headlines")
            readonly property bool today: mode === "today"
            readonly property bool hasWx: live.weather.temp !== undefined && !!(sys.config.location && sys.config.location.name || live.weather.daily)
            readonly property var days: (live.weather.daily || []).slice(1, 4)
            readonly property var nextHol: root.nextHoliday(root.sleptAt)
            readonly property var news: (sys.headlines || []).slice(0, 3)
            readonly property var q: QD.QUOTES[QD.qotd(root.sleptAt)]
            Item { visible: !today; width: 1; height: mode === "clock" ? 60 : 120 }
            Text { visible: !today; text: "Sleeping"; font.family: root.serif; font.pixelSize: mode === "clock" ? 64 : 120; font.weight: Font.DemiBold }
            Text { visible: mode !== "clock" && !today; text: root.longDate(root.sleptAt) + " · " + root.clock(root.sleptAt); font.family: root.serif; font.pixelSize: 44 }   // frozen: a redraw would restart the PMIC timer
            Rectangle { visible: mode !== "minimal" && mode !== "clock" && !today; width: 858; height: 3; color: "black" }
            Repeater {
                model: sl.mode === "headlines" ? sys.headlines.slice(0, root.setting("home.sleepCount", 5)) : []
                Column {
                    width: 858; spacing: 2
                    Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                    Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                           text: modelData.title; font.family: root.serif; font.pixelSize: 38 }
                }
            }
            Column {                                       // "Today": a Kindle-style cover (no big clock: it would be wrong while asleep)
                visible: sl.today; width: 858; spacing: 26
                Item { width: 1; height: 50 }
                Text { width: 858; text: Qt.formatDate(root.sleptAt, "dddd"); font.family: root.serif; font.pixelSize: 130; font.weight: Font.DemiBold }
                Text { width: 858; text: root.fullDate(root.sleptAt); font.family: root.serif; font.pixelSize: 56 }
                Text { text: "Sleeping since " + root.clock(root.sleptAt); font.family: root.sans; font.pixelSize: 26; color: "#555" }
                Rectangle { width: 858; height: 3; color: "black" }
                Column {                                   // weather: today, then the next three days
                    visible: sl.hasWx; width: 858; spacing: 14
                    Row {
                        spacing: 30
                        Text { text: root.temp(live.weather.temp); font.family: root.serif; font.pixelSize: 110; font.weight: Font.DemiBold }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Text { text: live.weather.text || ""; font.family: root.serif; font.pixelSize: 40 }
                            Text { text: "High " + root.temp(live.weather.high) + "   Low " + root.temp(live.weather.low); font.family: root.sans; font.pixelSize: 28; color: "#555" }
                        }
                    }
                    Row {
                        Repeater {
                            model: sl.days
                            Column {
                                width: 858 / 3; spacing: 2
                                Text { text: root.caps(Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd")); font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
                                Text { text: root.temp(modelData.high) + "  " + root.temp(modelData.low); font.family: root.serif; font.pixelSize: 38 }
                                Text { width: parent.width - 16; elide: Text.ElideRight; text: modelData.text || ""; font.family: root.serif; font.pixelSize: 22; color: "#555" }
                            }
                        }
                    }
                    Rectangle { width: 858; height: 1; color: "#999" }
                }
                Row {
                    visible: !!sl.nextHol && root.setting("home.todayHoliday", true); spacing: 18
                    Text { width: 150; text: "HOLIDAY"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; topPadding: 8 }
                    Text { width: 690; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: 34
                           text: sl.nextHol ? sl.nextHol[1] + "  ·  " + sl.nextHol[2] : "" }
                }
                Column {
                    visible: sl.news.length > 0; width: 858; spacing: 14
                    Repeater {
                        model: sl.news
                        Column {
                            width: 858; spacing: 2
                            Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                            Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: 34 }
                        }
                    }
                }
                Text { visible: sys.battery >= 0; text: "Battery " + sys.battery + "%" + (sys.charging ? " · charging" : ""); font.family: root.sans; font.pixelSize: 24; color: "#555" }
            }
            Column {                                       // big clock
                visible: sl.mode === "clock"; width: 858; spacing: 10
                Item { width: 1; height: 120 }
                Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.clock(root.sleptAt)
                       font.family: root.serif; font.pixelSize: root.clock24 ? 300 : 230; font.weight: Font.DemiBold }
                Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.longDate(root.sleptAt); font.family: root.serif; font.pixelSize: 56 }
                Item { width: 1; height: 40 }
                Rectangle { width: 858; height: 3; color: "black" }
            }
            Column {                                       // quote of the day
                visible: sl.mode === "quote"; width: 858; spacing: 20
                Item { width: 1; height: 60 }
                Text { width: 858; wrapMode: Text.WordWrap; text: "“" + sl.q[0] + "”"; font.family: root.serif; font.pixelSize: 58; font.italic: true }
                Text { text: root.caps(sl.q[1]); font.family: root.sans; font.pixelSize: 22; font.weight: Font.Bold; font.letterSpacing: 3; color: "#555" }
            }
            Item { width: 1; height: today ? 10 : 40 }
            Text { text: "Press the power button to wake"; font.family: root.sans; font.pixelSize: 28; color: "#555" }
        }
    }

    // ── quick settings: swipe down from the top-right corner ────────────────
    MouseArea {
        id: quickSwipe
        z: 900
        visible: !quick.visible && root.page !== "sleep" && root.page !== "editor" && root.page !== "app:Doom"
        x: root.width - 360; y: 0; width: 360; height: 46
        property real y0: 0
        onPressed: function (m) { y0 = m.y }
        onReleased: function (m) { if (m.y - y0 > 60) { root.touch(); quick.open() } }
    }
    Item {
        id: quick
        z: 1000
        anchors.fill: parent
        visible: false
        property bool wifi: true
        function open() { wifi = sys.wifiEnabled(); sys.refresh(); visible = true }
        MouseArea { anchors.fill: parent; onClicked: quick.visible = false }   // tap outside closes
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.25 }
        Rectangle {
            id: qcard
            x: 24; y: 0; width: root.width - 48; height: qcol.height + 64
            color: "white"; border.color: "black"; border.width: 3; radius: 0
            MouseArea { anchors.fill: parent }                                   // swallow taps on the card
            Column {
                id: qcol
                x: 32; y: 32; width: parent.width - 64; spacing: 22
                Item {
                    width: parent.width; height: 60
                    Text { anchors.verticalCenter: parent.verticalCenter; text: root.clock(root.now); font.family: root.serif; font.pixelSize: 54; font.weight: Font.DemiBold }
                    Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                           text: root.caps((sys.battery >= 0 ? sys.battery + "%" + (sys.charging ? " charging" : "") : "") + "  ·  " + (quick.wifi ? sys.network : "Wi-Fi off"))
                           font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2 }
                }
                // front light
                Row {
                    visible: sys.light >= 0; spacing: 8
                    Text { width: 110; height: 64; verticalAlignment: Text.AlignVCenter; text: "LIGHT"; font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2 }
                    Repeater {
                        model: 10
                        Rectangle { width: 52; height: 64; border.color: "black"; border.width: 2; color: sys.light >= (index + 1) * 10 - 5 ? "black" : "white"
                                    MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: sys.light = (index + 1) * 10 } }
                    }
                    Rectangle { width: 92; height: 64; border.color: "black"; border.width: 2; color: sys.light === 0 ? "black" : "white"
                                Text { anchors.centerIn: parent; text: "OFF"; font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; color: sys.light === 0 ? "white" : "black" }
                                MouseArea { anchors.fill: parent; onClicked: sys.light = 0 } }
                }
                Grid {
                    columns: 3; spacing: 14
                    readonly property real bw: (qcol.width - 28) / 3
                    Button { width: parent.bw; height: 110; size: 26; filled: quick.wifi; label: "Wi-Fi\n" + (quick.wifi ? "on" : "off")
                             onClicked: { sys.setWifi(!quick.wifi); quick.wifi = sys.wifiEnabled() } }
                    Button { width: parent.bw; height: 110; size: 26
                             readonly property int m: root.setting("power.autoSleep", 15)
                             filled: m > 0; label: "Auto-sleep\n" + (m > 0 ? m + " min" : "off")
                             onClicked: { var o = [0, 5, 15, 30, 60], i = o.indexOf(m); root.setSetting("power.autoSleep", o[(i + 1) % o.length]) } }
                    Button { width: parent.bw; height: 110; size: 26
                             readonly property bool c: root.setting("power.coverSleep", true)
                             filled: c; label: "Cover sleep\n" + (c ? "on" : "off")
                             onClicked: root.setSetting("power.coverSleep", !c) }
                    Button { width: parent.bw; height: 110; size: 26
                             property bool f: sys.cpuFast()
                             filled: f; label: "Fast CPU\n" + (f ? "on" : "off")
                             onClicked: { sys.setCpuFast(!f); f = sys.cpuFast() } }
                    Button { width: parent.bw; height: 110; size: 26; label: "Clean\nscreen"
                             onClicked: { quick.visible = false; cleanFlash.start() } }
                    Button { width: parent.bw; height: 110; size: 26; label: "Sleep\nnow"; filled: true
                             onClicked: root.goSleep() }
                    Button { width: parent.bw; height: 90; size: 26; label: "Home"; onClicked: { quick.visible = false; root.go("home") } }
                    Button { width: parent.bw; height: 90; size: 26; label: "Settings"; onClicked: { quick.visible = false; root.go("app:Settings") } }
                    Button { width: parent.bw; height: 90; size: 26; label: "Notebooks"; onClicked: sys.openNotebooks() }
                }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Tap outside to close"; font.family: root.serif; font.pixelSize: 24; color: "#666" }
            }
        }
    }
    // "Clean screen": flash black then white so the e-paper does a full refresh (clears ghosting)
    Rectangle { id: cleanRect; z: 1100; anchors.fill: parent; color: "black"; visible: false }
    SequentialAnimation {
        id: cleanFlash
        ScriptAction { script: { cleanRect.color = "black"; cleanRect.visible = true } }
        PauseAnimation { duration: 600 }
        ScriptAction { script: cleanRect.color = "white" }
        PauseAnimation { duration: 600 }
        ScriptAction { script: cleanRect.visible = false }
    }
}
