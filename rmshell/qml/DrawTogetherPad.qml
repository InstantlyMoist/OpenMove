import QtQuick
// Drawing surface for Draw Together. Strokes are normalised (0..1 of the pad), so every tablet draws the same picture.
// live: false makes it a read-only picture. The pen writes straight to the panel while it moves (sys.setPenEcho),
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

    onStrokesChanged: cv.requestPaint()
    onWidthChanged: { cv.requestPaint(); Qt.callLater(updateEcho) }
    onHeightChanged: { cv.requestPaint(); Qt.callLater(updateEcho) }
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

    Canvas {
        id: cv
        anchors.fill: parent; anchors.margins: 3
        onPaint: {
            var c = getContext("2d")
            c.reset()
            c.lineCap = "round"; c.lineJoin = "round"
            var W = width, H = height
            function draw(pts, colour) {
                if (!pts || !pts.length) return
                c.strokeStyle = colour; c.lineWidth = 6
                c.beginPath()
                c.moveTo(pts[0][0] * W, pts[0][1] * H)
                if (pts.length === 1) c.lineTo(pts[0][0] * W + 0.5, pts[0][1] * H + 0.5)
                for (var i = 1; i < pts.length; i++) c.lineTo(pts[i][0] * W, pts[i][1] * H)
                c.stroke()
            }
            for (var s = 0; s < pad.strokes.length; s++) draw(pad.strokes[s].pts, pad.strokes[s].col)
            draw(pad.curPts, pad.col)
        }
    }

    // Repaints the stroke's area after it is finished, so the pen's direct ink is replaced by the canvas drawing.
    Rectangle { id: wipe; color: "#01ffffff"; visible: false }

    function begin(x, y) {
        curPts = [[x / width, y / height]]
        cv.requestPaint()
    }
    function extend(x, y) {
        if (!curPts.length) return
        var last = curPts[curPts.length - 1]
        var nx = x / width, ny = y / height
        if (Math.abs(nx - last[0]) * width + Math.abs(ny - last[1]) * height < 2) return   // skip sub-pixel moves
        curPts.push([nx, ny])
        cv.requestPaint()
    }
    function end() {
        if (!curPts.length) return
        var pts = curPts
        curPts = []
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
