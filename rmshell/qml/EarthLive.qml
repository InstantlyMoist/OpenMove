import QtQuick
import "EarthLive.js" as EL
Item {
    id: el
    readonly property real myLat: sys.config.location.lat
    readonly property real myLon: sys.config.location.lon
    readonly property int mapW: 858
    readonly property int mapH: EL.mapH(858)
    property string sortBy: "mag"          // mag | time | near
    property int pageNo: 0
    property string selId: ""
    readonly property var quakes: EL.quakes(qk.data, myLat, myLon)
    readonly property var sorted: {
        var a = quakes.slice()
        if (sortBy === "mag") a.sort(function (p, q) { return q.mag - p.mag })
        else if (sortBy === "time") a.sort(function (p, q) { return q.time - p.time })
        else a.sort(function (p, q) { return p.km - q.km })
        return a
    }
    readonly property int perPage: 5
    readonly property int pages: Math.max(1, Math.ceil(sorted.length / perPage))
    onPagesChanged: if (pageNo > pages - 1) pageNo = pages - 1
    readonly property var iss: {
        var d = isn.data
        if (!d || !d.iss_position) return null
        var la = parseFloat(d.iss_position.latitude), lo = parseFloat(d.iss_position.longitude)
        if (isNaN(la) || isNaN(lo)) return null
        return { lat: la, lon: lo, t: (d.timestamp || 0) * 1000, km: EL.distKm(myLat, myLon, la, lo), dir: EL.bearing(myLat, myLon, la, lo) }
    }
    readonly property var selQ: {
        for (var i = 0; i < quakes.length; i++) if (quakes[i].id === selId) return quakes[i]
        return null
    }
    function stat(n, label) {
        if (n.status === "ok") return label + " live"
        if (n.status === "cached") return label + " cached"
        if (n.status === "error") return label + " offline"
        return label + " …"
    }
    function netState() {
        if (qk.status === "ok" && isn.status === "ok") return root.t("LIVE")
        if (qk.status === "error" && isn.status === "error") return root.t("OFFLINE")
        if (qk.status === "cached" || isn.status === "cached" || qk.status === "error" || isn.status === "error") return root.t("CACHED")
        return root.t("LOADING")
    }
    function refresh() { qk.load(); isn.load() }
    Component.onCompleted: refresh()
    Net { id: qk; cacheName: "earthlive_quakes"; url: "https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson" }
    Net { id: isn; cacheName: "earthlive_iss"; url: "http://api.open-notify.org/iss-now.json" }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: isn.load() }
    Timer { interval: 600000; repeat: true; running: true; onTriggered: qk.load() }

    AppHeader { id: hd; title: root.t("Earth Live"); note: el.netState() }

    Canvas {
        id: cv
        anchors.top: hd.bottom; anchors.topMargin: 10
        width: 858; height: el.mapH + 2
        property var q: el.quakes
        property var i: el.iss
        property string s: el.selId
        onQChanged: requestPaint()
        onIChanged: requestPaint()
        onSChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset()
            var W = el.mapW
            c.fillStyle = "white"; c.fillRect(0, 0, width, height)
            c.strokeStyle = "#dddddd"; c.lineWidth = 1
            for (var lo = -150; lo <= 150; lo += 30) { c.beginPath(); c.moveTo(EL.px(lo, W), 0); c.lineTo(EL.px(lo, W), el.mapH); c.stroke() }
            for (var la = -60; la <= 60; la += 30) { c.beginPath(); c.moveTo(0, EL.py(la, W)); c.lineTo(W, EL.py(la, W)); c.stroke() }
            c.strokeStyle = "#bbbbbb"; c.beginPath(); c.moveTo(0, EL.py(0, W)); c.lineTo(W, EL.py(0, W)); c.stroke()
            c.fillStyle = "#e6e6e6"; c.strokeStyle = "#555555"; c.lineWidth = 1.3
            EL.land().forEach(function (p) {
                c.beginPath()
                p.forEach(function (pt, k) { var x = EL.px(pt[0], W), y = EL.py(pt[1], W); if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                c.closePath(); c.fill(); c.stroke()
            })
            c.fillStyle = "white"
            EL.lakeList().forEach(function (p) {
                c.beginPath()
                p.forEach(function (pt, k) { var x = EL.px(pt[0], W), y = EL.py(pt[1], W); if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                c.closePath(); c.fill(); c.stroke()
            })
            c.strokeStyle = "black"; c.lineWidth = 3; c.strokeRect(1, 1, width - 2, el.mapH)
            // quakes (small first so big ones don't hide them)
            var qs = el.quakes.slice().sort(function (a, b) { return b.mag - a.mag })
            qs.forEach(function (e) {
                var r = Math.max(3, 2.2 + (e.mag - 2) * 3.4)
                c.fillStyle = e.mag >= 5 ? "rgba(212,20,28,0.55)" : (e.mag >= 4 ? "rgba(224,154,0,0.6)" : "rgba(31,95,191,0.45)")
                c.strokeStyle = e.mag >= 5 ? "#d4141c" : (e.mag >= 4 ? "#b07800" : "#1f5fbf"); c.lineWidth = 1.5
                c.beginPath(); c.arc(EL.px(e.lon, W), EL.py(e.lat, W), r, 0, 2 * Math.PI); c.fill(); c.stroke()
            })
            if (el.selQ) {
                c.strokeStyle = "black"; c.lineWidth = 3
                c.beginPath(); c.arc(EL.px(el.selQ.lon, W), EL.py(el.selQ.lat, W), 15 + el.selQ.mag * 1.6, 0, 2 * Math.PI); c.stroke()
            }
            // you
            var mx = EL.px(el.myLon, W), my = EL.py(el.myLat, W)
            c.fillStyle = "black"; c.beginPath(); c.moveTo(mx, my - 11); c.lineTo(mx + 9, my); c.lineTo(mx, my + 11); c.lineTo(mx - 9, my); c.closePath(); c.fill()
            c.font = "bold 18px '" + root.sans + "'"; c.fillText(root.t("YOU"), mx - 52, my - 4)
            // iss
            if (el.iss) {
                var ix = EL.px(el.iss.lon, W), iy = EL.py(el.iss.lat, W)
                c.strokeStyle = "#1f5fbf"; c.lineWidth = 4; c.fillStyle = "white"
                c.beginPath(); c.arc(ix, iy, 13, 0, 2 * Math.PI); c.fill(); c.stroke()
                c.beginPath(); c.moveTo(ix - 22, iy); c.lineTo(ix - 13, iy); c.moveTo(ix + 13, iy); c.lineTo(ix + 22, iy); c.stroke()
                c.fillStyle = "#1f5fbf"; c.font = "bold 20px '" + root.sans + "'"; c.fillText("ISS", ix - 14, iy - 22)
            }
        }
    }

    Rectangle {
        id: issCard
        anchors.top: cv.bottom; anchors.topMargin: 10; width: 858; height: 112
        color: "#eaf1fb"; border.color: root.blue; border.width: 2; radius: 10
        Column {
            anchors.verticalCenter: parent.verticalCenter; x: 20; width: parent.width - 40; spacing: 2
            Caps { text: root.t("INTERNATIONAL SPACE STATION"); color: root.blue; font.pixelSize: root.fs(18) }
            Serif {
                width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(32); font.weight: Font.DemiBold
                text: el.iss ? root.t("Over %1", root.t(EL.regionOf(el.iss.lat, el.iss.lon))) + "  ·  " + EL.fmtDist(el.iss.km, root.imperial) + " " + el.iss.dir : root.t("Waiting for position…")
            }
            Caps {
                color: "#555"; font.pixelSize: root.fs(18)
                text: el.iss ? Math.abs(el.iss.lat).toFixed(1) + (el.iss.lat >= 0 ? " N  " : " S  ") + Math.abs(el.iss.lon).toFixed(1) + (el.iss.lon >= 0 ? " E" : " W") + "  ·  " + root.t("SEEN %1", root.t(EL.ago(el.iss.t, root.now.getTime())).toUpperCase()) + (root.imperial ? "  ·  ~17,150 MPH" : "  ·  ~27,600 KM/H") : root.t("NO DATA YET")
            }
        }
    }

    Row {
        id: sorts
        anchors.top: issCard.bottom; anchors.topMargin: 12; spacing: 10
        Caps { anchors.verticalCenter: parent.verticalCenter; width: 150; font.letterSpacing: 1.5; text: root.t("%1 QUAKES", el.quakes.length); font.pixelSize: root.fs(18); color: "#555" }
        Btn { width: 200; height: 80; size: 28; label: root.t("Biggest"); filled: el.sortBy === "mag"; onClicked: { el.sortBy = "mag"; el.pageNo = 0 } }
        Btn { width: 200; height: 80; size: 28; label: root.t("Latest"); filled: el.sortBy === "time"; onClicked: { el.sortBy = "time"; el.pageNo = 0 } }
        Btn { width: 200; height: 80; size: 28; label: root.t("Nearest"); filled: el.sortBy === "near"; onClicked: { el.sortBy = "near"; el.pageNo = 0 } }
    }
    Item {
        id: list
        anchors.top: sorts.bottom; anchors.topMargin: 8; width: 858; height: el.perPage * 100
        Repeater {
            model: el.sorted.slice(el.pageNo * el.perPage, el.pageNo * el.perPage + el.perPage)
            Item {
                y: index * 100; width: 858; height: 100
                readonly property var e: modelData
                Rectangle { width: parent.width; height: 1; color: "#ccc" }
                Rectangle { anchors.fill: parent; anchors.topMargin: 2; color: "#f1f1f1"; visible: el.selId === e.id }
                Rectangle { x: 0; y: 14; width: 110; height: 72; radius: 10
                    color: e.mag >= 5 ? "#f7d0d2" : (e.mag >= 4 ? "#fbe8bf" : "#cfe0f7")
                    border.color: e.mag >= 5 ? root.accent : (e.mag >= 4 ? root.amber : root.blue); border.width: 2
                    Text { anchors.centerIn: parent; text: e.mag.toFixed(1); font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.Bold } }
                Column { x: 126; y: 6; width: 732; spacing: 0
                    Serif { width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(30); text: e.place === "Unknown place" ? root.t("Unknown place") : e.place }
                    Caps { font.pixelSize: root.fs(18); color: "#555"; text: root.t("%1 %2 OF YOU", EL.fmtDist(e.km, root.imperial), e.dir) + "  ·  " + root.t("DEPTH %1", Math.round(root.imperial ? e.depth * 0.621371 : e.depth) + (root.imperial ? " MI" : " KM")) }
                    Caps { font.pixelSize: root.fs(18); color: "#777"; text: root.t(EL.ago(e.time, root.now.getTime())).toUpperCase() + "  ·  " + root.fmtDate(new Date(e.time), root.clock24 ? "ddd HH:mm" : "ddd h:mm AP").toUpperCase() }
                }
                MouseArea { anchors.fill: parent; onClicked: el.selId = (el.selId === e.id ? "" : e.id) }
            }
        }
        Serif { visible: el.quakes.length === 0; anchors.centerIn: parent; font.pixelSize: root.fs(34); color: "#777"
                text: qk.status === "error" ? root.t("No data and no cache yet. Connect to Wi-Fi.") : root.t("Loading…") }
    }
    Row {
        id: nav
        anchors.top: list.bottom; anchors.topMargin: 8; spacing: 14
        Btn { width: 200; label: root.t("‹ Prev"); dim: el.pageNo === 0; onClicked: el.pageNo = Math.max(0, el.pageNo - 1) }
        Text { width: 100; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: (el.pageNo + 1) + "/" + el.pages; font.family: root.sans; font.pixelSize: root.fs(28) }
        Btn { width: 200; label: root.t("Next ›"); dim: el.pageNo >= el.pages - 1; onClicked: el.pageNo = Math.min(el.pages - 1, el.pageNo + 1) }
        Btn { width: 280; label: root.t("Refresh"); filled: true; onClicked: el.refresh() }
    }
}
