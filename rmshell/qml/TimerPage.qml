import QtQuick
Item {
    id: tp
    readonly property bool done: root.tmRem === 0
    function fmt(s) { var m = Math.floor(s / 60), r = s % 60; return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r }
    function tick() {
        root.tmRem = Math.max(0, Math.ceil((root.tmEnd - Date.now()) / 1000))
        if (root.tmRem === 0) root.tmRunning = false
    }
    function setRunning(on) {
        if (on) { root.tmEnd = Date.now() + root.tmRem * 1000; root.tmRunning = true }
        else { if (root.tmRunning) tick(); root.tmRunning = false; root.tmEnd = 0 }
    }
    Component.onCompleted: if (root.tmRunning) tick()
    Binding { target: root; property: "appKeepAwake"; value: root.tmRunning; when: tp.visible }
    Timer {
        interval: 1000; repeat: true; running: root.tmRunning && tp.visible
        onTriggered: tp.tick()
    }
    Header { id: th; title: root.t("Timer") }
    Rectangle {
        id: face
        anchors.top: th.bottom; anchors.topMargin: 40
        width: parent.width; height: 420; radius: 24
        color: tp.done ? "black" : "white"; border.color: "black"; border.width: 4
        Text {
            anchors.centerIn: parent
            text: tp.done ? root.t("Time's up") : tp.fmt(root.tmRem)
            font.family: root.serif; font.pixelSize: root.fs(tp.done ? 150 : 230); font.weight: Font.DemiBold
            color: tp.done ? "white" : "black"
        }
    }
    Grid {
        anchors.top: face.bottom; anchors.topMargin: 40
        columns: 3; spacing: 22
        Repeater {
            model: [1, 5, 10, 15, 25, 45]
            Button { width: (858 - 44) / 3; label: root.t("%1 min", modelData)
                     onClicked: { tp.setRunning(false); root.tmTotal = modelData * 60; root.tmRem = root.tmTotal } }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 22
        Button { width: 418; filled: true; label: root.tmRunning ? root.t("Pause") : tp.done ? root.t("Restart") : (root.tmRem === root.tmTotal ? root.t("Start") : root.t("Resume"))
                 onClicked: { if (root.tmRunning) tp.setRunning(false); else { if (tp.done) root.tmRem = root.tmTotal; tp.setRunning(true) } } }
        Button { width: 418; label: root.t("Reset"); onClicked: { tp.setRunning(false); root.tmRem = root.tmTotal } }
    }
}
