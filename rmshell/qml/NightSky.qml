import QtQuick
import "NightSky.js" as NS
Item {
    id: ns
    readonly property real lat: sys.config.location.lat
    readonly property real lon: sys.config.location.lon
    property real offsetMin: 0
    property bool showLines: true
    property var sel: null            // {name}
    // the sky is recomputed in 10 minute steps while following the clock; the displayed time stays exact
    readonly property real tms: offsetMin === 0 ? Math.floor(root.now.getTime() / 600000) * 600000 : root.now.getTime() + offsetMin * 60000
    readonly property real shownMs: root.now.getTime() + offsetMin * 60000
    readonly property var sky: NS.compute(tms, lat, lon)
    readonly property real cx: 429
    readonly property real cy: 410
    readonly property real rad: 378
    function pos(o) {
        var rho = rad * (90 - o.alt) / 90, a = o.az * Math.PI / 180
        return { x: cx - rho * Math.sin(a), y: cy - rho * Math.cos(a) }
    }
    function fmtTime(ms) { var f = root.setting("region.dateFormat", "dmy"); return root.fmtDate(new Date(ms), (f === "mdy" ? "ddd MMM d, yyyy" : f === "ymd" ? "ddd yyyy-MM-dd" : "ddd d MMM yyyy") + "  ·  " + (root.clock24 ? "HH:mm" : "h:mm AP")) }
    function f0(x) { return Math.round(x) }
    function pick(mx, my) {
        var best = null, bd = 56 * 56
        var all = ns.sky.stars.filter(function (s) { return s.alt > 0 })
        all = all.concat(ns.sky.planets.filter(function (p) { return p.alt > 0 }))
        if (ns.sky.moon.alt > 0) all.push(ns.sky.moon)
        if (ns.sky.sun.alt > 0) all.push(ns.sky.sun)
        all.forEach(function (o) {
            var p = ns.pos(o), dx = p.x - mx, dy = p.y - my
            var d2 = dx * dx + dy * dy + Math.max(0, o.mag) * 60
            if (d2 < bd) { bd = d2; best = o }
        })
        sel = best ? { name: best.name } : null
    }
    readonly property var selObj: {
        if (!sel) return null
        var all = ns.sky.stars.concat(ns.sky.planets).concat([ns.sky.moon, ns.sky.sun])
        for (var i = 0; i < all.length; i++) if (all[i].name === sel.name) return all[i]
        return null
    }
    function step(m) { offsetMin += m }
    function visibleCount() { var n = 0; ns.sky.stars.forEach(function (s) { if (s.alt > 0 && s.mag < 4.5) n++ }); return n }

    AppHeader { id: hd; title: root.t("Night Sky"); note: Math.abs(lat).toFixed(2) + (lat >= 0 ? " N  " : " S  ") + Math.abs(lon).toFixed(2) + (lon >= 0 ? " E" : " W") }

    Canvas {
        id: cv
        anchors.top: hd.bottom; anchors.topMargin: 6
        width: 858; height: 820
        property var s: ns.sky
        property var so: ns.sel
        property bool ln: ns.showLines
        onSChanged: requestPaint()
        onSoChanged: requestPaint()
        onLnChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset()
            var cx = ns.cx, cy = ns.cy, R = ns.rad
            c.fillStyle = "white"; c.fillRect(0, 0, width, height)
            c.strokeStyle = "black"; c.lineWidth = 4; c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.stroke()
            c.save(); c.beginPath(); c.arc(cx, cy, R - 2, 0, 2 * Math.PI); c.clip()
            c.strokeStyle = "#ccc"; c.lineWidth = 1
            for (var k = 1; k <= 2; k++) { c.beginPath(); c.arc(cx, cy, R * k / 3, 0, 2 * Math.PI); c.stroke() }
            c.beginPath(); c.moveTo(cx - R, cy); c.lineTo(cx + R, cy); c.moveTo(cx, cy - R); c.lineTo(cx, cy + R); c.stroke()
            if (ns.showLines) {
                c.strokeStyle = "#8aa6cc"; c.lineWidth = 2; c.beginPath()
                s.lines.forEach(function (l) {
                    var a = s.stars[l[0]], b = s.stars[l[1]]
                    if (a.alt < 0 && b.alt < 0) return
                    var pa = ns.pos(a), pb = ns.pos(b)
                    c.moveTo(pa.x, pa.y); c.lineTo(pb.x, pb.y)
                })
                c.stroke()
            }
            c.fillStyle = "black"
            s.stars.forEach(function (st) {
                if (st.alt < 0) return
                var p = ns.pos(st), r = Math.max(1.8, Math.min(10, 2.2 + (3.6 - st.mag) * 1.45))
                c.beginPath(); c.arc(p.x, p.y, r, 0, 2 * Math.PI); c.fill()
            })
            var lbls = [], marks = []   // object labels: flip to the left near the rim, nudge down while they collide with each other or another body
            if (s.sun.alt > -1) marks.push(ns.pos(s.sun))
            if (s.moon.alt > -1) marks.push(ns.pos(s.moon))
            s.planets.forEach(function (p) { if (p.alt >= -1) marks.push(ns.pos(p)) })
            function lab(t, x, y, off, col) {
                c.font = "bold 20px '" + root.sans + "'"; c.textAlign = "left"; c.textBaseline = "alphabetic"
                var w = c.measureText(t).width, lx = x + off, ly = y + 7
                if (lx + w > cx + R - 6) lx = x - off - w
                var dir = y > cy + R * 0.6 ? -22 : 22   // near the bottom rim nudge upwards so the label stays inside
                for (var n = 0; n < 8; n++) {
                    var hit = false
                    for (var q = 0; q < lbls.length; q++) if (Math.abs(ly - lbls[q].y) < 22 && lx < lbls[q].x + lbls[q].w && lx + w > lbls[q].x) { hit = true; break }
                    for (var m = 0; m < marks.length && !hit; m++) {
                        var mx = marks[m]
                        if (Math.abs(mx.x - x) < 1 && Math.abs(mx.y - y) < 1) continue   // its own marker
                        if (lx < mx.x + 24 && lx + w > mx.x - 24 && ly - 18 < mx.y + 24 && ly + 4 > mx.y - 24) hit = true
                    }
                    if (!hit) break
                    ly += dir
                }
                lbls.push({ x: lx, y: ly, w: w })
                c.fillStyle = col; c.fillText(t, lx, ly)
            }
            c.font = "18px '" + root.sans + "'"; c.fillStyle = "#333"
            s.stars.forEach(function (st) {
                if (st.alt < 3 || st.mag > 1.95) return
                var p = ns.pos(st)
                c.fillText(st.name.split(" ")[0], p.x + 11, p.y - 7)
            })
            if (s.sun.alt > -1) {
                var ps = ns.pos(s.sun)
                c.fillStyle = "#e09a00"; c.beginPath(); c.arc(ps.x, ps.y, 20, 0, 2 * Math.PI); c.fill()
                c.strokeStyle = "black"; c.lineWidth = 3; c.stroke()
                lab(root.t("Sun"), ps.x, ps.y, 26, "black")
            }
            if (s.moon.alt > -1) {
                var pm = ns.pos(s.moon), mr = 20
                var ph = s.moon.elong / 360, kk = Math.cos(2 * Math.PI * ph)
                c.fillStyle = "#333"; c.beginPath(); c.arc(pm.x, pm.y, mr, 0, 2 * Math.PI); c.fill()
                c.fillStyle = "white"; c.beginPath()
                if (ph < 0.5) { c.arc(pm.x, pm.y, mr, -Math.PI / 2, Math.PI / 2, false)
                    for (var t = Math.PI / 2; t >= -Math.PI / 2; t -= 0.1) c.lineTo(pm.x + kk * mr * Math.cos(t), pm.y + mr * Math.sin(t)) }
                else { c.arc(pm.x, pm.y, mr, Math.PI / 2, 3 * Math.PI / 2, false)
                    for (var u = -Math.PI / 2; u <= Math.PI / 2; u += 0.1) c.lineTo(pm.x - kk * mr * Math.cos(u), pm.y + mr * Math.sin(u)) }
                c.closePath(); c.fill()
                c.strokeStyle = "black"; c.lineWidth = 3; c.beginPath(); c.arc(pm.x, pm.y, mr, 0, 2 * Math.PI); c.stroke()
                lab(root.t("Moon"), pm.x, pm.y, 26, "black")
            }
            s.planets.forEach(function (p) {
                if (p.alt < -1) return
                var pp = ns.pos(p)
                c.strokeStyle = p.col; c.fillStyle = p.col; c.lineWidth = 3
                c.beginPath(); c.arc(pp.x, pp.y, 9, 0, 2 * Math.PI); c.fill()
                c.beginPath(); c.arc(pp.x, pp.y, 15, 0, 2 * Math.PI); c.stroke()
                lab(root.t(p.name), pp.x, pp.y, 20, p.col)
            })
            if (ns.selObj && ns.selObj.alt > -1) {
                var q = ns.pos(ns.selObj)
                c.strokeStyle = "#d4141c"; c.lineWidth = 4; c.beginPath(); c.arc(q.x, q.y, 28, 0, 2 * Math.PI); c.stroke()
            }
            c.restore()
            c.fillStyle = "black"; c.font = "bold 30px '" + root.sans + "'"; c.textAlign = "center"; c.textBaseline = "middle"
            c.fillText("N", cx, cy - R - 20); c.fillText("S", cx, cy + R + 20)
            c.fillText("E", cx - R - 22, cy); c.fillText("W", cx + R + 22, cy)
        }
        MouseArea { anchors.fill: parent; onClicked: ns.pick(mouse.x, mouse.y) }
        Btn { x: 0; y: 0; width: 130; height: 64; size: 24; label: root.t("Lines"); filled: ns.showLines; onClicked: ns.showLines = !ns.showLines }
    }

    Item {
        id: tm
        anchors.top: cv.bottom; anchors.topMargin: 4; width: 858; height: 52
        Serif { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; text: ns.fmtTime(ns.shownMs) }
        Caps { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: ns.offsetMin === 0 ? root.green : root.accent; text: ns.offsetMin === 0 ? root.t("NOW") : (ns.offsetMin > 0 ? "+" : "−") + root.t("%1 H", Math.round(Math.abs(ns.offsetMin) / 6) / 10) }
    }
    Row {
        id: btns
        anchors.top: tm.bottom; anchors.topMargin: 6; spacing: 8
        Btn { width: 150; label: root.t("‹‹ 1 d"); onClicked: ns.step(-1440) }
        Btn { width: 150; label: root.t("‹ 1 h"); onClicked: ns.step(-60) }
        Btn { width: 140; label: root.t("Now"); filled: ns.offsetMin === 0; onClicked: ns.offsetMin = 0 }
        Btn { width: 150; label: root.t("1 h ›"); onClicked: ns.step(60) }
        Btn { width: 150; label: root.t("1 d ››"); onClicked: ns.step(1440) }
    }
    Rectangle {
        id: info
        anchors.top: btns.bottom; anchors.topMargin: 14; width: 858; height: 110
        color: "#f4f7fb"; border.color: "#1f5fbf"; border.width: 2; radius: 10
        Column {
            anchors.centerIn: parent; width: parent.width - 40; spacing: 4
            Serif {
                width: parent.width; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; elide: Text.ElideRight
                text: ns.selObj ? (ns.selObj.kind ? root.t(ns.selObj.name) : ns.selObj.name) + (ns.selObj.con ? "  ·  " + ns.selObj.con : "") : root.t("Tap a star or planet for its name")
            }
            Caps {
                visible: ns.selObj !== null; color: "#555"; font.pixelSize: root.fs(20)
                text: ns.selObj ? (ns.selObj.kind ? "" : root.t("MAG %1", ns.selObj.mag.toFixed(1)) + "  ·  ") + root.t("ALT %1°  ·  AZ %2°", ns.f0(ns.selObj.alt), ns.f0(ns.selObj.az)) + " " + NS.compass(ns.selObj.az) : ""
            }
            Caps {
                visible: ns.selObj === null; color: "#777"; font.pixelSize: root.fs(18)
                text: root.t("%1 STARS SHOWN  ·  EAST IS ON THE LEFT", ns.visibleCount())
            }
        }
    }
    Item {
        id: list
        anchors.top: info.bottom; anchors.topMargin: 6; width: 858; height: 7 * 40
        Repeater {
            model: [ns.sky.sun, ns.sky.moon].concat(ns.sky.planets)
            Item {
                y: index * 40; width: 858; height: 40
                readonly property var o: modelData
                Rectangle { width: parent.width; height: 1; color: "#ddd" }
                Rectangle { x: 0; y: 13; width: 16; height: 16; radius: 8; color: o.col ? o.col : "#e09a00" }
                Serif { x: 28; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(30); text: o.name === "Moon" ? root.t("Moon") + "  ·  " + root.t(NS.moonPhaseName(o.elong)) + " " + Math.round(o.illum * 100) + "%" : root.t(o.name) }
                Caps {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(18)
                    color: o.alt > 0 ? "black" : "#666"
                    text: o.alt > 0 ? root.t("ALT %1°  AZ %2°", ns.f0(o.alt), ns.f0(o.az)) + " " + NS.compass(o.az) : root.t("BELOW HORIZON")
                }
            }
        }
    }
}
