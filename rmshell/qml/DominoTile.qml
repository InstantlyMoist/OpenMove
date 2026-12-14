import QtQuick
import "Dominoes.js" as D
// One domino with pips: a on the left (top when vertical), b on the right (bottom); sq is the side of one half.
// mark: "" plain, "sel" selected (blue), "hint" suggested (red). dim greys it out (can't be played).
Rectangle {
    id: t
    property int a
    property int b
    property real sq: 60
    property bool vertical: false
    property bool dim: false
    property string mark: ""
    width: vertical ? sq : 2 * sq; height: vertical ? 2 * sq : sq
    radius: Math.max(4, sq / 8); color: dim ? "#e6e6e6" : "white"
    border.width: mark ? 7 : 3; border.color: mark === "sel" ? root.blue : mark === "hint" ? root.accent : "black"
    Rectangle { color: "#555"; x: t.vertical ? t.sq * 0.12 : t.sq - 1; y: t.vertical ? t.sq - 1 : t.sq * 0.12
                width: t.vertical ? t.sq * 0.76 : 2; height: t.vertical ? 2 : t.sq * 0.76 }
    Repeater {
        model: 2
        Item {
            readonly property int val: index === 0 ? t.a : t.b
            x: t.vertical ? 0 : index * t.sq; y: t.vertical ? index * t.sq : 0; width: t.sq; height: t.sq
            Repeater {
                model: D.PIPS[val]
                Rectangle {
                    readonly property real cell: t.sq * 0.72 / 3
                    width: cell * 0.7; height: width; radius: width / 2; color: t.dim ? "#888" : "black"
                    x: t.sq * 0.14 + (modelData % 3 + 0.5) * cell - width / 2
                    y: t.sq * 0.14 + (Math.floor(modelData / 3) + 0.5) * cell - width / 2
                }
            }
        }
    }
}
