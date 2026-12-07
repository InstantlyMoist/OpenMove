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
    readonly property int perPage: 6
    function human(b) { return b < 1024 ? b + " B" : b < 1048576 ? (b / 1024).toFixed(1) + " KB" : (b / 1048576).toFixed(1) + " MB" }
    function label(n) { var s = n.replace(/\.json$/, "").replace(/[-_]/g, " "); return s.charAt(0).toUpperCase() + s.slice(1) }
    function reload() {
        var f = sys.dataFiles() || []
        f = f.slice().sort(function (a, b) { return a.name < b.name ? -1 : 1 })
        files = f
        if (page * perPage >= f.length && page > 0) page = Math.max(0, Math.ceil(f.length / perPage) - 1)
        info = sys.systemInfo()
    }
    function total() { var t = 0; for (var i = 0; i < files.length; i++) t += files[i].size; return t }
    Component.onCompleted: reload()

    Row { id: tabs; spacing: 8
        Repeater { model: [["data", "Saved data"], ["about", "About"]]
            Btn { width: 425; height: 80; size: 26; label: modelData[1]; filled: sd.tab === modelData[0]; onClicked: { sd.tab = modelData[0]; sd.armed = "" } } } }

    Item { visible: sd.tab === "data"; y: 96; width: 858; height: sd.height - 96
        Serif { id: stor; width: 858; font.pixelSize: 28; color: "#444"; wrapMode: Text.WordWrap
                text: "Storage: " + (sd.info.storage || "n/a") + "\nSaved app data: " + sd.human(sd.total()) + " in " + sd.files.length + " files" }
        Column { y: stor.height + 12; width: 858
            Repeater { model: sd.files.slice(sd.page * sd.perPage, sd.page * sd.perPage + sd.perPage)
                Item { width: 858; height: 108
                    readonly property bool isArmed: sd.armed === modelData.name
                    Rectangle { width: 858; height: 2; color: "#ccc" }
                    Column { y: 18; width: 440; spacing: 2
                        Serif { width: 440; elide: Text.ElideRight; text: sd.label(modelData.name); font.pixelSize: 36; font.weight: Font.DemiBold }
                        Serif { font.pixelSize: 22; color: "#666"; text: sd.human(modelData.size) } }
                    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 390; height: 80; size: 26
                          label: isArmed ? "Tap again to delete" : "Reset"; filled: isArmed
                          onClicked: {
                              if (!isArmed) { sd.armed = modelData.name; return }
                              sd.armed = ""; sys.removeData(modelData.name.replace(/\.json$/, "")); sd.reload()
                          } }
                }
            }
        }
        Serif { visible: sd.files.length === 0; y: stor.height + 20; width: 858; font.pixelSize: 28; color: "#666"; text: "No saved app data." }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 20; spacing: 12; visible: sd.files.length > sd.perPage
            Btn { width: 274; height: 80; size: 28; label: "‹ Prev"; dim: sd.page === 0; onClicked: { sd.armed = ""; if (sd.page > 0) sd.page-- } }
            Serif { width: 274; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: 34
                    text: (sd.page + 1) + " / " + Math.max(1, Math.ceil(sd.files.length / sd.perPage)) }
            Btn { width: 274; height: 80; size: 28; label: "Next ›"; dim: (sd.page + 1) * sd.perPage >= sd.files.length; onClicked: { sd.armed = ""; if ((sd.page + 1) * sd.perPage < sd.files.length) sd.page++ } } }
    }

    Column { visible: sd.tab === "about"; y: 110; width: 858; spacing: 18
        Serif { text: "OpenMove"; font.pixelSize: 64; font.weight: Font.DemiBold }
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: 28; color: "#444"; text: "A calm launcher with apps, games, news and an offline AI for the reMarkable Paper Pro Move." }
        Serif { text: "github.com/InstantlyMoist/OpenMove"; font.pixelSize: 32; color: root.blue }
        SetToggle { label: "SEND CRASH REPORTS AND METRICS TO REMARKABLE"; path: "privacy.telemetry"; dflt: true
                    note: "reMarkable's Memfault service. Off stops it while OpenMove is in use (until the next reboot without OpenMove)." }
        Rectangle { width: 858; height: 2; color: "black" }
        Repeater { model: [["OPENMOVE", sd.info.openmove || "dev"], ["OS VERSION", (sd.info.os || "n/a").trim()], ["KERNEL", sd.info.kernel || "n/a"], ["STORAGE", sd.info.storage || "n/a"],
                           ["UPTIME", sd.info.uptime || "n/a"], ["TEMPERATURE", sd.info.temperature || "n/a"], ["BATTERY", sys.battery >= 0 ? sys.battery + " %" + (sys.charging ? " (charging)" : "") : "n/a"]]
            Column { width: 858; spacing: 2
                Caps { text: modelData[0]; color: "#777"; font.pixelSize: 16 }
                Serif { width: 858; elide: Text.ElideRight; text: modelData[1]; font.pixelSize: 32 } } }
    }
}
