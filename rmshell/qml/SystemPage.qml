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
        var mk = sys.marker < 0 ? "" : " · " + (sys.markerCharging ? root.t("Marker %1%, charging", sys.marker) : sys.markerDocked || !sys.markerSeen ? root.t("Marker %1%", sys.marker) : root.t("Marker %1% (%2)", sys.marker, sys.markerSeen))
        // values from C++ (sys.network, sys.systemInfo):
        // t: "Wi-Fi off"
        // t: "Wi-Fi: no connection"
        // t: "%1 GB free of %2 GB"
        // t: "%1 h %2 min"
        // t: "n/a"
        var r = [[root.t("Battery"), (sys.battery >= 0 ? (sys.charging ? root.t("%1%, charging", sys.battery) : sys.battery + "%") : root.t("n/a") + (sys.charging ? root.t(", charging") : "")) + mk], [root.t("Network"), root.t(sys.network)],
                 [root.t("Storage"), root.t(sp.info.storage)], [root.t("Temperature"), root.t(sp.info.temperature)], [root.t("Uptime"), root.t(sp.info.uptime)],
                 [root.t("OS build"), sp.info.os], [root.t("Kernel"), sp.info.kernel], [root.t("News"), sys.newsUpdated ? root.t("updated %1", sys.newsUpdated) : root.t("never")]]
        if (JSON.stringify(r) !== JSON.stringify(sp.rows)) sp.rows = r
    }
    Component.onCompleted: setRows()
    Connections {
        target: sys
        function onStatusChanged() { sp.setRows() }
        function onHeadlinesChanged() { sp.setRows() }
        function onMarkerChanged() { sp.setRows() }
    }
    Header { id: sh; title: root.t("System") }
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
        Button { width: 858; label: root.t("Open the reMarkable app"); onClicked: sys.openNotebooks() }
        Button { width: 858; label: sp.bootLauncher ? root.t("Start up in: this launcher") : root.t("Start up in: reMarkable home")
                 onClicked: { sys.setBootToLauncher(!sp.bootLauncher); sp.bootLauncher = sys.bootToLauncher() } }
        Row {
            spacing: 22
            Button { width: 418; size: 30; label: sp.cpuFast ? root.t("CPU: full speed") : root.t("CPU: power saving")
                     onClicked: { sys.setCpuFast(!sp.cpuFast); sp.cpuFast = sys.cpuFast() } }
            Button { width: 418; size: 30; label: root.t("Refresh news now"); onClicked: sys.refreshNews() }
        }
        Row {
            spacing: 22
            Button { width: 418; filled: sp.confirmRestart; label: sp.confirmRestart ? root.t("Tap again: restart") : root.t("Restart")
                     onClicked: { if (sp.confirmRestart) sys.reboot(); else { sp.confirmRestart = true; sp.confirmOff = false; disarm.restart() } } }
            Button { width: 418; filled: sp.confirmOff; label: sp.confirmOff ? root.t("Tap again: power off") : root.t("Power off")
                     onClicked: { if (sp.confirmOff) sys.poweroff(); else { sp.confirmOff = true; sp.confirmRestart = false; disarm.restart() } } }
        }
    }
    Timer { id: disarm; interval: 4000; onTriggered: { sp.confirmOff = false; sp.confirmRestart = false } }
}
