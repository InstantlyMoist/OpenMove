import QtQuick
Item {
    id: po
    property int phase: 0              // 0 focus, 1 short break, 2 long break
    property int done: 0
    property int remaining: 25 * 60
    property bool running: false
    readonly property var names: [root.t("Focus"), root.t("Short break"), root.t("Long break")]
    readonly property var lengths: [25 * 60, 5 * 60, 15 * 60]
    function next() {
        if (phase === 0) { done++; phase = done % 4 === 0 ? 2 : 1 } else phase = 0
        remaining = lengths[phase]; running = false
    }
    function fmt(s) { var m = Math.floor(s / 60), r = s % 60; return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r }
    property real endMs: 0
    onRunningChanged: if (running) endMs = Date.now() + remaining * 1000
    Timer { interval: 1000; repeat: true; running: po.running
            onTriggered: { po.remaining = Math.max(0, Math.ceil((po.endMs - Date.now()) / 1000)); if (po.remaining <= 0) po.next() } }
    AppHeader { id: hd; title: root.t("Pomodoro"); note: root.t("%1 DONE", po.done) }
    Rectangle {
        id: face
        anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; height: 620; radius: 24
        color: po.phase === 0 ? "black" : "#d3e9d8"; border.color: po.phase === 0 ? "black" : root.green; border.width: 4
        Column {
            anchors.centerIn: parent; spacing: 10
            Caps { anchors.horizontalCenter: parent.horizontalCenter; text: po.names[po.phase].toUpperCase(); font.pixelSize: root.fs(26); color: po.phase === 0 ? "white" : "black" }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: po.fmt(po.remaining)
                   font.family: root.serif; font.pixelSize: root.fs(250); font.weight: Font.DemiBold; color: po.phase === 0 ? "white" : "black" }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
                Repeater {
                    model: 4
                    Rectangle { width: 30; height: 30; radius: 15; border.width: 3
                                border.color: po.phase === 0 ? "white" : "black"
                                color: index < po.done % 4 || (po.done > 0 && po.done % 4 === 0 && po.phase === 2) ? (po.phase === 0 ? "white" : "black") : "transparent" }
                }
            }
        }
    }
    Row {
        anchors.top: face.bottom; anchors.topMargin: 40; spacing: 18
        Btn { width: 274; filled: true; label: po.running ? root.t("Pause") : root.t("Start"); onClicked: po.running = !po.running }
        Btn { width: 274; label: root.t("Skip"); onClicked: po.next() }
        Btn { width: 274; label: root.t("Reset"); onClicked: { po.running = false; po.phase = 0; po.done = 0; po.remaining = po.lengths[0] } }
    }
    Serif { anchors.bottom: parent.bottom; width: 858; wrapMode: Text.WordWrap; color: "#555"; font.pixelSize: root.fs(30)
            text: root.t("25 minutes of focus, then a 5-minute break. Every fourth break is 15 minutes.") }
}
