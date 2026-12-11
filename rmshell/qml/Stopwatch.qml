import QtQuick
Item {
    id: sw
    property bool running: false
    property double startedAt: 0
    property double accum: 0
    property double shown: 0
    property var laps: []
    property int lapCount: 0
    function elapsed() { return accum + (running ? Date.now() - startedAt : 0) }
    function fmt(ms, fine) {
        var t = Math.floor(ms / 1000), h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60, s = t % 60
        var str = (h ? h + ":" : "") + (m < 10 && h ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
        return fine ? str + "." + Math.floor(ms % 1000 / 100) : str
    }
    Timer { interval: 1000; repeat: true; running: sw.running; onTriggered: sw.shown = sw.elapsed() }
    AppHeader { id: hd; title: root.t("Stopwatch") }
    Text {
        id: face
        anchors.top: hd.bottom; anchors.topMargin: 60; anchors.horizontalCenter: parent.horizontalCenter
        text: sw.fmt(sw.shown, !sw.running)
        font.family: root.serif; font.pixelSize: root.fs(210); font.weight: Font.DemiBold
    }
    Row {
        id: ctl
        anchors.top: face.bottom; anchors.topMargin: 40; spacing: 18
        Btn { width: 274; filled: true; label: sw.running ? root.t("Stop") : (sw.accum ? root.t("Resume") : root.t("Start"))
              onClicked: { if (sw.running) { sw.accum = sw.elapsed(); sw.running = false } else { sw.startedAt = Date.now(); sw.running = true } sw.shown = sw.elapsed() } }
        Btn { width: 274; label: root.t("Lap"); dim: !sw.running
              onClicked: if (sw.running) { var l = sw.laps.slice(); l.unshift(sw.elapsed()); sw.laps = l.slice(0, 13); sw.lapCount++; sw.shown = sw.elapsed() } }
        Btn { width: 274; label: root.t("Reset"); onClicked: { sw.running = false; sw.accum = 0; sw.shown = 0; sw.laps = []; sw.lapCount = 0 } }
    }
    Column {
        anchors.top: ctl.bottom; anchors.topMargin: 40; spacing: 0
        Repeater {
            model: Math.min(sw.laps.length, 12)
            Item {
                property double lapAt: sw.laps[index]
                width: 858; height: 64
                Rectangle { width: parent.width; height: 1; color: "#ccc" }
                Caps { anchors.verticalCenter: parent.verticalCenter; text: root.t("LAP %1", sw.lapCount - index); color: "#777" }
                Serif { x: 260; anchors.verticalCenter: parent.verticalCenter; text: sw.fmt(lapAt - (index + 1 < sw.laps.length ? sw.laps[index + 1] : 0), true); font.pixelSize: root.fs(38) }
                Serif { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: sw.fmt(lapAt, true); font.pixelSize: root.fs(38); color: "#666" }
            }
        }
    }
}
