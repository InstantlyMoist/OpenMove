import QtQuick
Item {
    id: mk
    readonly property color up: "#178a3c"
    readonly property color down: root.accent
    readonly property var stable: ["usdt", "usdc", "dai", "usde", "usds", "fdusd", "pyusd", "tusd", "usd1", "busd", "figr_heloc", "steth", "wbtc", "wsteth", "weth", "wbeth", "cbbtc"]
    readonly property var coins: feed.data && feed.data.length ? feed.data.filter(function(c) { return stable.indexOf(c.symbol) < 0 && !/^usd/.test(c.symbol) }).slice(0, 10) : []
    function tone(x) { return Math.abs(x || 0) < 0.05 ? "#888" : x < 0 ? down : up }
    property var sel: null                         // coin object from the list when zoomed in
    property int range: 1
    // t: "1D"
    // t: "7D"
    // t: "30D"
    // t: "90D"
    // t: "1Y"
    readonly property var ranges: [["1D", 1], ["7D", 7], ["30D", 30], ["90D", 90], ["1Y", 365]]
    // display currency from Settings (config.json "currency": eur, usd, gbp, ...)
    readonly property string cur: (sys.config.currency || "eur").toLowerCase()
    readonly property string sym: ({ eur: "€", usd: "$", gbp: "£", jpy: "¥", chf: "CHF", cad: "C$", aud: "A$" })[cur] || cur.toUpperCase()
    function fmt(x) {
        if (x === undefined || x === null) return "–"
        return sym + " " + (x >= 1000 ? Math.round(x).toLocaleString(Qt.locale(), "f", 0) : x >= 1 ? x.toLocaleString(Qt.locale(), "f", 2) : x.toPrecision(3))
    }
    function big(x) {
        if (!x) return "–"
        return x >= 1e12 ? sym + " " + (x / 1e12).toFixed(2) + " T" : x >= 1e9 ? sym + " " + (x / 1e9).toFixed(1) + " B"
             : x >= 1e6 ? sym + " " + (x / 1e6).toFixed(1) + " M" : fmt(x)
    }
    function pct(x) { return x === undefined || x === null ? "–" : (x >= 0 ? "+" : "−") + Math.abs(x).toFixed(1) + "%" }
    function firstSentences(t, n) { t = (t || "").replace(/<[^>]+>/g, "").replace(/\s+/g, " "); var m = t.match(/[^.!?]+[.!?]+/g) || [t]; return m.slice(0, n).join("").trim() }
    Net { id: feed; cacheName: "markets"
          url: "https://api.coingecko.com/api/v3/coins/markets?vs_currency=" + mk.cur + "&order=market_cap_desc&per_page=25&sparkline=true&price_change_percentage=1h,24h,7d" }
    Net { id: chart; cacheName: "" }
    Net { id: info; cacheName: "" }
    function open(c) {
        sel = c; chart.data = null; info.data = null
        info.url = "https://api.coingecko.com/api/v3/coins/" + c.id + "?localization=false&tickers=false&community_data=false&developer_data=false"; info.load()
        loadChart()
    }
    function loadChart() { if (!sel) return; chart.data = null; chart.url = "https://api.coingecko.com/api/v3/coins/" + sel.id + "/market_chart?vs_currency=" + mk.cur + "&days=" + ranges[range][1]; chart.load() }
    Component.onCompleted: {
        feed.load()
        var want = root.page.split("#")[1]                     // app:Markets#bitcoin opens that coin
        if (want) mk.open({ id: want, name: want.charAt(0).toUpperCase() + want.slice(1), symbol: want.slice(0, 3), market_cap_rank: "" })
    }
    Timer { interval: 5 * 60000; repeat: true; running: true; onTriggered: { feed.load(); if (mk.sel) mk.loadChart() } }

    // ── list ──
    Item {
        anchors.fill: parent; visible: !mk.sel
        AppHeader { id: hd; title: root.t("Markets"); note: feed.status === "ok" ? root.t("TOP 10 · %1", mk.cur.toUpperCase()) : feed.status === "cached" ? root.t("OFFLINE") : "" }
        Serif { visible: mk.coins.length === 0; anchors.top: hd.bottom; anchors.topMargin: 60; color: "#777"
                text: feed.status === "error" ? root.t("Couldn't reach CoinGecko.") : root.t("Loading…") }
        Column {
            anchors.top: hd.bottom; anchors.topMargin: 10
            Repeater {
                model: mk.coins
                Item {
                    width: 858; height: 140
                    readonly property real ch: modelData.price_change_percentage_24h || 0
                    readonly property real ch7: modelData.price_change_percentage_7d_in_currency || 0
                    Rectangle { width: parent.width; height: index === 0 ? 3 : 1; color: index === 0 ? "black" : "#ccc" }
                    Caps { y: 22; text: modelData.market_cap_rank; color: "#777"; font.pixelSize: root.fs(18) }
                    Column { x: 46; y: 18; spacing: 0
                        Serif { text: modelData.name; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; width: 280; elide: Text.ElideRight }
                        Serif { text: mk.fmt(modelData.current_price); font.pixelSize: root.fs(34); color: "#333" } }
                    Canvas {
                        x: 340; y: 22; width: 300; height: 96
                        property var pts: modelData.sparkline_in_7d ? modelData.sparkline_in_7d.price : []
                        property color col: mk.tone(parent.ch7)
                        onPtsChanged: requestPaint()
                        onPaint: {
                            var c = getContext("2d"); c.reset(); if (pts.length < 2) return
                            var lo = Math.min.apply(null, pts), hi = Math.max.apply(null, pts), sp = Math.max(1e-9, hi - lo)
                            c.beginPath()
                            for (var i = 0; i < pts.length; i++) { var x = i * width / (pts.length - 1), y = height - 3 - (pts[i] - lo) / sp * (height - 6); i ? c.lineTo(x, y) : c.moveTo(x, y) }
                            c.strokeStyle = col; c.lineWidth = 4; c.stroke()
                            c.lineTo(width, height); c.lineTo(0, height); c.closePath()
                            c.globalAlpha = 0.15; c.fillStyle = col; c.fill()
                        }
                    }
                    Column { anchors.right: parent.right; y: 24; spacing: 8
                        Rectangle { anchors.right: parent.right; width: chT.width + 24; height: 50; radius: 10; color: mk.tone(parent.parent.ch)
                            Text { id: chT; anchors.centerIn: parent; text: mk.pct(parent.parent.parent.ch); color: "white"; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.Bold } }
                        Caps { anchors.right: parent.right; text: root.t("7D") + " " + mk.pct(parent.parent.ch7); color: mk.tone(parent.parent.ch7); font.pixelSize: root.fs(18); font.letterSpacing: 1.5 } }
                    MouseArea { anchors.fill: parent; onClicked: mk.open(modelData) }
                }
            }
        }
        Caps { anchors.bottom: parent.bottom; text: root.t("TAP A COIN TO ZOOM IN · COINGECKO · EVERY 5 MIN"); color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 2 }
    }

    // ── detail ──
    Item {
        id: det
        anchors.fill: parent; visible: mk.sel !== null
        readonly property var m: info.data && info.data.market_data ? info.data.market_data : null
        readonly property var pts: chart.data && chart.data.prices ? chart.data.prices : []
        readonly property real first: pts.length ? pts[0][1] : 0
        readonly property real last: pts.length ? pts[pts.length - 1][1] : (mk.sel && mk.sel.current_price ? mk.sel.current_price : 0)
        readonly property real change: first ? (last / first - 1) * 100 : 0
        readonly property color col: mk.tone(change)
        Item {
            id: dh; width: 858; height: 120
            Btn { id: back; label: root.t("‹ Markets"); width: 230; anchors.verticalCenter: parent.verticalCenter; onClicked: mk.sel = null }
            Text { anchors.left: back.right; anchors.leftMargin: 28; anchors.verticalCenter: parent.verticalCenter; width: 450; elide: Text.ElideRight
                   text: info.data ? info.data.name : mk.sel ? mk.sel.name : ""; font.family: root.serif; font.pixelSize: root.fs(62); font.weight: Font.DemiBold }
            Caps { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: "#777"
                   text: info.data ? info.data.symbol.toUpperCase() + " · #" + info.data.market_cap_rank : "" }
        }
        Row {
            id: priceRow; anchors.top: dh.bottom; anchors.topMargin: 6; spacing: 24
            Text { text: mk.fmt(det.last); font.family: root.serif; font.pixelSize: root.fs(100); font.weight: Font.DemiBold }
            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Text { text: mk.pct(det.change); font.family: root.sans; font.pixelSize: root.fs(38); font.weight: Font.Bold; color: det.col }
                Caps { text: [root.t("OVER 24 HOURS"), root.t("OVER 7 DAYS"), root.t("OVER 30 DAYS"), root.t("OVER 90 DAYS"), root.t("OVER 1 YEAR")][mk.range]; color: "#777"; font.pixelSize: root.fs(18) } }
        }
        Row {
            id: rangeRow; anchors.top: priceRow.bottom; anchors.topMargin: 12; spacing: 10
            Repeater { model: mk.ranges
                Btn { width: (858 - 40) / 5; height: 74; size: 26; label: root.t(modelData[0]); filled: mk.range === index; onClicked: { mk.range = index; mk.loadChart() } } }
        }
        Canvas {
            id: big
            anchors.top: rangeRow.bottom; anchors.topMargin: 20; width: 858; height: 620
            property var pts: det.pts
            property color col: det.col
            property string st: chart.status
            onStChanged: requestPaint()
            onPtsChanged: requestPaint()
            onColChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                var L = 0, R = width - 130, T = 20, B = height - 50
                if (pts.length < 2) { c.fillStyle = "#999"; c.font = "32px '" + root.serif + "'"; c.fillText(chart.status === "error" ? root.t("Couldn't load chart") : root.t("Loading…"), 20, height / 2); return }
                var v = pts.map(function(p) { return p[1] }), lo = Math.min.apply(null, v), hi = Math.max.apply(null, v), sp = Math.max(1e-9, hi - lo)
                lo -= sp * 0.06; hi += sp * 0.06; sp = hi - lo
                var t0 = pts[0][0], t1 = pts[pts.length - 1][0]
                function X(t) { return L + (t - t0) / (t1 - t0) * (R - L) }
                function Y(p) { return B - (p - lo) / sp * (B - T) }
                // grid + price labels
                c.font = "bold 18px '" + root.sans + "'"; c.textAlign = "left"
                for (var g = 0; g <= 4; g++) {
                    var gp = lo + sp * g / 4, gy = Y(gp)
                    c.strokeStyle = g === 0 ? "#999" : "#ddd"; c.lineWidth = g === 0 ? 2 : 1
                    c.beginPath(); c.moveTo(L, gy); c.lineTo(R, gy); c.stroke()
                    c.fillStyle = "#777"; c.fillText(mk.fmt(gp), R + 12, gy + 6)
                }
                // date labels
                c.textAlign = "center"
                for (var d = 0; d <= 4; d++) {
                    var tt = t0 + (t1 - t0) * d / 4, dx = X(tt), dt = new Date(tt)
                    var lab = mk.range === 0 ? root.clock(dt) : mk.range === 4 ? root.fmtDate(dt, "MMM yy") : root.fmtDate(dt, root.setting("region.dateFormat", "dmy") === "mdy" ? "MMM d" : "d MMM")
                    c.fillStyle = "#777"; c.fillText(lab.toUpperCase(), Math.min(R - 40, Math.max(40, dx)), height - 12)
                    c.strokeStyle = "#eee"; c.lineWidth = 1; c.beginPath(); c.moveTo(dx, T); c.lineTo(dx, B); c.stroke()
                }
                // start-price reference line
                c.strokeStyle = "#999"; c.lineWidth = 2; c.beginPath()
                for (var s = L; s < R; s += 16) { c.moveTo(s, Y(v[0])); c.lineTo(s + 8, Y(v[0])) }
                c.stroke()
                // area + line
                c.beginPath()
                for (var i = 0; i < pts.length; i++) { var x = X(pts[i][0]), y = Y(v[i]); i ? c.lineTo(x, y) : c.moveTo(x, y) }
                c.strokeStyle = col; c.lineWidth = 5; c.lineJoin = "round"; c.stroke()
                c.lineTo(R, B); c.lineTo(L, B); c.closePath(); c.globalAlpha = 0.18; c.fillStyle = col; c.fill(); c.globalAlpha = 1
                // high / low markers
                var hiI = v.indexOf(Math.max.apply(null, v)), loI = v.indexOf(Math.min.apply(null, v))
                c.font = "bold 20px '" + root.sans + "'"
                var marks = [[hiI, mk.up, -16], [loI, mk.down, 34]]
                for (var k = 0; k < 2; k++) {
                    var mi = marks[k][0], mx = X(pts[mi][0]), my = Y(v[mi])
                    c.fillStyle = marks[k][1]; c.beginPath(); c.arc(mx, my, 9, 0, 2 * Math.PI); c.fill()
                    c.textAlign = mx > R - 120 ? "right" : mx < 120 ? "left" : "center"
                    c.fillText(k ? root.t("LOW %1", mk.fmt(v[mi])) : root.t("HIGH %1", mk.fmt(v[mi])), mx, my + marks[k][2])
                }
                // last price dot
                c.fillStyle = col; c.beginPath(); c.arc(X(t1), Y(v[v.length - 1]), 12, 0, 2 * Math.PI); c.fill()
            }
        }
        Grid {
            id: stats; anchors.top: big.bottom; anchors.topMargin: 16; columns: 2; columnSpacing: 40
            Repeater {
                model: det.m ? [[root.t("Market cap"), mk.big(det.m.market_cap[mk.cur])], [root.t("Volume 24h"), mk.big(det.m.total_volume[mk.cur])],
                                [root.t("24h low"), mk.fmt(det.m.low_24h[mk.cur])], [root.t("24h high"), mk.fmt(det.m.high_24h[mk.cur])],
                                [root.t("All-time high"), mk.fmt(det.m.ath[mk.cur])], [root.t("From ATH"), mk.pct(det.m.ath_change_percentage[mk.cur])],
                                [root.t("1h"), mk.pct(det.m.price_change_percentage_1h_in_currency ? det.m.price_change_percentage_1h_in_currency[mk.cur] : null)],
                                [root.t("Supply"), det.m.circulating_supply ? Math.round(det.m.circulating_supply).toLocaleString(Qt.locale(), "f", 0) : "–"]] : []
                Item { width: 409; height: 58
                       Rectangle { width: parent.width; height: 1; color: "#ddd" }
                       Caps { anchors.verticalCenter: parent.verticalCenter; text: modelData[0].toUpperCase(); color: "#777"; font.pixelSize: root.fs(18) }
                       Serif { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.pixelSize: root.fs(32)
                               color: modelData[1].charAt(0) === "+" ? mk.up : modelData[1].charAt(0) === "−" ? mk.down : "black" } }
            }
        }
        Serif {
            anchors.top: stats.bottom; anchors.topMargin: 16; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(27); color: "#444"
            maximumLineCount: 4; elide: Text.ElideRight
            text: info.data && info.data.description ? mk.firstSentences(info.data.description.en, 2) : ""
        }
    }
}
