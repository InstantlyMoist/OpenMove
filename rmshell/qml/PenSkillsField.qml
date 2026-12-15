import QtQuick
import "PenSkills.js" as PS
// The drawing field of Pen Skills: shows the target, takes the pen's strokes and shows them as ink.
// Only the pen draws (a real mouse event); a finger (touch-synthesised) is ignored and reported through fingerDown().
// While the pen is down its ink goes straight to the panel (sys.setPenEcho over the field), as in PenCells; the canvas
// paints the finished strokes, and InkWipe clears the panel ink once the canvas has taken over.
Item {
    id: fd
    width: PS.W; height: PS.H
    property var task: null
    property string view: "draw"            // "look": the target in full / "draw": what the round shows while drawing / "result"
    property bool guide: true               // Trace: the dotted path is visible while drawing
    property bool flipped: false            // left-handed: the Mirror squiggle is on the right
    property bool active: false             // the pen may draw
    property bool pressureGuide: false      // Steady Hand: show the pressure curve above the line
    property var strokes: []                // [[{ x, y, t }]] drawn so far
    property var overlays: []               // result: [{ strokes, col }]
    function pressure() { return typeof sys.penPressure === "function" ? sys.penPressure() : -1 }   // 0..1, or -1 when unknown
    signal inked
    signal fingerDown

    function paintAgain() { cv.requestPaint() }
    function clear() { strokes = []; cur = [] }
    onTaskChanged: paintAgain()
    onViewChanged: paintAgain()
    onGuideChanged: paintAgain()
    onFlippedChanged: paintAgain()
    onPressureGuideChanged: paintAgain()
    onStrokesChanged: paintAgain()
    onOverlaysChanged: paintAgain()

    Rectangle { anchors.fill: parent; color: "white"; border.width: 3; border.color: "black"; radius: 14 }

    Canvas {
        id: cv
        anchors.fill: parent
        onPaint: {
            var c = getContext("2d"), t = fd.task, v = fd.view
            c.reset(); c.lineCap = "round"; c.lineJoin = "round"
            function line(pts, w, col, closed) {
                if (!pts || !pts.length) return
                c.strokeStyle = col; c.lineWidth = w; c.beginPath(); c.moveTo(pts[0].x, pts[0].y)
                if (pts.length === 1) c.lineTo(pts[0].x + 0.5, pts[0].y + 0.5)
                for (var i = 1; i < pts.length; i++) c.lineTo(pts[i].x, pts[i].y)
                if (closed) c.closePath()
                c.stroke()
            }
            function dots(pts, col) {                       // dots every 16 px along a path
                c.fillStyle = col
                PS.densify([pts], 16).forEach(function (p) { c.beginPath(); c.arc(p.x, p.y, 4, 0, 6.2832); c.fill() })
            }
            function mark(p, col, ring) {
                c.beginPath(); c.arc(p.x, p.y, 15, 0, 6.2832)
                if (ring) { c.strokeStyle = col; c.lineWidth = 6; c.stroke() } else { c.fillStyle = col; c.fill() }
            }
            if (t) {
                var res = v === "result"
                if (t.kind === "trace") {
                    if (res) line(t.path, 8, "#aaa"); else if (v === "look" || fd.guide) dots(t.path, "#555")
                    mark(t.path[0], root.green, false); mark(t.path[t.path.length - 1], root.accent, true)
                } else if (t.kind === "mirror") {
                    c.setLineDash([14, 12]); line([{ x: PS.W / 2, y: 20 }, { x: PS.W / 2, y: PS.H - 20 }], 3, "#777"); c.setLineDash([])
                    line(fd.flipped ? PS.mirrorX(t.path) : t.path, 8, "#aaa")
                    if (res) dots(fd.flipped ? t.path : PS.mirrorX(t.path), root.blue)
                } else if (t.kind === "steady") {
                    line([t.a, t.b], 4, "#bbb"); mark(t.a, root.green, false); mark(t.b, root.accent, true)
                    if (fd.pressureGuide) {                 // the pressure asked for along the line: high = press hard
                        var cp = []
                        for (var q = 0; q <= 40; q++) cp.push({ x: t.a.x + (t.b.x - t.a.x) * q / 40, y: 110 - 80 * PS.pressureAt(t, q / 40) })
                        line([{ x: t.a.x, y: 120 }, { x: t.b.x, y: 120 }], 2, "#bbb"); line(cp, 6, root.blue)
                    }
                } else if (t.kind === "memory") {
                    if (v === "look") line(t.path, 8, "#555", true); else if (res) dots(t.path.concat([t.path[0]]), root.blue)
                } else if (t.kind === "shape" && res && fd.overlays.length === 1)
                    dots(PS.shapeOutline(fd.overlays[0].strokes, t.shape), root.blue)
            }
            fd.overlays.forEach(function (o) { o.strokes.forEach(function (s) { line(s, 6, o.col) }) })
            if (v !== "result") { fd.strokes.forEach(function (s) { line(s, 6, "black") }); if (!pen.echoing) line(fd.cur, 6, "black") }
        }
    }

    property var cur: []
    property var echoRect: null
    function releaseEcho() { if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null }
    function updateEcho() {
        releaseEcho()
        if (!active || !visible) return
        var p = mapToItem(null, 0, 0)
        echoRect = [p.x, p.y, width, height]
        sys.setPenEcho(p.x, p.y, width, height)
    }
    onActiveChanged: Qt.callLater(updateEcho)
    onVisibleChanged: Qt.callLater(updateEcho)
    onXChanged: Qt.callLater(updateEcho)
    onYChanged: Qt.callLater(updateEcho)
    Component.onCompleted: Qt.callLater(updateEcho)
    Component.onDestruction: releaseEcho()

    InkWipe { id: wipe }
    MouseArea {
        id: pen
        anchors.fill: parent
        enabled: fd.active
        preventStealing: true
        property bool echoing: false        // the pen's ink is already on the panel, so the canvas need not paint the stroke
        onPressed: (m) => {
            if (m.source !== Qt.MouseEventNotSynthesized) { m.accepted = false; fd.fingerDown(); return }
            echoing = sys.penEchoing()
            fd.cur = [{ x: m.x, y: m.y, t: Date.now(), p: fd.pressure() }]
        }
        onPositionChanged: (m) => {
            var a = fd.cur
            if (!a.length) return
            var l = a[a.length - 1]
            if (Math.abs(m.x - l.x) + Math.abs(m.y - l.y) < 2) return       // skip sub-pixel moves
            a.push({ x: m.x, y: m.y, t: Date.now(), p: fd.pressure() })
            if (!echoing) cv.requestPaint()
        }
        onReleased: end()
        onCanceled: end()
        function end() {
            var s = fd.cur
            fd.cur = []
            if (!s.length) return
            var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
            s.forEach(function (p) { x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y); x1 = Math.max(x1, p.x); y1 = Math.max(y1, p.y) })
            wipe.clear(x0, y0, x1, y1)
            echoing = false
            var all = fd.strokes.slice(); all.push(s); fd.strokes = all
            root.touch()
            fd.inked()
        }
    }
}
