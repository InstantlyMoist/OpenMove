import QtQuick
import "Icons.js" as IC
Canvas {
    id: pi
    property string key: "star"
    property int cell: 6
    property color ink: "#1f2a1a"
    width: 16 * cell; height: 16 * cell
    antialiasing: false
    onKeyChanged: requestPaint()
    onInkChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), b = IC.bmp[key] || IC.bmp.star
        c.reset(); c.fillStyle = ink
        var oy = Math.floor((16 - b.length) / 2)
        for (var y = 0; y < b.length; y++)
            for (var x = 0; x < 16; x++)
                if (b[y].charAt(x) === "#") c.fillRect(x * cell, (y + oy) * cell, cell, cell)
    }
}
