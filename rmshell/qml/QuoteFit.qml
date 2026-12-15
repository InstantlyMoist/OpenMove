import QtQuick
// A quote that wraps over as many lines as it needs and shrinks to fit maxH; it only elides when even the smallest size is too tall.
// needH is the height the whole quote takes at full size, so a panel can decide how much room to give it.
Item {
    id: qf
    property string text: ""
    property string family: root.serif
    property real size: 28
    property int weight: Font.Normal
    property bool italic: true
    property color color: "white"
    property real lineHeight: 1.0
    property real maxH: 1000
    readonly property real needH: meas.implicitHeight
    property alias textItem: shown      // a theme can set extra font properties on both texts, e.g. textItem.font.variableAxes
    property alias measItem: meas
    height: Math.min(needH, Math.max(maxH, 1))
    Text { id: meas; visible: false; width: qf.width; wrapMode: Text.WordWrap; text: qf.text; lineHeight: qf.lineHeight
           font.family: qf.family; font.pixelSize: root.fs(qf.size); font.weight: qf.weight; font.italic: qf.italic }
    Text { id: shown; anchors.fill: parent; wrapMode: Text.WordWrap; elide: Text.ElideRight; fontSizeMode: qf.needH > qf.maxH ? Text.Fit : Text.FixedSize; minimumPixelSize: Math.max(10, Math.round(root.fs(qf.size) * 0.55))
           text: qf.text; color: qf.color; lineHeight: qf.lineHeight
           font.family: qf.family; font.pixelSize: root.fs(qf.size); font.weight: qf.weight; font.italic: qf.italic }
}
