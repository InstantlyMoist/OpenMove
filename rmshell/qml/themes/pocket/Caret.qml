import QtQuick
// pixel down-arrow, 5 steps
Column {
    property color ink: "#b9c4a2"
    property int px: 3
    Repeater { model: 5
        Rectangle { x: index * px; width: (9 - 2 * index) * px; height: px; color: ink } }
}
