import QtQuick
// A 2px Win95-style bevel box. raised (default) or sunken. Children go inside the 2px border.
Item {
    id: bv
    property bool sunken: false
    property color face: "#c0c0c0"
    default property alias content: inner.data
    property alias inner: inner
    Rectangle { anchors.fill: parent; color: bv.sunken ? "#ffffff" : "#000000" }
    Rectangle { width: bv.width - 1; height: bv.height - 1; color: bv.sunken ? "#808080" : "#ffffff" }
    Rectangle { x: 1; y: 1; width: bv.width - 2; height: bv.height - 2; color: bv.sunken ? "#dfdfdf" : "#808080" }
    Rectangle { x: 1; y: 1; width: bv.width - 3; height: bv.height - 3; color: bv.sunken ? "#000000" : "#dfdfdf" }
    Rectangle { x: 2; y: 2; width: bv.width - 4; height: bv.height - 4; color: bv.face }
    Item { id: inner; x: 2; y: 2; width: bv.width - 4; height: bv.height - 4 }
}
