import QtQuick
Item {
    id: sp
    property var info: sys.systemInfo()
    property bool confirmOff: false
    property bool confirmRestart: false
    property bool bootLauncher: sys.bootToLauncher()
    property bool cpuFast: sys.cpuFast()
    property var rows: []
    // rebuilt only when a value differs: sys.refresh() re-announces the status every 30 s
    function setRows() {
        var mk = sys.marker < 0 ? "" : " · Marker " + sys.marker + "%" + (sys.markerCharging ? ", charging" : sys.markerDocked ? "" : sys.markerSeen ? " (" + sys.markerSeen + ")" : "")
        var r = [["Battery", (sys.battery >= 0 ? sys.battery + "%" : "n/a") + (sys.charging ? ", charging" : "") + mk], ["Network", sys.network],
                 ["Storage", sp.info.storage], ["Temperature", sp.info.temperature], ["Uptime", sp.info.uptime],
                 ["OS build", sp.info.os], ["Kernel", sp.info.kernel], ["News", sys.newsUpdated ? "updated " + sys.newsUpdated : "never"]]
        if (JSON.stringify(r) !== JSON.stringify(sp.rows)) sp.rows = r
    }
    Component.onCompleted: setRows()
    Connections {
        target: sys
        function onStatusChanged() { sp.setRows() }
        function onHeadlinesChanged() { sp.setRows() }
        function onMarkerChanged() { sp.setRows() }
    }
    Header { id: sh; title: "System" }
    Column {
        anchors.top: sh.bottom; anchors.topMargin: 30
        spacing: 18
        Repeater {
            model: sp.rows
            Row {
                Text { text: modelData[0]; width: 290; font.family: root.sans; font.pixelSize: root.fs(32); color: "#555" }
                Text { text: modelData[1]; width: 568; font.family: root.sans; font.pixelSize: root.fs(32); elide: Text.ElideRight }
            }
        }
    }
    Column {
        anchors.bottom: parent.bottom; spacing: 22
        Button { width: 858; label: "Open the reMarkable app"; onClicked: sys.openNotebooks() }
        Button { width: 858; label: "Start up in: " + (sp.bootLauncher ? "this launcher" : "reMarkable home")
                 onClicked: { sys.setBootToLauncher(!sp.bootLauncher); sp.bootLauncher = sys.bootToLauncher() } }
        Row {
            spacing: 22
            Button { width: 418; size: 30; label: "CPU: " + (sp.cpuFast ? "full speed" : "power saving")
                     onClicked: { sys.setCpuFast(!sp.cpuFast); sp.cpuFast = sys.cpuFast() } }
            Button { width: 418; size: 30; label: "Refresh news now"; onClicked: sys.refreshNews() }
        }
        Row {
            spacing: 22
            Button { width: 418; filled: sp.confirmRestart; label: sp.confirmRestart ? "Tap again: restart" : "Restart"
                     onClicked: { if (sp.confirmRestart) sys.reboot(); else { sp.confirmRestart = true; sp.confirmOff = false; disarm.restart() } } }
            Button { width: 418; filled: sp.confirmOff; label: sp.confirmOff ? "Tap again: power off" : "Power off"
                     onClicked: { if (sp.confirmOff) sys.poweroff(); else { sp.confirmOff = true; sp.confirmRestart = false; disarm.restart() } } }
        }
    }
    Timer { id: disarm; interval: 4000; onTriggered: { sp.confirmOff = false; sp.confirmRestart = false } }
}
