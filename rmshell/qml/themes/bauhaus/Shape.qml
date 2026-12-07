import QtQuick
// flat geometric shape: kind = "tri" (right-angled, corner bottom-left), "quarter" (quarter disc, centre bottom-left), "half" (half disc, flat side down)
Canvas {
    id: s
    property string kind: "tri"
    property color fill: "black"
    onFillChanged: requestPaint()
    onKindChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"); c.reset(); c.fillStyle = fill; c.beginPath()
        if (kind === "tri") { c.moveTo(0, height); c.lineTo(width, height); c.lineTo(0, 0) }
        else if (kind === "tri2") { c.moveTo(width / 2, 0); c.lineTo(width, height); c.lineTo(0, height) }
        else if (kind === "quarter") { c.moveTo(0, height); c.arc(0, height, width, -Math.PI / 2, 0, false) }
        else { c.moveTo(0, height); c.arc(width / 2, height, width / 2, Math.PI, 2 * Math.PI, false) }
        c.closePath(); c.fill()
    }
}
