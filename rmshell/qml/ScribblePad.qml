import QtQuick
// Scribble pad for the calendar notes: like DrawTogetherPad, but light on the CPU while writing.
// Strokes are normalised (0..1 of the pad). live: false makes it a read-only picture. The pen writes straight to the panel while it moves (sys.setPenEcho),
// and the finished stroke is drawn by the canvas; a finger is drawn by the canvas alone.
Item {
    id: pad
    property var strokes: []                 // [{ id, by, col, pts: [[x, y], ...] }]
    property bool live: true
    property string col: "#000000"
    property var curPts: []
    property bool active: true               // the screen says whether this pad is the one on show (only one pad may own the pen echo)
    signal finished(var pts)
    clip: true

    Rectangle { anchors.fill: parent; color: "white"; border.width: 3; border.color: "black"; radius: 14 }

    onStrokesChanged: repaintAll()
    onWidthChanged: { repaintAll(); Qt.callLater(updateEcho) }
    onHeightChanged: { repaintAll(); Qt.callLater(updateEcho) }
    onLiveChanged: Qt.callLater(updateEcho)
    onActiveChanged: Qt.callLater(updateEcho)
    onVisibleChanged: Qt.callLater(updateEcho)

    property var echoRect: null
    function updateEcho() {
        if (echoRect) { sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null }
        if (!live || !active || !visible || width <= 0 || height <= 0) return
        var p = pad.mapToItem(null, 0, 0)
        echoRect = [p.x, p.y, width, height]
        sys.setPenEcho(p.x, p.y, width, height)
    }
    Component.onCompleted: Qt.callLater(updateEcho)
    Component.onDestruction: if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3])

    // Full repaint only when the saved strokes change. While a stroke is written the canvas only adds the new
    // segments (no reset), and while the pen echoes the stroke straight to the panel it is not painted at all
    // until the pen lifts: repainting everything on every pen sample is what made writing lag.
    property bool full: true
    property int drawnTo: 0                  // points of curPts already on the canvas
    Canvas {
        id: cv
        anchors.fill: parent; anchors.margins: 3
        onPaint: {
            var c = getContext("2d")
            c.lineCap = "round"; c.lineJoin = "round"
            var W = width, H = height
            function draw(pts, colour, from) {
                if (!pts || !pts.length) return
                c.strokeStyle = colour; c.lineWidth = 6
                c.beginPath()
                var i0 = Math.max(0, from - 1)
                c.moveTo(pts[i0][0] * W, pts[i0][1] * H)
                if (pts.length === 1) c.lineTo(pts[0][0] * W + 0.5, pts[0][1] * H + 0.5)
                for (var i = i0 + 1; i < pts.length; i++) c.lineTo(pts[i][0] * W, pts[i][1] * H)
                c.stroke()
            }
            if (pad.full) {
                c.reset(); c.lineCap = "round"; c.lineJoin = "round"
                for (var s = 0; s < pad.strokes.length; s++) draw(pad.strokes[s].pts, pad.strokes[s].col, 0)
                draw(pad.curPts, pad.col, 0)
                pad.full = false
            } else draw(pad.curPts, pad.col, pad.drawnTo)
            pad.drawnTo = pad.curPts.length
        }
    }
    function repaintAll() { full = true; cv.requestPaint() }
    property bool echoing: false

    // Repaints the stroke's area after it is finished, so the pen's direct ink is replaced by the canvas drawing.
    // the pen's own ink sits on the panel outside Qt: changing this almost invisible box forces Qt to redraw that area
    Rectangle { id: wipe; color: "#01ffffff"; visible: false }

    function begin(x, y) {
        echoing = sys.penEchoing()           // the pen's ink is already on the panel
        curPts = [[x / width, y / height]]
        drawnTo = 0
        if (!echoing) cv.requestPaint()
    }
    function extend(x, y) {
        if (!curPts.length) return
        var last = curPts[curPts.length - 1]
        var nx = x / width, ny = y / height
        if (Math.abs(nx - last[0]) * width + Math.abs(ny - last[1]) * height < 2) return   // skip sub-pixel moves
        curPts.push([nx, ny])
        if (!echoing) cv.requestPaint()
    }
    function end() {
        if (!curPts.length) return
        var pts = curPts
        curPts = []
        echoing = false
        var x0 = 1, y0 = 1, x1 = 0, y1 = 0
        for (var i = 0; i < pts.length; i++) {
            x0 = Math.min(x0, pts[i][0]); y0 = Math.min(y0, pts[i][1])
            x1 = Math.max(x1, pts[i][0]); y1 = Math.max(y1, pts[i][1])
        }
        wipe.x = x0 * width - 10; wipe.y = y0 * height - 10
        wipe.width = (x1 - x0) * width + 20; wipe.height = (y1 - y0) * height + 20
        wipe.visible = true; wipe.opacity = wipe.opacity === 1 ? 0.99 : 1
        finished(pts)
    }

    MouseArea {
        anchors.fill: parent
        enabled: pad.live
        preventStealing: true
        onPressed: (m) => pad.begin(m.x, m.y)
        onPositionChanged: (m) => pad.extend(m.x, m.y)
        onReleased: pad.end()
        onCanceled: pad.end()
    }
}
