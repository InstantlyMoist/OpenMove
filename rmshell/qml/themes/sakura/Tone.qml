import QtQuick
// screentone: a halftone dot field that fades away from one point
Canvas {
    id: tone
    property real step: 12
    property real maxR: 5
    property real fx: 0
    property real fy: 0
    property real reach: 300
    property color dot: "#e0719b"
    renderStrategy: Canvas.Immediate
    onPaint: {
        var c = getContext("2d"); c.reset(); c.fillStyle = dot
        var row = 0
        for (var y = step / 2; y < height; y += step * 0.5, row++) {
            for (var x = (row % 2 ? step / 2 : 0); x < width + step; x += step) {
                var d = Math.sqrt((x - fx) * (x - fx) + (y - fy) * (y - fy))
                var r = maxR * (1 - d / reach)
                if (r < 0.9) continue
                c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill()
            }
        }
    }
}
