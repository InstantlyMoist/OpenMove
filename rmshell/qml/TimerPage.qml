import QtQuick
Item {
    id: tp
    property int total: 25 * 60
    property int remaining: total
    property bool running: false
    readonly property bool done: remaining === 0
    function fmt(s) { var m = Math.floor(s / 60), r = s % 60; return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r }
    Timer {
        interval: 1000; repeat: true; running: tp.running
        onTriggered: { tp.remaining = Math.max(0, tp.remaining - 1); if (tp.remaining === 0) tp.running = false }
    }
    Header { id: th; title: "Timer" }
    Rectangle {
        id: face
        anchors.top: th.bottom; anchors.topMargin: 40
        width: parent.width; height: 420; radius: 24
        color: tp.done ? "black" : "white"; border.color: "black"; border.width: 4
        Text {
            anchors.centerIn: parent
            text: tp.done ? "Time's up" : tp.fmt(tp.remaining)
            font.family: root.serif; font.pixelSize: tp.done ? 150 : 230; font.weight: Font.DemiBold
            color: tp.done ? "white" : "black"
        }
    }
    Grid {
        anchors.top: face.bottom; anchors.topMargin: 40
        columns: 3; spacing: 22
        Repeater {
            model: [1, 5, 10, 15, 25, 45]
            Button { width: (858 - 44) / 3; label: modelData + " min"
                     onClicked: { tp.running = false; tp.total = modelData * 60; tp.remaining = tp.total } }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 22
        Button { width: 418; filled: true; label: tp.running ? "Pause" : (tp.remaining === tp.total ? "Start" : "Resume")
                 onClicked: { if (tp.done) tp.remaining = tp.total; tp.running = !tp.running } }
        Button { width: 418; label: "Reset"; onClicked: { tp.running = false; tp.remaining = tp.total } }
    }
}
