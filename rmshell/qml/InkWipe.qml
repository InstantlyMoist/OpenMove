import QtQuick
// Clears pen ink that the pen layer drew straight to the panel: a change to this almost invisible rectangle makes
// the scene graph redraw the area under it. clear() redraws at once, and again a moment later over everything
// cleared since, for ink that reached the panel after the first redraw (the last pen segments can still be on
// their way when a digit is recognised right at pen-up).
Rectangle {
    id: iw
    color: "#01ffffff"; visible: false
    property var later: null                       // [x0, y0, x1, y1]: the area to redraw again
    function redraw(x0, y0, x1, y1) {
        x = x0; y = y0; width = x1 - x0; height = y1 - y0
        visible = true; opacity = opacity === 1 ? 0.99 : 1
    }
    function clear(x0, y0, x1, y1) {               // the ink's bounding box, in the parent's coordinates
        x0 -= 10; y0 -= 10; x1 += 10; y1 += 10
        later = later ? [Math.min(later[0], x0), Math.min(later[1], y0), Math.max(later[2], x1), Math.max(later[3], y1)]
                      : [x0, y0, x1, y1]
        redraw(x0, y0, x1, y1)
        again.restart()
    }
    Timer { id: again; interval: 600; onTriggered: { var l = iw.later; iw.later = null; if (l) iw.redraw(l[0], l[1], l[2], l[3]) } }
}
