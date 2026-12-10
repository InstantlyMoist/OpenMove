import QtQuick
// Settings > Data & about: storage, per-app saved data (two-tap delete), about.
Item {
    id: sd
    width: 858
    property string tab: "data"                  // data | about
    property var files: []
    property int page: 0
    property string armed: ""                    // file name waiting for the second tap
    property var info: ({})
    property var upd: ({})                       // last answer of sys.checkUpdate()
    property string updText: ""                  // progress / error line
    property bool updBusy: false
    property bool testTyping: false              // typing a test build's name
    property var report: null                    // sys.problemReport() while the report screen is open
    readonly property int perPage: 6
    function human(b) { return b < 1024 ? b + " B" : b < 1048576 ? (b / 1024).toFixed(1) + " KB" : (b / 1048576).toFixed(1) + " MB" }
    // saved-data file -> the app's name in the apps list (root.appTabs), "<App> (<part>)" for files like earthlive_iss
    readonly property var appNames: {
        var m = { golfsol: "Golf", hn: "Hacker News" }
        root.appTabs.forEach(function (t) { t[1].forEach(function (sec) { sec[1].forEach(function (a) {
            var id = a[1].replace(/^app:/, "").toLowerCase(); if (!m[id]) m[id] = a[0] }) }) })
        return m
    }
    function label(n) {
        var b = n.replace(/\.json$/, "")
        var k = b.replace(/[-_ ]/g, "").toLowerCase()
        if (appNames[k]) return appNames[k]
        var parts = b.split(/[-_]/)
        if (parts.length > 1 && appNames[parts[0].toLowerCase()]) return appNames[parts[0].toLowerCase()] + " (" + parts.slice(1).join(" ") + ")"
        var s = b.replace(/[-_]/g, " "); return s.charAt(0).toUpperCase() + s.slice(1)
    }
    function reload() {
        var f = sys.dataFiles() || []
        f = f.slice().sort(function (a, b) { return a.name < b.name ? -1 : 1 })
        files = f
        if (page * perPage >= f.length && page > 0) page = Math.max(0, Math.ceil(f.length / perPage) - 1)
        info = sys.systemInfo()
    }
    function total() { var t = 0; for (var i = 0; i < files.length; i++) t += files[i].size; return t }
    Component.onCompleted: reload()
    Connections {
        target: sys
        function onUpdateInfo(i) {
            sd.updBusy = false
            if (i.error) { sd.upd = ({}); sd.updText = i.error; return }
            sd.upd = i
            sd.updText = i.newer ? "" : "OpenMove is up to date."
            if (i.test) sd.updText = "Test build \"" + i.test + "\". It may have bugs: it's meant for trying one fix. Check for updates later to go back to the normal version."
        }
        function onUpdateProgress(t) { sd.updText = t }
        function onUpdateFailed(m) { sd.updBusy = false; sd.updText = m }
    }

    Row { id: tabs; spacing: 8
        Repeater { model: [["data", "Saved data"], ["about", "About"]]
            Btn { width: 425; height: 80; size: 26; label: modelData[1]; filled: sd.tab === modelData[0]; onClicked: { sd.tab = modelData[0]; sd.armed = "" } } } }

    Item { visible: sd.tab === "data"; y: 96; width: 858; height: sd.height - 96
        Serif { id: stor; width: 858; font.pixelSize: root.fs(28); color: "#444"; wrapMode: Text.WordWrap
                text: "Storage: " + (sd.info.storage || "n/a") + "\nSaved app data: " + sd.human(sd.total()) + " in " + sd.files.length + " files" }
        Column { y: stor.height + 12; width: 858
            Repeater { model: sd.files.slice(sd.page * sd.perPage, sd.page * sd.perPage + sd.perPage)
                Item { width: 858; height: 108
                    readonly property bool isArmed: sd.armed === modelData.name
                    Rectangle { width: 858; height: 2; color: "#ccc" }
                    Column { y: 18; width: 440; spacing: 2
                        Serif { width: 440; elide: Text.ElideRight; text: sd.label(modelData.name); font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
                        Serif { font.pixelSize: root.fs(22); color: "#666"; text: sd.human(modelData.size) } }
                    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 390; height: 80; size: 26
                          label: isArmed ? "Tap again to delete" : "Reset"; filled: isArmed
                          onClicked: {
                              if (!isArmed) { sd.armed = modelData.name; return }
                              sd.armed = ""; sys.removeData(modelData.name.replace(/\.json$/, "")); sd.reload()
                          } }
                }
            }
        }
        Serif { visible: sd.files.length === 0; y: stor.height + 20; width: 858; font.pixelSize: root.fs(28); color: "#666"; text: "No saved app data." }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 20; spacing: 12; visible: sd.files.length > sd.perPage
            Btn { width: 274; height: 80; size: 28; label: "‹ Prev"; dim: sd.page === 0; onClicked: { sd.armed = ""; if (sd.page > 0) sd.page-- } }
            Serif { width: 274; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34)
                    text: (sd.page + 1) + " / " + Math.max(1, Math.ceil(sd.files.length / sd.perPage)) }
            Btn { width: 274; height: 80; size: 28; label: "Next ›"; dim: (sd.page + 1) * sd.perPage >= sd.files.length; onClicked: { sd.armed = ""; if ((sd.page + 1) * sd.perPage < sd.files.length) sd.page++ } } }
    }

    Column { visible: sd.tab === "about" && !sd.report && !sd.testTyping; y: 110; width: 858; spacing: 18
        Serif { text: "OpenMove"; font.pixelSize: root.fs(64); font.weight: Font.DemiBold }
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#444"; text: "A calm launcher with apps, games, news and an offline AI for the reMarkable Paper Pro Move." }
        Serif { text: "github.com/InstantlyMoist/OpenMove"; font.pixelSize: root.fs(32); color: root.blue }
        Rectangle { width: 858; height: 2; color: "black" }
        Serif { text: "Version " + (sd.info.openmove || "dev"); font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
        Btn { width: 858; height: 80; size: 28; label: sd.updBusy ? "Working..." : "Check for updates"; dim: sd.updBusy
              onClicked: { if (sd.updBusy) return; sd.updBusy = true; sd.upd = ({}); sd.updText = "Asking GitHub..."; sys.checkUpdate() } }
        Serif { visible: !!sd.upd.latest; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30)
                text: (sd.upd.test ? "Test build: " : "Latest: ") + (sd.upd.latest || "") + (sd.upd.newer ? "" : " (nothing newer)") }
        Serif { visible: !!sd.upd.latest && sd.upd.newer && !!sd.upd.notes; width: 858; wrapMode: Text.WordWrap; maximumLineCount: 9; elide: Text.ElideRight
                font.pixelSize: root.fs(24); color: "#444"; text: (sd.upd.notes || "").split("\n").slice(0, 9).join("\n") }
        Btn { visible: !!sd.upd.latest && sd.upd.newer && sd.upd.installable && !sd.updBusy; width: 858; height: 80; size: 28; filled: true
              label: (sd.upd.onTest && !sd.upd.test ? "Back to " : "Install ") + (sd.upd.latest || "")
              onClicked: { sd.updBusy = true; sd.updText = "Starting..."; sys.installUpdate() } }
        Serif { visible: !!sd.upd.latest && sd.upd.newer && !sd.upd.installable; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#444"
                text: "This release has no bundle for the tablet yet. See " + (sd.upd.url || "GitHub") }
        Serif { visible: sd.updText !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); text: sd.updText }
        SetToggle { label: "CHECK FOR UPDATES WEEKLY"; path: "updates.check"; dflt: false
                    note: "Looks when you open Settings and shows a notice there. Never installs by itself." }
        Btn { width: 858; height: 80; size: 28; label: "Report a problem..."; onClicked: sd.report = sys.problemReport() }
        Btn { width: 858; height: 80; size: 28; label: "Try a test build..."; dim: sd.updBusy
              onClicked: { if (sd.updBusy) return; tkb.text = ""; sd.testTyping = true } }
        Rectangle { width: 858; height: 2; color: "black" }
        SetToggle { label: "SEND CRASH REPORTS AND METRICS TO REMARKABLE"; path: "privacy.telemetry"; dflt: true
                    note: "reMarkable's Memfault service. Off stops it while OpenMove is in use (until the next reboot without OpenMove)." }
        Rectangle { width: 858; height: 2; color: "black" }
        Repeater { model: [["OPENMOVE", sd.info.openmove || "dev"], ["OS VERSION", (sd.info.os || "n/a").trim()], ["KERNEL", sd.info.kernel || "n/a"], ["STORAGE", sd.info.storage || "n/a"],
                           ["UPTIME", sd.info.uptime || "n/a"], ["TEMPERATURE", sd.info.temperature || "n/a"], ["BATTERY", sys.battery >= 0 ? sys.battery + " %" + (sys.charging ? " (charging)" : "") : "n/a"]]
            Column { width: 858; spacing: 2
                Caps { text: modelData[0]; color: "#777"; font.pixelSize: root.fs(18) }
                Serif { width: 858; elide: Text.ElideRight; text: modelData[1]; font.pixelSize: root.fs(32) } } }
    }
    // test builds: a name someone was given (a pre-release tagged test-<name>, made by scripts/test-build.sh)
    Rectangle { visible: sd.testTyping; anchors.fill: parent; color: "white"; z: 50
        MouseArea { anchors.fill: parent }
        Column { y: 20; width: 858; spacing: 16
            Serif { text: "Try a test build"; font.pixelSize: root.fs(48); font.weight: Font.DemiBold }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#444"
                    text: "Type the name of the test build (the branch) you were asked to try. It replaces the installed version; Check for updates takes you back to the normal one." }
            Rectangle { width: 858; height: 90; border.width: 3; radius: 6
                Serif { x: 20; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(34)
                        text: tkb.text.length ? tkb.text : "e.g. fix/pen-older-versions"; color: tkb.text.length ? "black" : "#777" } }
            Row { spacing: 18
                Btn { width: 420; height: 84; size: 28; label: "Cancel"; onClicked: sd.testTyping = false }
                Btn { width: 420; height: 84; size: 28; label: "Find it"; filled: true; dim: !tkb.text.trim().length; onClicked: sd.findTest() } }
        }
        Keyboard { id: tkb; anchors.bottom: parent.bottom; onEnter: sd.findTest(); onHide: sd.testTyping = false }
    }
    function findTest() {
        if (!tkb.text.trim().length) return
        testTyping = false; tab = "about"; updBusy = true; upd = ({}); updText = "Asking GitHub..."
        sys.checkUpdate(tkb.text)
    }
    // problem report: a QR code that opens a pre-filled GitHub issue on a phone. Nothing leaves the tablet by itself.
    Rectangle { visible: !!sd.report; anchors.fill: parent; color: "white"; z: 50
        MouseArea { anchors.fill: parent }
        Column { y: 0; width: 858; spacing: 14
            Serif { text: "Report a problem"; font.pixelSize: root.fs(48); font.weight: Font.DemiBold }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#444"
                    text: "Scan this with your phone. It opens a new GitHub issue with the report below filled in; add what you did just before, then send it. Nothing is sent from the tablet." }
            QrView { width: 858; height: 760; text: sd.report ? sd.report.url : "" }
            Caps { text: "WHAT THE REPORT CONTAINS"; color: "#777"; font.pixelSize: root.fs(18) }
            Text { width: 858; height: 220; clip: true; wrapMode: Text.WrapAnywhere; font.family: "DejaVu Sans Mono"; font.pixelSize: 15; color: "#333"; maximumLineCount: 12
                   text: sd.report ? sd.report.text : "" }
            Btn { width: 858; height: 84; size: 28; label: "Done"; onClicked: sd.report = null }
        }
    }
}
