import QtQuick
Rectangle {
    id: d
    property int v: 1
    property bool held: false
    readonly property var pips: [[], [[1, 1]], [[0, 0], [2, 2]], [[0, 0], [1, 1], [2, 2]], [[0, 0], [0, 2], [2, 0], [2, 2]],
                                 [[0, 0], [0, 2], [1, 1], [2, 0], [2, 2]], [[0, 0], [0, 2], [1, 0], [1, 2], [2, 0], [2, 2]]]
    width: 150; height: 150; radius: width / 7; border.width: held ? 9 : 5; border.color: held ? root.accent : "black"
    color: held ? "#f2f2f2" : "white"
    Repeater { model: d.pips[d.v] || []
        Rectangle { width: d.width / 6; height: width; radius: width / 2; color: "black"
                    x: d.width * (0.22 + 0.28 * modelData[1]) - width / 2; y: d.height * (0.22 + 0.28 * modelData[0]) - width / 2 } }
}
