import QtQuick
// Settings: home location (city search via Open-Meteo geocoding), home screen panels,
// public holidays, display currency, and the Netherlands-only 112 module.
// Everything is saved in /home/root/rmshell/config.json via sys.setConfig().
Item {
    id: st
    property bool searching: false
    property var results: []
    property string msg: ""
    property bool needRestart: false
    readonly property var cfg: sys.config
    readonly property bool hasLocation: cfg.location && (cfg.location.lat !== 0 || cfg.location.lon !== 0)

    function save(part, note) { sys.setConfig(part); msg = note || "Saved" }
    function search() {
        var q = kb.text.trim()
        if (!q) return
        searching = false; results = []; msg = "Searching…"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            try { st.results = (JSON.parse(x.responseText).results || []).slice(0, 6) } catch (e) { st.results = [] }
            st.msg = st.results.length ? "Tap your city" : x.status === 200 ? "No place found with that name" : "Could not reach the geocoder. Check Wi-Fi."
        }
        x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&format=json&name=" + encodeURIComponent(q))
        x.send()
    }
    function pick(r) {
        var tzChanged = r.timezone && r.timezone !== cfg.timezone
        // two decimals (about 1 km) is plenty for weather and the sky, and keeps your exact address out of the file
        sys.setConfig({ location: { name: r.name, lat: Math.round(r.latitude * 100) / 100, lon: Math.round(r.longitude * 100) / 100 },
                        timezone: r.timezone || cfg.timezone })
        results = []; kb.text = ""
        live.refreshWeather(); live.refreshRain()
        if (tzChanged) needRestart = true
        msg = "Location set to " + r.name + (tzChanged ? ". Restart the launcher to switch the clock to " + r.timezone + "." : ".")
    }

    AppHeader { id: hd; title: "Settings"; note: "CONFIG.JSON" }

    // ── location ──
    Item {
        id: locBox; y: hd.y + hd.height + 10; width: 858; height: 150
        Caps { text: "HOME LOCATION"; color: "#777"; font.pixelSize: 18 }
        Serif { y: 28; width: 560; elide: Text.ElideRight; font.pixelSize: 46; font.weight: Font.DemiBold
                text: st.hasLocation ? st.cfg.location.name || "Unnamed place" : "Not set"; color: st.hasLocation ? "black" : root.accent }
        Serif { y: 90; font.pixelSize: 24; color: "#666"
                text: st.hasLocation ? st.cfg.location.lat.toFixed(2) + ", " + st.cfg.location.lon.toFixed(2) + "  ·  " + st.cfg.timezone : "Weather, sky and air quality need a location" }
        Btn { anchors.right: parent.right; y: 24; width: 260; label: st.searching ? "Cancel" : "Change"; filled: !st.hasLocation
              onClicked: { st.searching = !st.searching; st.results = []; st.msg = st.searching ? "Type a city, then Send" : "" } }
    }

    // search results (while searching)
    Column {
        visible: st.searching || st.results.length > 0; y: locBox.y + locBox.height; width: 858; spacing: 0
        Serif { width: 858; height: 56; font.pixelSize: 34; font.weight: Font.DemiBold; verticalAlignment: Text.AlignVCenter
                text: kb.text.length ? kb.text : "City name…"; color: kb.text.length ? "black" : "#aaa" }
        Repeater {
            model: st.results
            Item { width: 858; height: 84
                Rectangle { width: 858; height: 1; color: "#ccc" }
                Serif { x: 10; y: 10; font.pixelSize: 36; font.weight: Font.DemiBold; text: modelData.name }
                Serif { x: 10; y: 50; font.pixelSize: 22; color: "#666"
                        text: [modelData.admin1, modelData.country].filter(function(v) { return !!v }).join(", ") + "  ·  " + (modelData.timezone || "") }
                MouseArea { anchors.fill: parent; onClicked: st.pick(modelData) } }
        }
    }

    // ── preferences (hidden while searching, the keyboard needs the room) ──
    Column {
        visible: !st.searching && st.results.length === 0
        y: locBox.y + locBox.height + 6; width: 858; spacing: 22
        Repeater {
            model: [
                { label: "HOME · TOP PANEL", key: "top", opts: [["headlines", "Headlines"], ["forecast", "Forecast"], ["models", "AI models"]] },
                { label: "HOME · BOTTOM PANEL", key: "bottom", opts: [["today", "Today"]].concat(st.cfg.nl112 ? [["nearby112", "112 Nearby"]] : []) },
                { label: "PUBLIC HOLIDAYS", key: "holidays", opts: [["none", "None"], ["uk", "UK"], ["us", "US"], ["nl", "NL"], ["de", "DE"]] },
                { label: "CURRENCY (MARKETS)", key: "currency", opts: [["eur", "€ EUR"], ["usd", "$ USD"], ["gbp", "£ GBP"]] }
            ]
            Column {
                width: 858; spacing: 8
                readonly property var row: modelData
                readonly property string cur: row.key === "top" || row.key === "bottom" ? (st.cfg.home ? st.cfg.home[row.key] : "") : st.cfg[row.key]
                Caps { text: parent.row.label; color: "#777"; font.pixelSize: 18 }
                Row {
                    spacing: 10
                    Repeater {
                        model: parent.parent.row.opts
                        Btn {
                            readonly property var r: parent.parent.row
                            width: Math.min(274, (858 - 10 * (r.opts.length - 1)) / r.opts.length); height: 80; size: 26
                            label: modelData[1]; filled: parent.parent.cur === modelData[0]
                            onClicked: {
                                var part = {}
                                if (r.key === "top" || r.key === "bottom") { var h = JSON.parse(JSON.stringify(st.cfg.home || {})); h[r.key] = modelData[0]; part.home = h }
                                else part[r.key] = modelData[0]
                                st.save(part, modelData[1] + " saved")
                            }
                        }
                    }
                }
            }
        }
        Column {
            width: 858; spacing: 8
            Caps { text: "NETHERLANDS ONLY · 112 NEARBY"; color: "#777"; font.pixelSize: 18 }
            Row { spacing: 10
                Btn { width: 274; height: 80; size: 26; label: st.cfg.nl112 ? "On" : "Off"; filled: st.cfg.nl112
                      onClicked: { var on = !st.cfg.nl112, part = { nl112: on }
                                   if (!on && st.cfg.home && st.cfg.home.bottom === "nearby112") part.home = { top: st.cfg.home.top, bottom: "today" }
                                   st.save(part, on ? "112 Nearby shown (needs p2000.conf, see docs)" : "112 Nearby hidden") } }
                Serif { width: 560; height: 80; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; font.pixelSize: 22; color: "#666"
                        text: "Emergency service alerts (P2000) near your home. Needs the collector set up with p2000.conf." } }
        }
    }

    Serif { id: info; visible: !st.searching || st.msg !== ""; y: st.searching ? kb.y - 60 : 1290; width: 858; horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap; font.pixelSize: 28; color: "#555"; text: st.msg }
    Btn { visible: st.needRestart && !st.searching; y: 1350; anchors.horizontalCenter: parent.horizontalCenter; width: 420; label: "Restart launcher"; filled: true
          onClicked: sys.restartLauncher() }

    Keyboard { id: kb; visible: st.searching; anchors.bottom: parent.bottom; onEnter: st.search(); onHide: st.searching = false }
}
