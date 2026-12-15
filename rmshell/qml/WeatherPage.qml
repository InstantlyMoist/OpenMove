import QtQuick
Item {
    id: wp
    // places: home first, then the extras from config "weather.places"; other places are fetched on demand (live.fetchPlace)
    readonly property var cfg: sys.config
    readonly property var places: {
        var l = cfg.location, h = [{ name: l && l.name ? l.name : root.t("Home"), lat: l ? l.lat : 0, lon: l ? l.lon : 0 }]
        return h.concat(cfg.weather && cfg.weather.places ? cfg.weather.places : [])
    }
    property int sel: 0
    property var cache: ({})      // "lat,lon" -> { w, t }
    property string err: ""
    property bool loading: false
    readonly property var cur: places[Math.min(sel, places.length - 1)]
    readonly property string curKey: cur.lat + "," + cur.lon
    property var w: sel === 0 ? root.wxData : (cache[curKey] ? cache[curKey].w : ({}))
    readonly property bool addable: places.length < 6 && cfg.location && (cfg.location.lat !== 0 || cfg.location.lon !== 0)
    readonly property bool has: w.temp !== undefined
    function load() {
        err = ""
        if (sel === 0) return
        var c = cache[curKey]
        if (c && Date.now() - c.t < 15 * 60 * 1000) return
        loading = true; live.fetchPlace(cur.lat, cur.lon)
    }
    function pick(i) { sel = i; load() }
    onPlacesChanged: if (sel >= places.length) pick(0)
    Connections {
        target: live
        function onPlaceWeather(lat, lon, d) {
            if (lat + "," + lon !== wp.curKey) return   // the user moved on
            wp.loading = false
            if (d.temp === undefined) { wp.err = wp.has ? root.t("Could not refresh. Showing the last data.") : root.t("Could not load the weather. Check Wi-Fi."); return }
            var c = wp.cache; c[wp.curKey] = { w: d, t: Date.now() }; wp.cache = c
            wp.err = ""
        }
    }
    // condition texts come from C++ (live.cpp weatherText):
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
    // rain summaries come from Format.js rainSummary:
    // t: "No radar data"
    // t: "Dry for the next 2 hours"
    // t: "Rain for the next 2 hours"
    // t: "Raining · dry from %1"
    // t: "Rain from %1"
    Header { id: wh; title: root.t("Weather") }
    // place switcher (only when there are extra places)
    Flow {
        id: tabs
        anchors.top: wh.bottom; anchors.topMargin: wp.places.length > 1 || wp.addable ? 6 : 0; width: 858; spacing: 10
        Repeater {
            model: wp.places.length > 1 ? wp.places : []
            Btn { width: (858 - 20) / 3; height: 68; size: 26; label: modelData.name; filled: wp.sel === index; onClicked: wp.pick(index) }
        }
        Btn { visible: wp.addable; width: wp.places.length > 1 ? (858 - 20) / 3 : 200; height: 68; size: 26; label: wp.places.length > 1 ? "+" : root.t("+ Place"); onClicked: root.go("app:Settings#Region") }
    }
    Text {
        visible: !wp.has; anchors.top: tabs.bottom; anchors.topMargin: 40; width: 858; wrapMode: Text.WordWrap
        text: wp.sel > 0 ? (wp.loading ? root.t("Loading…") : wp.err) : root.t("No weather yet. Set your location in Settings and connect to Wi-Fi.")
        font.family: root.serif; font.pixelSize: root.fs(40); color: "#555"
    }
    Row {
        id: nowRow
        visible: wp.has
        anchors.top: tabs.bottom; anchors.topMargin: 10; spacing: 30
        Text { text: root.temp(wp.w.temp); font.family: root.serif; font.pixelSize: root.fs(170); font.weight: Font.DemiBold; height: 180
               color: wp.w.temp !== undefined ? root.tempColor(wp.w.temp) : "black" }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Text { text: root.t(wp.w.text || ""); font.family: root.serif; font.pixelSize: root.fs(48) }
            Caps { text: root.t("FEELS %1   WIND %2", root.temp(wp.w.feels), root.caps(root.speed(wp.w.wind))); color: "#555" }
            Caps { text: root.t("H %1   L %2", root.temp(wp.w.high), root.temp(wp.w.low)) + "   ↑ " + root.hm(wp.w.sunrise) + "   ↓ " + root.hm(wp.w.sunset); color: "#555" }
        }
    }
    Text { id: errMsg; visible: wp.has && wp.sel > 0 && wp.err !== ""; anchors.top: nowRow.bottom; width: 858; height: visible ? 36 : 0; elide: Text.ElideRight
           text: wp.err; font.family: root.serif; font.pixelSize: root.fs(24); color: root.accent }
    Item {
        id: rainBox
        anchors.top: errMsg.bottom; anchors.topMargin: (wp.w.rain2h || []).length ? 24 : 0; width: 858; height: (wp.w.rain2h || []).length ? 230 : 0
        visible: wp.has && (wp.w.rain2h || []).length > 0
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 14; text: root.t("RAIN · NEXT 2 HOURS") }
        Text { y: 10; anchors.right: parent.right; text: root.t(root.rainSummary(wp.w.rain2h)); font.family: root.serif; font.pixelSize: root.fs(28); color: root.accent }
        readonly property int rn: Math.max(1, (wp.w.rain2h || []).length)
        Row {
            y: 56; height: 130; spacing: 4
            Repeater {
                model: wp.w.rain2h || []
                Item {
                    width: (858 - 4 * (rainBox.rn - 1)) / rainBox.rn; height: 130
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width
                                height: Math.max(2, 130 * Math.min(1, Math.sqrt(modelData.mmh / 8))); color: modelData.mmh >= 2 ? root.blue : modelData.mmh >= 0.1 ? "#6fa3e0" : "#ccc" }
                }
            }
        }
        Repeater {
            model: (wp.w.rain2h || []).length ? [0, 1, 2, 3, 4] : []
            Caps { y: 196; x: index === 4 ? 858 - width : index * 858 / 4 - (index ? width / 2 : 0)
                   text: root.hm(wp.w.rain2h[Math.round(modelData * (rainBox.rn - 1) / 4)].time); font.pixelSize: root.fs(18); color: "#777" }
        }
    }
    Item {
        id: hours
        visible: wp.has
        anchors.top: rainBox.bottom; anchors.topMargin: 18; width: 858; height: 250
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 14; text: root.t("NEXT 12 HOURS") }
        Row {
            y: 56
            Repeater {
                model: wp.w.hourly || []
                Column {
                    width: 858 / 12; spacing: 6
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.hourLabel(modelData.hour); font.pixelSize: root.fs(18); color: "#777" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.temp(modelData.temp); font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
                    Item {
                        width: parent.width; height: 70
                        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 22
                                    height: Math.max(2, 70 * modelData.rain / 100); color: modelData.rain >= 50 ? root.blue : "#8fb6e6" }
                    }
                    Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain + "%"; font.pixelSize: root.fs(18); color: "#555" }
                }
            }
        }
    }
    Item {
        visible: wp.has
        anchors.top: hours.bottom; anchors.topMargin: 18; width: 858; height: 520
        Rectangle { width: parent.width; height: 3; color: "black" }
        Caps { y: 14; text: root.t("7 DAYS") }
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
                           text: index === 0 ? root.t("Today") : root.fmtDate(new Date(modelData.date + "T12:00"), "dddd")
                           font.family: root.serif; font.pixelSize: root.fs(32); font.weight: index === 0 ? Font.DemiBold : Font.Normal }
                    Text { x: 160; anchors.verticalCenter: parent.verticalCenter; width: 250; elide: Text.ElideRight
                           text: root.t(modelData.text); font.family: root.sans; font.pixelSize: root.fs(22); color: "#444" }
                    Caps { x: 420; anchors.verticalCenter: parent.verticalCenter; text: modelData.rain + "%"; color: modelData.rain >= 50 ? root.blue : "#666"; font.pixelSize: root.fs(18) }
                    Text { x: 500; anchors.verticalCenter: parent.verticalCenter; width: 56; horizontalAlignment: Text.AlignRight
                           text: root.temp(modelData.low); font.family: root.sans; font.pixelSize: root.fs(24); color: "#777" }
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
                           text: root.temp(modelData.high); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold }
                }
            }
        }
    }
}
