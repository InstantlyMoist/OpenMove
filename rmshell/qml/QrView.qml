import QtQuick
import "QrCode.js" as QR
// A QR code for `text`, drawn in whole pixels per module with the quiet zone included in its size.
Item {
    id: qv
    property string text: ""
    readonly property var code: text ? QR.encode(text) : null
    readonly property int modules: code ? code.size + 8 : 0                    // 4 modules of white on each side
    readonly property int px: modules ? Math.max(1, Math.floor(Math.min(width, height) / modules)) : 1
    Rectangle { anchors.centerIn: parent; width: qv.modules * qv.px; height: width; color: "white" }
    Canvas {
        id: cv; anchors.centerIn: parent; width: qv.modules * qv.px; height: width
        onAvailableChanged: if (available) requestPaint()
        onPaint: {
            var g = getContext("2d"); g.reset(); g.fillStyle = "white"; g.fillRect(0, 0, width, height)
            var c = qv.code; if (!c) return
            g.fillStyle = "black"
            for (var y = 0; y < c.size; y++) for (var x = 0; x < c.size; x++)
                if (c.dark[y * c.size + x]) g.fillRect((x + 4) * qv.px, (y + 4) * qv.px, qv.px, qv.px)
        }
    }
    onCodeChanged: cv.requestPaint()
    onVisibleChanged: if (visible) cv.requestPaint()                         // a Canvas doesn't paint while hidden
    Component.onCompleted: cv.requestPaint()
    onPxChanged: cv.requestPaint()
}
