import QtQuick
// Settings › Home screen. Four sub-tabs: Panels, Masthead, Apps (the nine favourite tiles), Sleep screen.
// Everything lives under "home." in config.json; the defaults reproduce the stock home screen.
// Screenshot hook: "app:Settings#Home#sleep" opens a sub-tab directly.
import "Pictures.js" as Pic
Column {
    id: sh
    width: 858; spacing: 22
    property string tab: ["panels", "mast", "apps", "sleep"].indexOf(root.page.split("#")[2]) >= 0 ? root.page.split("#")[2] : "panels"

    Button { width: 858; size: 30; label: "Theme: " + (root.themeInfo.name || "Newspaper") + "  ›"; onClicked: root.go("app:Themes") }
    Button { width: 858; size: 30; label: "Fonts & text size: " + root.serif + " · " + root.sans + "  ›"; onClicked: root.go("app:Fonts") }
    Row {
        spacing: 12
        Repeater {
            model: [["panels", "Panels"], ["mast", "Masthead"], ["apps", "Apps"], ["sleep", "Sleep"]]
            Btn { width: 205; height: 80; size: 26; label: modelData[1]; filled: sh.tab === modelData[0]
                  onClicked: { root.touch(); sh.tab = modelData[0] } }
        }
    }

    // ── Panels ──────────────────────────────────────────────────────────────
    Column {
        visible: sh.tab === "panels"
        width: 858; spacing: 22
        SetChoice { label: "TOP PANEL"; path: "home.top"; dflt: "headlines"
                    options: [["headlines", "Headlines"], ["forecast", "Forecast"], ["models", "AI models"], ["notebooks", "Notebooks"], ["none", "None"]] }
        SetChoice { label: "HEADLINES SHOWN"; path: "home.headlineCount"; dflt: 4
                    options: [[1, "1"], [2, "2"], [3, "3"], [4, "4"]]
                    note: "In the Headlines panel. Fewer leaves more room for the panel below." }
        SetChoice { label: "BOTTOM PANEL"; path: "home.bottom"; dflt: "today"
                    options: [["today", "Today"], ["notebooks", "Notebooks"]].concat(root.setting("nl112", false) ? [["nearby112", "112 Nearby"]] : []).concat([["none", "None"]]) }
        Caps { text: "TODAY PANEL SHOWS"; color: "#777"; font.pixelSize: root.fs(18) }
        SetToggle { label: "NEXT HOLIDAY"; path: "home.todayHoliday"; dflt: true }
        SetToggle { label: "SHOPPING LIST"; path: "home.todayShopping"; dflt: true }
        SetToggle { label: "HABITS"; path: "home.todayHabits"; dflt: true }
        SetToggle { label: "QUOTE OF THE DAY"; path: "home.todayQuote"; dflt: true }
        SetToggle { label: "FRONT LIGHT STRIP"; path: "home.showLight"; dflt: true
                    note: "The row of ten segments under the masthead." }
        SetToggle { label: "TILE NUMBERS AND ARROWS"; path: "home.tileNumbers"; dflt: true }
    }

    // ── Masthead ────────────────────────────────────────────────────────────
    Column {
        visible: sh.tab === "mast"
        width: 858; spacing: 22
        SetChoice { label: "CLOCK STYLE"; path: "home.clockStyle"; dflt: "big"
                    options: [["big", "Big clock"], ["compact", "Compact"]]
                    note: "Compact makes the black masthead shorter, so more fits below it." }
        SetToggle { label: "WEATHER"; path: "home.showWeather"; dflt: true }
        SetToggle { label: "SUNRISE AND SUNSET"; path: "home.showSun"; dflt: true }
        SetToggle { label: "DAYLIGHT BAR"; path: "home.showDaylight"; dflt: true
                    note: "The day in half hours: tall bars are daylight." }
        Caps { text: "STATUS LINE"; color: "#777"; font.pixelSize: root.fs(18) }
        SetToggle { label: "BATTERY"; path: "home.showBattery"; dflt: true }
        SetToggle { label: "NETWORK"; path: "home.showNetwork"; dflt: true }
        SetToggle { label: "DAY OF THE YEAR"; path: "home.showDayOfYear"; dflt: true }
        SetToggle { label: "MOON PHASE"; path: "home.showMoon"; dflt: true }
    }

    // ── Apps: the nine tiles ────────────────────────────────────────────────
    Column {
        id: fav
        visible: sh.tab === "apps"
        width: 858; spacing: 16
        property int sel: 0                  // slot being edited
        property int ptab: 0                 // category tab in the picker
        property int ppage: 0
        readonly property int perPage: 12
        readonly property var favs: root.homeApps.map(function (a) { return [a.label, a.page] })
        readonly property var items: pool(ptab)
        readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
        function pool(t) {
            var out = t === 0 ? [["All apps", "apps"]] : [], secs = root.appTabs[t][1]
            for (var i = 0; i < secs.length; i++) for (var j = 0; j < secs[i][1].length; j++) out.push(secs[i][1][j])
            return out
        }
        function put(item) {                 // an app already on another tile swaps places with this one
            var f = favs.slice(), cur = f[sel], j = -1
            for (var i = 0; i < f.length; i++) if (f[i][1] === item[1]) j = i
            if (j >= 0 && j !== sel) f[j] = cur
            f[sel] = [item[0], item[1]]
            root.setSetting("home.favourites", f)
        }
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
                text: "The nine tiles on the home screen. Tap a tile, then tap the app that should go there. Picking an app that is already on another tile swaps the two." }
        Grid {
            columns: 3; spacing: 10
            Repeater {
                model: 9
                Btn { width: 274; height: 76; size: 22
                      label: (index + 1) + "  " + fav.favs[index][0]; filled: fav.sel === index
                      onClicked: { root.touch(); fav.sel = index } }
            }
        }
        Caps { text: "PUT ON TILE " + (fav.sel + 1); color: "#777"; font.pixelSize: root.fs(18) }
        Row {
            spacing: 6
            Repeater {
                model: root.appTabs
                Btn { width: (858 - 5 * 6) / 6; height: 76; size: 22; label: modelData[0]; filled: fav.ptab === index
                      onClicked: { root.touch(); fav.ptab = index; fav.ppage = 0 } }
            }
        }
        Grid {
            columns: 2; spacing: 10
            Repeater {
                model: fav.items.slice(fav.ppage * fav.perPage, (fav.ppage + 1) * fav.perPage)
                Btn { width: 424; height: 76; size: 24; label: modelData[0]
                      filled: fav.favs[fav.sel][1] === modelData[1]
                      dim: fav.favs[fav.sel][1] !== modelData[1] && fav.favs.some(function (f) { return f[1] === modelData[1] })
                      onClicked: { root.touch(); fav.put(modelData) } }
            }
        }
        Row {
            spacing: 12
            Btn { width: 200; height: 76; size: 26; label: "‹ Prev"; dim: fav.ppage === 0
                  onClicked: if (fav.ppage > 0) fav.ppage-- }
            Text { width: 234; height: 76; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: (fav.ppage + 1) + " / " + fav.pages; font.family: root.serif; font.pixelSize: root.fs(30) }
            Btn { width: 200; height: 76; size: 26; label: "Next ›"; dim: fav.ppage >= fav.pages - 1
                  onClicked: if (fav.ppage < fav.pages - 1) fav.ppage++ }
        }
        Btn { width: 858; height: 76; size: 24; label: "Reset the nine tiles to the defaults"
              onClicked: root.setSetting("home.favourites", root.apps.map(function (a) { return [a.label, a.page] })) }
    }

    // ── Sleep screen ────────────────────────────────────────────────────────
    Column {
        visible: sh.tab === "sleep"
        width: 858; spacing: 26
        id: slp
        readonly property string mode: root.setting("home.sleepScreen", "headlines")
        readonly property bool picMode: mode === "picture" || mode === "pictures"
        SetChoice { label: "SLEEP SCREEN SHOWS"; path: "home.sleepScreen"; dflt: "headlines"
                    options: [["headlines", "Headlines"], ["clock", "Big clock"], ["quote", "Quote"], ["minimal", "Minimal"], ["today", "Today"]]
                    note: slp.picMode ? "" : "What stays on the glass while the tablet sleeps. It is drawn once, so the time shown is the time you went to sleep." }
        SetChoice { label: "OR A PICTURE"; path: "home.sleepScreen"; dflt: "headlines"
                    options: [["picture", "One picture"], ["pictures", "All, in turn"]]
                    note: slp.picMode ? "One picture: the one with the tick below. All, in turn: a different picture each time the tablet sleeps. It fills the screen, in colour, with the time and battery in a small label." : "" }
        SetChoice { visible: slp.mode === "headlines"; label: "HEADLINES ON THE SLEEP SCREEN"; path: "home.sleepCount"; dflt: 5
                    options: [[3, "3"], [5, "5"], [8, "8"]] }

        // ── the pictures: tap one to use it; Delete removes the one with the heavy border ──
        Column {
            id: pk
            width: 858; spacing: 14
            readonly property var all: web.pictures
            readonly property int perPage: 8
            property int pg: 0
            readonly property int pages: Pic.pageCount(all.length, perPage)
            readonly property var shown: Pic.pageOf(all, pg, perPage)
            readonly property string chosen: Pic.choose("picture", all, root.setting("home.sleepPicture", ""), "")
            property bool confirm: false
            onAllChanged: { if (pg > pages - 1) pg = pages - 1; confirm = false }
            Component.onCompleted: pg = Math.max(0, Math.floor(all.indexOf(chosen) / perPage))   // open on the page with the tick
            Caps { text: "PICTURES" + (pk.all.length ? "  ·  " + pk.all.length : ""); color: "#777"; font.pixelSize: root.fs(18) }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
                    text: (pk.all.length ? "" : "No pictures yet. ") + "Send pictures from your phone: Settings › Phone page, or over Bluetooth." }
            Grid {
                visible: pk.all.length > 0
                columns: 4; spacing: 12
                Repeater {
                    model: pk.shown
                    Rectangle {
                        width: (858 - 3 * 12) / 4; height: 240
                        readonly property bool cur: modelData === pk.chosen
                        color: "#eee"; border.color: "black"; border.width: cur ? 7 : 1
                        Image { anchors.fill: parent; anchors.margins: parent.border.width; fillMode: Image.PreserveAspectCrop
                                asynchronous: false; autoTransform: true; sourceSize: Qt.size(200, 240); source: web.pictureUrl(modelData) }
                        Rectangle { visible: parent.cur; x: 7; y: 7; width: 48; height: 48; radius: 24; color: "black"
                                    Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: root.fs(30); font.weight: Font.Bold } }
                        MouseArea { anchors.fill: parent
                                    onClicked: { root.touch(); pk.confirm = false; root.setSetting("home.sleepPicture", modelData)
                                                 if (!slp.picMode) root.setSetting("home.sleepScreen", "picture") } }
                    }
                }
            }
            Row {
                visible: pk.pages > 1
                spacing: 12
                Btn { width: 200; height: 76; size: 26; label: "‹ Prev"; dim: pk.pg === 0
                      onClicked: if (pk.pg > 0) { root.touch(); pk.pg-- } }
                Text { width: 234; height: 76; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                       text: (pk.pg + 1) + " / " + pk.pages; font.family: root.serif; font.pixelSize: root.fs(30) }
                Btn { width: 200; height: 76; size: 26; label: "Next ›"; dim: pk.pg >= pk.pages - 1
                      onClicked: if (pk.pg < pk.pages - 1) { root.touch(); pk.pg++ } }
            }
            Btn { visible: pk.chosen !== ""; width: 858; height: 76; size: 24
                  filled: pk.confirm
                  label: pk.confirm ? "Tap again to delete it" : "Delete the picked picture"
                  onClicked: { root.touch()
                               if (!pk.confirm) { pk.confirm = true; return }
                               pk.confirm = false; web.removePicture(pk.chosen) } }
        }
    }
}
