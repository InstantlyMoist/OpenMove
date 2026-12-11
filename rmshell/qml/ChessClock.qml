import QtQuick
Item {
    id: cc
    property int base: 5 * 60
    property int inc: 0
    property var clocks: [300, 300]
    property int turn: -1              // -1 not started, 0 top, 1 bottom
    property bool paused: false
    property int presetIdx: 2
    readonly property var presets: [[60, 0, root.t("1 min")], [180, 2, "3 | 2"], [300, 0, root.t("5 min")], [300, 3, "5 | 3"], [600, 0, root.t("10 min")], [900, 10, "15 | 10"]]
    function fmt(s) { s = Math.max(0, s); var m = Math.floor(s / 60), r = s % 60; return m + ":" + (r < 10 ? "0" : "") + r }
    function hit(p) {                  // player p ends their turn
        if (clocks[0] <= 0 || clocks[1] <= 0) return
        if (turn === -1) { turn = 1 - p; paused = false; return }
        if (turn !== p || paused) return
        var l = clocks.slice(); l[p] += inc; clocks = l; turn = 1 - p
    }
    function reset() { var pr = presets[presetIdx]; base = pr[0]; inc = pr[1]; clocks = [base, base]; turn = -1; paused = false }
    Component.onCompleted: reset()
    Timer { interval: 1000; repeat: true; running: cc.turn >= 0 && !cc.paused
            onTriggered: { var l = cc.clocks.slice(); l[cc.turn]--; cc.clocks = l; if (l[cc.turn] <= 0) cc.paused = true } }
    Repeater {
        model: 2
        Rectangle {
            x: -48; width: 954
            y: index === 0 ? -48 : 858          // two equal halves of the screen, controls between
            height: 790
            readonly property bool active: cc.turn === index
            readonly property bool flag: cc.clocks[index] <= 0
            color: active || flag ? "black" : "white"
            border.color: "black"; border.width: 3
            Text {
                anchors.centerIn: parent; rotation: index === 0 ? 180 : 0
                text: parent.flag ? root.t("Time") : cc.fmt(cc.clocks[index])
                font.family: root.serif; font.pixelSize: root.fs(260); font.weight: Font.DemiBold
                color: parent.active || parent.flag ? "white" : "black"
            }
            MouseArea { anchors.fill: parent; onClicked: cc.hit(index) }
        }
    }
    Row {
        y: 753; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: 150; height: 84; size: 26; label: root.backLabel("apps"); onClicked: root.go(root.backTo("apps")) }
        Btn { width: 190; height: 84; size: 26; label: cc.presets[cc.presetIdx][2]; onClicked: { cc.presetIdx = (cc.presetIdx + 1) % cc.presets.length; cc.reset() } }
        Btn { width: 190; height: 84; size: 26; label: cc.paused ? root.t("Resume") : root.t("Pause"); dim: cc.turn < 0; onClicked: if (cc.turn >= 0) cc.paused = !cc.paused }
        Btn { width: 150; height: 84; size: 26; label: root.t("Reset"); onClicked: cc.reset() }
    }
}
