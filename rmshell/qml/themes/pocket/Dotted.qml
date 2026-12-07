import QtQuick
// dotted rectangle outline, 2 px dots every 6 px
Canvas {
    id: dt
    property color ink: "#1f2a1a"
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"); c.reset(); c.fillStyle = ink
        for (var x = 0; x < width; x += 6) { c.fillRect(x, 0, 3, 3); c.fillRect(x, height - 3, 3, 3) }
        for (var y = 0; y < height; y += 6) { c.fillRect(0, y, 3, 3); c.fillRect(width - 3, y, 3, 3) }
    }
}
