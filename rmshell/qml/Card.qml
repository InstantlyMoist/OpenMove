import QtQuick
// A playing card. rank 1–13 (A..K), suit 0–3 (♠ ♥ ♦ ♣)
Rectangle {
    id: c
    property int rank: 1
    property int suit: 0
    property bool up: true
    property bool picked: false
    property real s: 1                                   // scale
    readonly property string rankText: ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][rank] || ""
    readonly property string suitText: ["♠", "♥", "♦", "♣"][suit] || ""
    readonly property color ink: suit === 1 || suit === 2 ? root.accent : "black"
    width: 120 * s; height: 168 * s; radius: 12 * s
    color: up ? "white" : "#1f4f99"
    border.width: picked ? 7 * s : 3 * s; border.color: picked ? root.accent : "black"
    // back pattern
    Grid { visible: !c.up; anchors.centerIn: parent; columns: 4; spacing: 10 * c.s
        Repeater { model: 20; Rectangle { width: 12 * c.s; height: 12 * c.s; radius: 6 * c.s; color: "#8fb0e6" } } }
    Column {
        visible: c.up; x: 9 * c.s; y: 6 * c.s; spacing: -8 * c.s
        Text { text: c.rankText; color: c.ink; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(34 * c.s); anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: c.suitText; color: c.ink; font.family: "DejaVu Sans"; font.pixelSize: 28 * c.s; anchors.horizontalCenter: parent.horizontalCenter }
    }
    Text { visible: c.up; anchors.centerIn: parent; anchors.verticalCenterOffset: 18 * c.s; anchors.horizontalCenterOffset: 12 * c.s
           text: c.rank > 10 ? c.rankText : c.suitText; color: c.ink
           font.family: c.rank > 10 ? root.serif : "DejaVu Sans"; font.weight: Font.DemiBold; font.pixelSize: (c.rank > 10 ? 84 : 72) * c.s }
}
