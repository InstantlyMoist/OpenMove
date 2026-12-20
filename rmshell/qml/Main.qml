// rmshell UI — e-ink first: high contrast, no animation, no scrolling, big targets.
import QtQuick
import Rmshell 1.0
import "QuotesData.js" as QD
import "Format.js" as F
import "Holidays.js" as H
import "Astro.js" as Astro
import "Sudoku.js" as Sudoku
import "Themes.js" as Th

Rectangle {
    id: root
    width: 954; height: 1696
    color: "white"

    property string page: startPage.indexOf("app:") === 0 ? startPage : (startPage.split(/[:#]/)[0] || "home")
    property date now: new Date()
    property double lastTick: Date.now()
    property double lastInput: Date.now()
    property double wokeAt: 0
    property int newsPageNo: 0    // News list page, kept while the launcher runs: Back from an article returns to the same list page
    // Settings › Fonts: fonts.serif (text, headings) and fonts.sans (labels, buttons). A font that was
    // removed falls back to the built-in one.
    readonly property string serif: fontOr(setting("fonts.serif", ""), "EB Garamond")
    readonly property string sans: fontOr(setting("fonts.sans", ""), "Noto Sans")
    // Settings › Fonts › Size: text up to 72 px scales by fonts.size; bigger display text (the clock) stays put
    readonly property real textScale: Math.max(0.7, Math.min(1.4, Number(setting("fonts.size", 1)) || 1))
    // big: the home clocks shrink with a smaller text size but never grow past their size in the theme (their Text also fits its box)
    function fs(n, big) { return big ? Math.round(n * Math.min(1, textScale)) : n > 72 || textScale === 1 ? n : Math.round(n * textScale) }
    // ── language: root.t(text, args…) gives it in the chosen language (i18n.h). Reading i18n.lang
    // here makes every binding that calls t() update when the language changes.
    function t(s) {
        if (i18n.lang === "en" && arguments.length < 2) return s.indexOf("##") < 0 ? s : s.slice(0, s.indexOf("##"))
        return i18n.t(s, Array.prototype.slice.call(arguments, 1))
    }
    Binding { target: i18n; property: "lang"; value: root.setting("language", "en") }
    // number words that library sentences put in the middle ("Takes two pieces"); filled-in parts are looked up too
    // t: "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"
    // dates with day and month names in the chosen language: use instead of Qt.formatDate/formatDateTime/formatTime
    readonly property var loc: Qt.locale(i18n.lang === "en" ? "en_GB" : i18n.lang)
    function fmtDate(d, f) { return new Date(d).toLocaleString(root.loc, f === undefined ? "d MMMM yyyy" : f) }
    // ── word lists of the word games. words/<lang>.txt holds every valid word of a language (no accents, one per
    // line) and words/<lang>-common.txt the everyday ones; your own words-<lang>.txt (and words-<lang>-common.txt)
    // in the languages folder wins. A language without a list plays with English (words/enable1.txt).
    function wordsFile(kind) {
        var l = i18n.lang, name = kind ? l + "-" + kind : l
        if (l !== "en") {
            var own = "file://" + i18n.userDir + "/words-" + name + ".txt"
            if (sys.fileExists(own)) return own
            if (l === "fr") return String(Qt.resolvedUrl("words/" + name + ".txt"))      // French ships with the app: no lookup needed
            var inc = String(Qt.resolvedUrl("words/" + name + ".txt"))
            if (sys.fileExists(inc)) return inc
        }
        return String(Qt.resolvedUrl("words/enable1.txt"))      // a string: callers test it with indexOf
    }
    // "en" when the word games use the English list, else the language code (a list exists for it)
    readonly property string wordLang: i18n.lang === "fr" ? "fr" : (wordsFile("").indexOf("enable1") >= 0 ? "en" : i18n.lang)
    // reads the list asynchronously: done(text), "" when it cannot be read
    function loadWords(kind, done) {
        // English: sys.wordList() (data/words.json if the user put a list there, else the bundled ENABLE list; read once)
        if (wordLang === "en") { Qt.callLater(function() { done(sys.wordList()) }); return }
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            var txt = (x.status === 0 || x.status === 200) ? x.responseText : ""
            Qt.callLater(function() { done(txt) })
        }
        x.open("GET", wordsFile(kind)); x.send()
    }
    function fontOr(f, dflt) { return f && typeof fonts !== "undefined" && fonts.families.indexOf(f) >= 0 ? f : dflt }

    function touch() { lastInput = Date.now() }
    // Settings › Apps & games: hidden apps (page ids) and the page shown at start
    function appHidden(p) { return setting("apps.hidden", []).indexOf(p) >= 0 }
    Component.onCompleted: {
        var sp = setting("apps.startPage", "home")
        if ((startPage === "" || startPage === "home") && sp !== "home") page = sp
        if (startPage.indexOf("#quick") >= 0) quick.open()          // screenshot hook: "home#quick"
        wxData = live.weather; aiData = live.ai; newsData = sys.headlines
    }

    // Services re-announce their data on every timer (headlines on each 30 s sys.refresh, weather every 5 min)
    // even when nothing changed. These copies only change when the content does, so the lists bound to them
    // are not rebuilt: a rebuilt list repaints its whole area on the e-ink panel.
    property var wxData: ({})
    property var aiData: []
    property var newsData: []
    function sameOr(cur, next) { return JSON.stringify(cur) === JSON.stringify(next) ? cur : next }
    Connections {
        target: live
        function onWeatherChanged() { root.wxData = root.sameOr(root.wxData, live.weather) }
        function onAiChanged() { root.aiData = root.sameOr(root.aiData, live.ai) }
    }
    Connections {
        target: sys
        function onHeadlinesChanged() { root.newsData = root.sameOr(root.newsData, sys.headlines) }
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
    readonly property var awakePages: ["editor", "app:Pomodoro", "app:Stopwatch", "app:DeskClock", "app:ChessClock", "app:Doom", "app:Gameboy", "app:NES", "app:GameGear", "app:SheetMusic"]
    property bool appKeepAwake: false
    property string browserGoto: ""        // set before go("app:Browser"): "portal" or an address to open
    function openBrowser(what) { browserGoto = what || ""; go("app:Browser") }
    // back from an app goes where it was opened from: the home screen (a shortcut) or the app list
    property string appFrom: page === "home" ? "home" : "apps"
    property string prevPage: page
    onPageChanged: {
        appKeepAwake = false
        var hub = function (p) { return p === "home" || p.indexOf("apps") === 0 }
        if (!hub(page) && page !== "sleep" && hub(prevPage)) appFrom = prevPage === "home" ? "home" : "apps"
        prevPage = page
    }
    function backTo(p) {          // on the app list itself, back always means home
        if (page === "home" || page.indexOf("apps") === 0) return p
        return p === "apps" || p === "home" ? appFrom : p
    }
    function backLabel(p) { return backTo(p) === "home" ? root.t("‹ Home") : root.t("‹ Apps") }
    function mustStayAwake() {
        return awakePages.indexOf(page) >= 0 || appKeepAwake || player.state === "playing" || player.state === "loading" || web.running || llm.status === "thinking" || engine.busy
            || (sys.charging && !sys.lidClosed && setting("power.awakeCharging", false))
    }
    // "note:<id>" (a home tile) opens that note in the editor; a deleted note falls back to the notes list
    function go(p) {
        touch()
        if (typeof p === "string" && p.indexOf("note:") === 0) {
            var id = p.slice(5)
            if (notes.list().some(function (n) { return n.id === id })) { noteId = id; page = "editor" }
            else page = "notes"
            return
        }
        page = p
    }
    property date sleptAt: new Date()
    property string sleepFrom: ""       // the page that was open when the tablet went to sleep; waking returns to it
    function goSleep() {
        quick.visible = false
        sleptAt = new Date()
        if (page !== "sleep") sleepFrom = page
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
        wakeRefresh.n = 0; wakeRefresh.stale = Date.now() - sleptAt.getTime() > 5 * 60 * 1000; wakeRefresh.restart()
        // back to the page (app) that was open, unless Settings › Power says "wake to home"; apps reload their saved state
        page = (setting("power.wakeHome", false) || sleepFrom === "" || sleepFrom === "sleep") ? "home" : sleepFrom
        sleepFrom = ""
    }
    // Wi-Fi comes back ~10 s after waking (the stock OS switches it off during sleep): check every 3 s for a
    // minute so "offline" goes away as soon as it's connected, not at the next 30 s refresh
    // after a longer sleep the AI models and the weather are stale (their timers pause in suspend): fetch them as soon
    // as Wi-Fi is back
    Timer { id: wakeRefresh; property int n: 0; property bool stale: false; interval: 3000; repeat: true
            onTriggered: {
                sys.refresh()
                const online = /^Wi-Fi \d/.test(sys.network)
                if (online && stale) { stale = false; live.refreshAi(); live.refreshWeather() }
                if (++n >= 20 || online) stop()
            } }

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


    // live.ago gives "now", "%1 min", "%1 h", "%1 d": show it as root.t(root.ago(x))
    // t: "now"
    // t: "%1 min"
    // t: "%1 h"
    // t: "%1 d"
    function ago(iso) { var tick = root.now; return live.ago(iso) }   // re-evaluated every minute
    // ── region formatting (Settings › Location & region). Use these instead of hard-coding units. ──
    readonly property bool clock24: setting("region.clock24", true)
    readonly property bool imperial: setting("region.units", "metric") === "imperial"
    readonly property int weekStart: setting("region.weekStart", 1)          // 0 Sunday, 1 Monday, 6 Saturday
    function clock(d) { return root.fmtDate(d, F.clockPattern(clock24)) }
    function temp(c) { return F.temp(c, imperial) }
    function tempUnit() { return F.tempUnit(imperial) }
    function dist(km, digits) { return F.dist(km, imperial, digits) }
    function speed(kmh) { return F.speed(kmh, imperial) }
    function rain(mm) { return F.rain(mm, imperial) }
    function shortDate(d) { return root.fmtDate(d, F.datePattern("short", setting("region.dateFormat", "dmy"))) }
    function longDate(d) { return root.fmtDate(d, F.datePattern("long", setting("region.dateFormat", "dmy"))) }
    function fullDate(d) {              // date with the month spelled out (home masthead)
        return root.fmtDate(d, F.datePattern("full", setting("region.dateFormat", "dmy")))
    }
    function hm(s) {                    // "07:45" (as delivered by the weather feed) in the chosen clock style
        var m = minutesOf(s)
        return m < 0 ? (s || "") : clock(new Date(2000, 0, 1, Math.floor(m / 60), m % 60))
    }
    function hourLabel(h) { return F.hourLabel(h, clock24) }   // "15" -> "15" or "3p"
    function distM(m) { return F.distM(m, imperial) }          // metres: short distances in m / ft, long ones in km / mi
    function statusLine() {
        var s = sys.battery >= 0 ? (sys.charging ? root.t("Battery %1% · charging", sys.battery) : root.t("Battery %1%", sys.battery)) : ""
        // t: "Wi-Fi off"
        // t: "Wi-Fi: no connection"
        // t: "Wi-Fi %1"
        return s + (s ? "   ·   " : "") + root.t(sys.network) + (browser.portal ? "   ·   " + root.t("Wi-Fi needs a login") : "")
    }

    Loader {
        anchors.fill: parent
        anchors.margins: root.page === "editor" || root.page === "app:Doom" || root.page === "app:Gameboy" || root.page === "app:NES" || root.page === "app:GameGear" || root.themedPage ? 0 : 48
        sourceComponent: pageHost
    }

    // ── home ────────────────────────────────────────────────────────────────
    function caps(t) { return F.caps(t) }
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
    function nextHoliday(d) { return H.nextHoliday(sys.config.holidays || "none", d) }   // [date, name, "today" | "in N days"] within 60 days, or null
    readonly property color accent: "#d4141c"            // Gallery 3 colour panel: a few colours, used where they mean something
    readonly property color green: "#178a3c"
    readonly property color blue: "#1f5fbf"
    readonly property color amber: "#e09a00"
    readonly property color lightGreen: "#5fd17f"         // readable on the black masthead
    function tempColor(t) { return F.tempColor(t) }
    function minutesOf(hhmm) { return F.minutesOf(hhmm) }
    function dayOfYear(d) { return F.dayOfYear(d) }
    function moonAge(d) { return Astro.moonAge(d) }
    function moonName(a) { return Astro.moonName(a) }
    // App, group and tab names are translated where they are shown (AppsPage, HomePage, themes/*), not here:
    // the English names double as ids. The lines below list them as keys for scripts/i18n.js.
    // t: "Notes"
    // t: "News"
    // t: "Weather"
    // t: "Calendar"
    // t: "Timer"
    // t: "Sudoku"
    // t: "Calculator"
    // t: "System"
    // t: "All apps"
    // t: "Apps"
    // t: "Everyday"
    // t: "Notebooks"
    // t: "Chat (AI)"
    // t: "Music"
    // t: "Radio"
    // t: "Shopping"
    // t: "Reminders"
    // t: "Habits"
    // t: "Tally"
    // t: "Sensors"
    // t: "Converter"
    // t: "Tip & Split"
    // t: "Currency"
    // t: "Graph"
    // t: "Flashcards"
    // t: "Typing"
    // t: "Recipes"
    // t: "Maps"
    // t: "Tablet Link"
    // t: "Handwriting"
    // t: "Time"
    // t: "Stopwatch"
    // t: "Pomodoro"
    // t: "World Clock"
    // t: "Countdowns"
    // t: "Desk Clock"
    // t: "Chess Clock"
    // t: "Calm"
    // t: "Journal"
    // t: "Breathe"
    // t: "Quotes"
    // t: "Dice & Coin"
    // t: "Oracle Ball"
    // t: "Settings"
    // t: "Themes"
    // t: "Fonts"
    // t: "Sleep"
    // t: "Know"
    // t: "Live"
    // t: "Air Quality"
    // t: "112 Nearby"
    // t: "Markets"
    // t: "Earth Live"
    // t: "Launches"
    // t: "Hacker News"
    // t: "Read & learn"
    // t: "Books"
    // t: "Comics"
    // t: "Sheet Music"
    // t: "Browser"
    // t: "Offline Wikipedia"
    // t: "Ask Wiki"
    // t: "Random Article"
    // t: "On This Day"
    // t: "Countries"
    // t: "History"
    // t: "Inventions"
    // t: "Dinosaurs"
    // t: "Solar System"
    // t: "Night Sky"
    // t: "Sun & Moon"
    // t: "Periodic Table"
    // t: "Math"
    // t: "Survival"
    // t: "Survival Guide"
    // t: "First Aid"
    // t: "Wild Edibles"
    // t: "Field Nav"
    // t: "Knots"
    // t: "Morse Code"
    // t: "Radio Frequencies"
    // t: "Games"
    // t: "Board"
    // t: "Chess"
    // t: "Chess Puzzles"
    // t: "Shogi"
    // t: "Xiangqi"
    // t: "Draughts"
    // t: "Checkers"
    // t: "Backgammon"
    // t: "Go 9×9"
    // t: "Go"
    // t: "Mill"
    // t: "Mancala"
    // t: "Reversi"
    // t: "Hex"
    // t: "Walls"
    // t: "Breakthrough"
    // t: "Konane"
    // t: "Four in a Row"
    // t: "Gomoku"
    // t: "Fox & Geese"
    // t: "Nim"
    // t: "Dots & Boxes"
    // t: "Sea Battle"
    // t: "Noughts 3D"
    // t: "Ult. Noughts"
    // t: "Noughts"
    // t: "Action & fun"
    // t: "Doom"
    // t: "Game Boy"
    // t: "NES"
    // t: "Game Gear"
    // t: "Delve"
    // t: "Text Adventures"
    // t: "Adventure"
    // t: "Story Time"
    // t: "Snake"
    // t: "Colour Echo"
    // t: "Life"
    // t: "Cell Rules"
    // t: "Fractals"
    // t: "Gear Draw"
    // t: "Pixel Art"
    // t: "Together"
    // t: "Play nearby"
    // t: "Party nearby"
    // t: "Draw Together"
    // t: "Party Games"
    // t: "Cards"
    // t: "Card games"
    // t: "Hearts"
    // t: "Crazy Eights"
    // t: "Gin Rummy"
    // t: "Spades"
    // t: "Cribbage"
    // t: "Euchre"
    // t: "Solitaire"
    // t: "Klondike"
    // t: "Spider"
    // t: "FreeCell"
    // t: "Yukon"
    // t: "Forty Thieves"
    // t: "Canfield"
    // t: "Baker's Dozen"
    // t: "Pyramid"
    // t: "Golf"
    // t: "TriPeaks"
    // t: "Accordion"
    // t: "Clock"
    // t: "Casino & dice"
    // t: "Blackjack"
    // t: "Hold'em"
    // t: "Video Poker"
    // t: "Roulette"
    // t: "Craps"
    // t: "Keno"
    // t: "Chuck-a-Luck"
    // t: "Liar's Dice"
    // t: "Yacht"
    // t: "Farkle"
    // t: "Pig"
    // t: "Puzzles"
    // t: "Number & grid"
    // t: "Killer Sudoku"
    // t: "Kakuro"
    // t: "Calcudoku"
    // t: "Futoshiki"
    // t: "Skyscrapers"
    // t: "Nonograms"
    // t: "Binary"
    // t: "Hitori"
    // t: "Star Battle"
    // t: "Tents"
    // t: "Light Up"
    // t: "Bridges"
    // t: "Mines"
    // t: "Spatial & colour"
    // t: "Box Pusher"
    // t: "Traffic Jam"
    // t: "Pipes"
    // t: "Water Sort"
    // t: "Maze"
    // t: "Lights Out"
    // t: "2048"
    // t: "Colour Clear"
    // t: "Flood Fill"
    // t: "Knight's Tour"
    // t: "Eight Queens"
    // t: "Hanoi"
    // t: "Slide Puzzle"
    // t: "Peg Solitaire"
    // t: "Mahjong"
    // t: "Code Breaker"
    // t: "Memory"
    // t: "Words"
    // t: "Word games"
    // t: "Crossword"
    // t: "Five Letters"
    // t: "Word Hive"
    // t: "Word Grid"
    // t: "Word Ladder"
    // t: "Jumble"
    // t: "Cryptogram"
    // t: "Word Chain"
    // t: "Ghost"
    // t: "Word Search"
    // t: "Hangman"
    // t: "Quiz"
    // t: "Trivia"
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
            ["Everyday", [["Notes", "notes"], ["Notebooks", "app:Notebooks"], ["Chat (AI)", "app:Chat"], ["Music", "app:Music"], ["Radio", "app:Radio"], ["Shopping", "app:Shopping"], ["Reminders", "app:Reminders"], ["Habits", "app:Habits"], ["Tally", "app:Tally"], ["Calculator", "calc"], ["Sensors", "app:Sensors"], ["Converter", "app:Converter"], ["Tip & Split", "app:TipSplit"], ["Currency", "app:Currency"], ["Graph", "app:Graph"], ["Flashcards", "app:Flashcards"], ["Typing", "app:TypingTrainer"], ["Recipes", "app:Recipes"], ["Maps", "app:Maps"], ["Tablet Link", "app:TabletLink"], ["Handwriting", "app:HandwritingPractice"]]],
            ["Time", [["Calendar", "calendar"], ["Timer", "timer"], ["Stopwatch", "app:Stopwatch"], ["Pomodoro", "app:Pomodoro"], ["World Clock", "app:WorldClock"], ["Countdowns", "app:Countdowns"], ["Desk Clock", "app:DeskClock"], ["Chess Clock", "app:ChessClock"]]],
            ["Calm", [["Journal", "app:Journal"], ["Breathe", "app:Breathe"], ["Quotes", "app:Quotes"], ["Dice & Coin", "app:Dice"], ["Oracle Ball", "app:OracleBall"], ["Settings", "app:Settings"], ["Themes", "app:Themes"], ["Fonts", "app:Fonts"], ["System", "system"], ["Sleep", "sleep"]]] ]],
        ["Know", [
            ["Live", [["News", "news"], ["Weather", "weather"], ["Air Quality", "app:AirQuality"]].concat(sys.config.nl112 ? [["112 Nearby", "p2000"]] : []).concat([["Markets", "app:Markets"], ["Earth Live", "app:EarthLive"], ["Launches", "app:SpaceLaunches"], ["Hacker News", "app:HackerNews"]])],
            ["Read & learn", [["Books", "app:Books"], ["Comics", "app:Comics"], ["Sheet Music", "app:SheetMusic"], ["Browser", "app:Browser"], ["Offline Wikipedia", "app:OfflineWiki"], ["Ask Wiki", "app:AskWiki"], ["Random Article", "app:RandomArticle"], ["On This Day", "app:OnThisDay"], ["Countries", "app:Countries"], ["History", "app:HistoryTimeline"], ["Inventions", "app:Inventions"], ["Dinosaurs", "app:Dinosaurs"], ["Solar System", "app:SolarSystem"], ["Night Sky", "app:NightSky"], ["Sun & Moon", "app:SunMoon"], ["Periodic Table", "app:PeriodicTable"], ["Math", "app:MathCheatSheet"]]],
            ["Survival", [["Survival Guide", "app:SurvivalGuide"], ["First Aid", "app:FirstAid"], ["Wild Edibles", "app:WildEdibles"], ["Field Nav", "app:FieldNav"], ["Knots", "app:KnotBook"], ["Morse Code", "app:MorseTrainer"], ["Radio Frequencies", "app:RadioFrequencies"]]] ]],
        ["Games", [
            ["Board", [["Chess", "app:ChessGame"], ["Chess Puzzles", "app:ChessPuzzles"], ["Shogi", "app:Shogi"], ["Xiangqi", "app:Xiangqi"], ["Draughts", "app:Draughts"], ["Checkers", "app:Checkers"], ["Backgammon", "app:BackgammonGame"], ["Go 9×9", "app:GoNine"], ["Go", "app:Go"], ["Mill", "app:Mill"], ["Mancala", "app:Mancala"], ["Royal Ur", "app:RoyalUr"], ["Hnefatafl", "app:Tafl"], ["Tigers & Goats", "app:BaghChal"], ["Chinese Checkers", "app:Sternhalma"], ["Pachisi", "app:Pachisi"], ["Dominoes", "app:Dominoes"], ["Reversi", "app:Reversi"], ["Hex", "app:HexConnect"], ["Walls", "app:Walls"], ["Breakthrough", "app:Breakthrough"], ["Konane", "app:Konane"], ["Four in a Row", "app:FourRow"], ["Gomoku", "app:Gomoku"], ["Fox & Geese", "app:FoxGeese"], ["Nim", "app:Nim"], ["Dots & Boxes", "app:DotsBoxes"], ["Sea Battle", "app:SeaBattle"], ["Noughts 3D", "app:Noughts3D"], ["Ult. Noughts", "app:UltimateNoughts"], ["Noughts", "app:Noughts"]]],
            ["Action & fun", [["Doom", "app:Doom"], ["Game Boy", "app:Gameboy"], ["NES", "app:NES"], ["Game Gear", "app:GameGear"], ["Delve", "app:Delve"], ["Text Adventures", "app:TextAdventures"], ["Adventure", "app:Adventure"], ["Story Time", "app:StoryTime"], ["Mini Golf", "app:MiniGolf"], ["Paper Racing", "app:PaperRace"], ["Pen Skills", "app:PenSkills"], ["Snake", "app:Snake"], ["Colour Echo", "app:ColourEcho"], ["Life", "app:Life"], ["Cell Rules", "app:CellRules"], ["Fractals", "app:Fractals"], ["Gear Draw", "app:GearDraw"], ["Pixel Art", "app:PixelArt"]]],
            ["Together", [["Play nearby", "app:Nearby"], ["Party nearby", "app:PartyNearby"], ["Draw Together", "app:DrawTogether"], ["Party Games", "app:PartyGames"]]] ]],
        ["Cards", [
            ["Card games", [["Hearts", "app:Hearts"], ["Crazy Eights", "app:CrazyEights"], ["Gin Rummy", "app:GinRummy"], ["Spades", "app:Spades"], ["Cribbage", "app:Cribbage"], ["Euchre", "app:Euchre"], ["Klaverjas", "app:Klaverjas"], ["Durak", "app:Durak"], ["Sevens", "app:Sevens"], ["Whist", "app:Whist"], ["Scopa", "app:Scopa"]]],
            ["Solitaire", [["Klondike", "app:Solitaire"], ["Spider", "app:Spider"], ["FreeCell", "app:FreeCell"], ["Yukon", "app:Yukon"], ["Forty Thieves", "app:FortyThieves"], ["Canfield", "app:Canfield"], ["Baker's Dozen", "app:BakersDozen"], ["Scorpion", "app:Scorpion"], ["Calculation", "app:Calculation"], ["Beleaguered Castle", "app:BeleagueredCastle"], ["Streets & Alleys", "app:StreetsAlleys"], ["Pyramid", "app:Pyramid"], ["Golf", "app:GolfSolitaire"], ["TriPeaks", "app:TriPeaks"], ["Accordion", "app:Accordion"], ["Clock", "app:ClockSolitaire"]]],
            ["Casino & dice", [["Blackjack", "app:Blackjack"], ["Hold'em", "app:Holdem"], ["Video Poker", "app:VideoPoker"], ["Roulette", "app:Roulette"], ["Craps", "app:Craps"], ["Keno", "app:Keno"], ["Chuck-a-Luck", "app:ChuckALuck"], ["Liar's Dice", "app:LiarsDice"], ["Yacht", "app:Yacht"], ["Farkle", "app:Farkle"], ["Pig", "app:Pig"]]] ]],
        ["Puzzles", [
            ["Number & grid", [["Sudoku", "sudoku"], ["Killer Sudoku", "app:KillerSudoku"], ["Sudoku Variants", "app:SudokuVariants"], ["Kakuro", "app:KakuroGame"], ["Calcudoku", "app:Calcudoku"], ["Futoshiki", "app:Futoshiki"], ["Skyscrapers", "app:Skyscrapers"], ["Nonograms", "app:Nonogram"], ["Binary", "app:Binary"], ["Hitori", "app:Hitori"], ["Star Battle", "app:StarBattle"], ["Tents", "app:Tents"], ["Light Up", "app:LightUp"], ["Bridges", "app:Bridges"], ["Loop", "app:Loop"], ["Slant", "app:Slant"], ["Rectangles", "app:Rectangles"], ["Islands", "app:Islands"], ["Regions", "app:Regions"], ["Logic Grid", "app:LogicGrid"], ["Mines", "app:Mines"]]],
            ["Spatial & colour", [["Box Pusher", "app:BoxPusher"], ["Traffic Jam", "app:TrafficJam"], ["Pipes", "app:PipeFlow"], ["Links", "app:Links"], ["Water Sort", "app:WaterSort"], ["Maze", "app:MazeWalk"], ["Lights Out", "app:LightsOut"], ["2048", "app:Merge2048"], ["Colour Clear", "app:ColourClear"], ["Flood Fill", "app:FloodFill"], ["Knight's Tour", "app:KnightsTour"], ["Eight Queens", "app:EightQueens"], ["Hanoi", "app:Hanoi"], ["Slide Puzzle", "app:SlidePuzzle"], ["Peg Solitaire", "app:PegSolitaire"], ["Mahjong", "app:Mahjong"], ["Code Breaker", "app:CodeBreaker"], ["Memory", "app:Memory"]]] ]],
        ["Words", [
            ["Word games", [["Crossword", "app:Crossword"], ["Five Letters", "app:FiveLetters"], ["Word Hive", "app:WordHive"], ["Word Grid", "app:WordGrid"], ["Word Ladder", "app:WordLadder"], ["Jumble", "app:Jumble"], ["Cryptogram", "app:Cryptogram"], ["Word Chain", "app:WordChain"], ["Ghost", "app:Ghost"], ["Word Search", "app:WordSearch"], ["Hangman", "app:Hangman"]]],
            ["Quiz", [["Trivia", "app:Trivia"]]] ]] ]
    property int appsTab: startPage.indexOf("apps#") === 0 ? parseInt(startPage.split("#")[1]) || 0 : 0
    // The page shown: built-in pages live in their own files (the router table below); apps are loaded by name.
    // Files loaded this way see this file's ids (root, quick, ...) through the context, which is how apps use root.xxx.
    readonly property var pageFiles: ({ apps: "AppsPage", news: "NewsPage", notes: "NotesPage", weather: "WeatherPage", calendar: "CalendarPage",
        sudoku: "SudokuPage", editor: "EditorPage", timer: "TimerPage", calc: "CalcPage", system: "SystemPage", sleep: "SleepScreen",
        reader: "ReaderPage", p2000: "P2000Page" })
    function pageFile(p) {
        if (p.indexOf("app:") === 0) return p.slice(4).split("#")[0]
        var f = pageFiles[p] || "HomePage"
        if (f === "HomePage" && themeInfo.home) return "themes/" + theme + "/" + themeInfo.home.replace(/\.qml$/, "")
        if (f === "AppsPage" && themeInfo.apps) return "themes/" + theme + "/" + themeInfo.apps.replace(/\.qml$/, "")
        return f
    }
    // ── themes: the home screen and the Apps page can come from themes/<id>/ (see docs/themes.md) ──
    //   theme = "newspaper" (the built-in look) or an id from Themes.js; envTheme (RMSHELL_THEME) wins, for screenshots
    readonly property string theme: { var t = envTheme || setting("theme", "newspaper"); return Th.byId(t) ? t : "newspaper" }
    readonly property var themeInfo: Th.byId(theme) || ({})
    readonly property bool themedPage: pageFile(page).indexOf("themes/") === 0 && !themeFailed
    // ── hardware keys (Bluetooth/USB keyboards, page turners; keys.cpp) ──
    // text goes to the on-screen keyboard that is showing; otherwise arrows, Page Up/Down, Space and remote
    // buttons turn pages: apps that page listen with  Connections { target: root; function onPageTurn(d) {…} }
    property var activeKeyboard: null
    signal pageTurn(int dir)              // +1 next, -1 previous
    signal hardKey(string name)           // every named key, for apps that want more (games)
    Connections {
        target: keys
        function onText(ch) {
            root.touch()
            var k = root.activeKeyboard
            if (k && k.visible) k.insertRaw(ch)
            else if (ch === " ") root.pageTurn(1)
        }
        function onActivity() { root.touch() }
        function onKey(name) {
            root.touch()
            if (name === "back") {                // right mouse button / remote back: close the keyboard, else go home
                var kb = root.activeKeyboard
                if (kb && kb.visible) kb.hide(); else if (quick.visible) quick.visible = false; else if (root.page !== "home") root.go("home")
                return
            }
            var k = root.activeKeyboard
            if (k && k.visible) {
                if (name === "backspace") { k.back(); return }
                if (name === "enter") { k.enter(); return }
                if (name === "escape") { k.hide(); return }
                if (name === "left") { k.move(-1); return }        // arrow keys move the text cursor while typing
                if (name === "right") { k.move(1); return }
            }
            root.hardKey(name)
            if (["next", "right", "down", "pagedown"].indexOf(name) >= 0) root.pageTurn(1)
            else if (["prev", "left", "up", "pageup"].indexOf(name) >= 0) root.pageTurn(-1)
            else if (name === "escape" && root.page !== "home") root.go("home")
        }
    }
    property bool themeFailed: false
    function setTheme(id) { themeFailed = false; setSetting("theme", id) }
    Component {
        id: pageHost
        Loader {
            source: root.themeFailed && String(Qt.resolvedUrl(root.pageFile(root.page) + ".qml")).indexOf("/themes/") >= 0
                    ? Qt.resolvedUrl((root.page === "apps" ? "AppsPage" : "HomePage") + ".qml")
                    : Qt.resolvedUrl(root.pageFile(root.page) + ".qml")
            // a broken theme page falls back to the built-in one, so a theme can never lock you out
            onStatusChanged: if (status === Loader.Error && String(source).indexOf("/themes/") >= 0) { console.log("[rmshell] theme page failed: " + source); root.themeFailed = true }
                             else if (status === Loader.Error) console.log("[rmshell] " + (root.page.indexOf("app:") === 0 ? "app" : "page") + " failed: " + root.page)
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

    // ── notes: which note the editor opens ──────────────────────────────────
    property string noteId: startPage.split(":")[1] || ""
    function openNote(id) { noteId = id; go("editor") }

    // ── helpers kept on root for apps (thin wrappers over Format.js / Holidays.js / Sudoku.js / Astro.js) ──
    function rainSummary(steps) { return F.rainSummary(steps, hm) }

    function isoWeek(d) { return F.isoWeek(d) }
    function easter(y) { return H.easter(y) }
    function nthWeekday(y, m, wd, n) { return H.nthWeekday(y, m, wd, n) }
    // Public holidays for the region chosen in Settings (config.json "holidays": nl, uk, us, de, fr, be, ca, au, ie, es, it, at, ch or none)
    function holidays(y) { return H.holidays(sys.config.holidays || "none", y) }
    function sameDay(a, b) { return F.sameDay(a, b) }

    // ── timer (state lives on root so a running countdown survives leaving the page) ──
    property int tmTotal: 25 * 60
    property int tmRem: 25 * 60            // seconds left (while paused, or as of the last tick)
    property double tmEnd: 0               // ms timestamp the countdown ends at (while running)
    property bool tmRunning: false

    // ── sudoku (state lives on root so it survives leaving the page) ────────
    property var sdkSol: []
    property var sdkGiven: []
    property var sdkVal: []
    property var sdkWrong: []
    property int sdkSel: -1
    property int sdkHints: 0                 // hints taken on the current board (kept when the page is left)
    property int sdkLevel: 1
    property var sdkNotes: []                // pencil marks: one bitmask per cell
    property bool sdkNotesOn: false          // digit input writes notes instead of numbers
    // t: "Easy"
    // t: "Medium"
    // t: "Hard"
    readonly property var sdkLevels: [["Easy", 40], ["Medium", 32], ["Hard", 27]]
    // the board is saved (data/sudoku.json) a moment after every change, so a restart or an update keeps the game
    function sdkSave() {
        if (sdkSol.length !== 81) return
        sys.writeData("sudoku", JSON.stringify({ sol: sdkSol, given: sdkGiven, val: sdkVal, notes: sdkNotes, hints: sdkHints, level: sdkLevel }))
    }
    function sdkLoad() {                         // true when a saved game was restored
        try {
            var o = JSON.parse(sys.readData("sudoku") || "null")
            var ok = function (a) { return Array.isArray(a) && a.length === 81 }
            if (!o || !ok(o.sol) || !ok(o.given) || !ok(o.val)) return false
            sdkLevel = o.level >= 0 && o.level < sdkLevels.length ? o.level : 1
            sdkSol = o.sol; sdkGiven = o.given; sdkVal = o.val; sdkWrong = []; sdkSel = -1
            sdkHints = o.hints || 0; sdkNotes = ok(o.notes) ? o.notes : new Array(81).fill(0)
            return true
        } catch (e) { return false }
    }
    Timer { id: sdkSaveT; interval: 800; onTriggered: root.sdkSave() }
    onSdkValChanged: sdkSaveT.restart()
    onSdkNotesChanged: sdkSaveT.restart()
    onSdkHintsChanged: sdkSaveT.restart()
    function sdkNew() {
        var g = Sudoku.generate(sdkLevels[sdkLevel][1])
        sdkSol = g.sol; sdkGiven = g.puz; sdkVal = g.puz.slice(); sdkWrong = []; sdkSel = -1; sdkHints = 0
        sdkNotes = root.setting("games.sudoku.autoNotes", false) === true ? Sudoku.candidates(g.puz) : new Array(81).fill(0)
    }
    function sdkPut(i, v) {                      // set cell i (pen input); preset cells can't be changed
        if (i < 0 || i > 80 || sdkGiven[i]) return
        if (v === 0 && !sdkVal[i] && sdkNotes[i]) { var z = sdkNotes.slice(); z[i] = 0; sdkNotes = z; return }   // Del on an empty cell clears its notes
        var a = sdkVal.slice(); a[i] = v; sdkVal = a; sdkWrong = []
        if (v > 0) sdkNotes = Sudoku.dropNotes(sdkNotes, i, v)
        else if (sdkNotes[i]) { var n = sdkNotes.slice(); n[i] = 0; sdkNotes = n }
    }
    function sdkNote(i, v) {                     // toggle candidate v in empty cell i
        if (i < 0 || i > 80 || sdkGiven[i] || sdkVal[i] || v < 1) return
        var n = sdkNotes.length === 81 ? sdkNotes.slice() : new Array(81).fill(0)
        n[i] ^= 1 << v; sdkNotes = n; sdkWrong = []
    }
    function sdkSet(v) { sdkPut(sdkSel, v) }
    function sdkSolved() { return Sudoku.solved(sdkVal, sdkSol) }

    // ── quick settings: swipe down from the top-right corner ────────────────
    MouseArea {
        id: quickSwipe
        z: 900
        visible: !quick.visible && root.page !== "sleep" && root.page !== "editor" && root.page !== "app:Doom" && root.page !== "app:Gameboy" && root.page !== "app:NES" && root.page !== "app:GameGear"
        x: root.width - 360; y: 0; width: 360; height: 46
        property real y0: 0
        onPressed: function (m) { y0 = m.y }
        onReleased: function (m) { if (m.y - y0 > 60) { root.touch(); quick.open() } }
    }
    // ── low battery: a warning at 10% and 5% (once each per discharge, over any app), and at 2% a last
    // message followed by the sleep screen, so the tablet never just dies on a frozen app ──
    property int batWarned: 100            // lowest level warned about since the last charge
    property bool batCritical: false       // the 2% shutdown has been shown
    property int batAlert: 0               // level of the warning on screen (0 = none)
    function batteryCheck() {
        var b = sys.battery
        if (b < 0) return
        if (sys.charging || b > 15) { batWarned = 100; batCritical = false; if (sys.charging) batAlert = 0; return }
        if (b <= 2 && !batCritical) { batCritical = true; batWarned = 5; batAlert = 2; batSleepT.restart() }
        else if (b <= 5 && batWarned > 5) { batWarned = 5; batAlert = 5 }
        else if (b <= 10 && batWarned > 10) { batWarned = 10; batAlert = 10 }
    }
    Connections { target: sys; function onStatusChanged() { root.batteryCheck() } }
    Timer { interval: 2500; running: true; onTriggered: root.batteryCheck() }   // the level at start-up (no status change announces it)
    Timer { interval: 60 * 1000; repeat: true; running: root.page === "editor"; onTriggered: sys.pollBattery() }   // refresh() does not run in the editor
    Timer { id: batSleepT; interval: 6000; onTriggered: { if (root.batAlert === 2) { root.batAlert = 0; root.goSleep() } } }
    Rectangle {
        id: batBox; z: 950; visible: root.batAlert > 0 && root.page !== "sleep"
        anchors.fill: parent; color: "white"
        MouseArea { anchors.fill: parent; onClicked: {} }
        Rectangle {
            anchors.centerIn: parent; width: 780; height: batCol.height + 100; color: "white"; border.width: 4; border.color: "black"; radius: 18
            Column {
                id: batCol; anchors.centerIn: parent; width: 680; spacing: 26
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold
                       text: root.batAlert === 2 ? root.t("Battery almost empty") : root.t("Battery low") }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(110); font.weight: Font.Bold; text: sys.battery + "%" }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(34)
                       text: root.batAlert === 2 ? root.t("Going to sleep to protect your work. Plug in the charger.") : root.t("Plug in the charger soon. At 2% the tablet goes to sleep.") }
                Rectangle {
                    visible: root.batAlert !== 2; width: parent.width; height: 100; radius: 14; color: "black"
                    Text { anchors.centerIn: parent; text: root.t("OK"); color: "white"; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.batAlert = 0 } }
                }
            }
        }
    }
    // a file arrived over Bluetooth (a phone shared a picture): a short note at the top
    Rectangle {
        id: btNote; z: 900; visible: false
        anchors.horizontalCenter: parent.horizontalCenter; y: 24; width: 860; height: 88; radius: 16; color: "black"
        property string file: ""
        Text { anchors.centerIn: parent; width: 820; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter; color: "white"
               font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; text: root.t("Received over Bluetooth: %1", btNote.file) }
        MouseArea { anchors.fill: parent; onClicked: btNote.visible = false }
        Timer { id: btNoteT; interval: 6000; onTriggered: btNote.visible = false }
        Connections { target: bt; function onFileReceived(path) { btNote.file = path.split("/").pop(); btNote.visible = true; btNoteT.restart() } }
    }
    // mouse cursor (keys.cpp): an arrow with a white edge so it shows on black and on white
    Canvas {
        z: 2000; width: 30; height: 44; visible: keys.cursorShown
        x: keys.cursorX; y: keys.cursorY
        onPaint: {
            var c = getContext("2d"); c.reset()
            c.beginPath(); c.moveTo(2, 2); c.lineTo(2, 36); c.lineTo(11, 28); c.lineTo(17, 41); c.lineTo(23, 38); c.lineTo(17, 26); c.lineTo(28, 26); c.closePath()
            c.fillStyle = "black"; c.fill(); c.lineWidth = 3; c.strokeStyle = "white"; c.stroke()
        }
    }
    Loader { id: quickL; z: 1000; anchors.fill: parent; source: "QuickSettings.qml" }   // the swipe-down overlay (opened with quick.open())
    readonly property var quick: quickL.item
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
