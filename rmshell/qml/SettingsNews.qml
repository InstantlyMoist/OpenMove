import QtQuick
// Settings > News: preset packs, the current feed list, custom feeds, and 112 Nearby (NL).
Item {
    id: sn
    width: 858
    property string tab: "packs"                 // packs | feeds | add | near
    property var packs: []                       // [{name, feeds:[[n,u,m]]}]
    property var feeds: []                       // [[name, url, max]]
    property var header: []                      // comment lines kept on write
    property int ppage: 0
    property int fpage: 0
    property string msg: ""
    // add-custom form
    property string fName: ""
    property string fUrl: ""
    property string target: ""                   // name | url | muni
    // 112
    property int radius: 2500
    property string muni: ""
    property var extra: []                       // extra tokens after the radius on the first line
    property var otherLines: []                  // other lines of p2000.conf (not municipality=)
    readonly property bool nl: root.setting("nl112", false)
    readonly property int perPage: 5

    function parseFeeds(text) {
        var out = [], hdr = []
        var ls = (text || "").split("\n")
        for (var i = 0; i < ls.length; i++) {
            var l = ls[i].trim()
            if (l === "") continue
            if (l.charAt(0) === "#") { hdr.push(l); continue }
            var p = l.split("|")
            if (p.length >= 2) out.push([p[0].trim(), p[1].trim(), parseInt(p[2]) > 0 ? parseInt(p[2]) : 5])
        }
        return { feeds: out, header: hdr }
    }
    function reload() {
        var r = parseFeeds(sys.readConfigFile("feeds.conf"))
        feeds = r.feeds
        header = r.header.length ? r.header : ["# rmnews feeds: Name|URL|max stories   (lines starting with # are ignored)"]
        var names = sys.feedPresets(), ps = []
        for (var i = 0; i < names.length; i++) ps.push({ name: names[i], feeds: parseFeeds(sys.readConfigFile("feeds/" + names[i] + ".conf")).feeds })
        packs = ps
        loadNear()
    }
    function saveFeeds(list) {
        var lines = header.slice()
        for (var i = 0; i < list.length; i++) lines.push(list[i][0] + "|" + list[i][1] + "|" + list[i][2])
        if (sys.writeConfigFile("feeds.conf", lines.join("\n") + "\n")) { feeds = list; msg = root.t("Saved. Applies at the next refresh."); return true }
        msg = root.t("Could not save feeds.conf"); return false
    }
    function hasUrl(u) { for (var i = 0; i < feeds.length; i++) if (feeds[i][1] === u) return true; return false }
    function packState(p) { var n = 0; for (var i = 0; i < p.feeds.length; i++) if (hasUrl(p.feeds[i][1])) n++; return n }
    function togglePack(p) {
        var list = feeds.slice(), n = packState(p)
        if (n === p.feeds.length) {   // all present: remove them
            list = list.filter(function (f) { for (var i = 0; i < p.feeds.length; i++) if (p.feeds[i][1] === f[1]) return false; return true })
        } else {
            for (var i = 0; i < p.feeds.length; i++) if (!hasUrl(p.feeds[i][1])) list.push(p.feeds[i].slice())
        }
        saveFeeds(list)
    }
    function removeFeed(i) { var l = feeds.slice(); l.splice(i, 1); saveFeeds(l); if (fpage * perPage >= l.length && fpage > 0) fpage-- }
    function stepMax(i, d) { var l = feeds.map(function (f) { return f.slice() }); l[i][2] = Math.max(1, Math.min(20, l[i][2] + d)); saveFeeds(l) }
    function addCustom() {
        var n = fName.replace(/\|/g, " ").trim(), u = fUrl.trim()
        if (!n || !/^https?:\/\/[^\s|]+$/.test(u)) { msg = root.t("Enter a name and a full http(s) address."); return }
        if (hasUrl(u)) { msg = root.t("That feed is already in the list."); return }
        var l = feeds.slice(); l.push([n, u, 5])
        if (!saveFeeds(l)) return
        fName = ""; fUrl = ""; target = ""; tab = "feeds"; fpage = Math.floor((l.length - 1) / perPage)
    }

    function loadNear() {
        var ls = (sys.readConfigFile("p2000.conf") || "").split("\n"), first = false, oth = []
        extra = []; muni = ""
        for (var i = 0; i < ls.length; i++) {
            var l = ls[i].trim()
            if (!l) continue
            if (l.indexOf("municipality=") === 0) { muni = l.substring(13).trim(); continue }
            if (!first && l.charAt(0) !== "#") {
                first = true
                var t = l.split(/\s+/)
                if (t.length >= 3 && parseFloat(t[2]) > 0) radius = parseFloat(t[2])
                extra = t.slice(3)
                continue
            }
            oth.push(l)
        }
        otherLines = oth
    }
    function saveNear(r, m) {
        var loc = sys.config.location || {}
        if (!loc.lat && !loc.lon) { msg = root.t("Set your location first (Location & region)."); return }
        radius = r; muni = m
        var first = loc.lat.toFixed(5) + " " + loc.lon.toFixed(5) + " " + r
        if (extra.length) first += " " + extra.join(" ")
        var lines = [first]
        if (m.trim()) lines.push("municipality=" + m.trim())
        lines = lines.concat(otherLines)
        if (sys.writeConfigFile("p2000.conf", lines.join("\n") + "\n")) { sys.restartService("rmp2000"); msg = root.t("Saved. 112 collector restarted.") }
        else msg = root.t("Could not save p2000.conf")
    }
    Component.onCompleted: reload()

    // sub-tabs
    Row { id: tabs; spacing: 8; y: 0
        Repeater {
            model: [["packs", root.t("Packs")], ["feeds", root.t("My feeds")], ["add", root.t("Add")], ["near", "112"]].filter(function (t) { return t[0] !== "near" || sn.nl })
            Btn { width: (858 - 8 * (sn.nl ? 3 : 2)) / (sn.nl ? 4 : 3); height: 80; size: 26; label: modelData[1]
                  filled: sn.tab === modelData[0] || (modelData[0] === "add" && sn.tab === "add")
                  onClicked: { sn.tab = modelData[0]; sn.target = ""; sn.msg = "" } }
        }
    }
    Serif { id: note; y: 92; width: 858; height: 36; font.pixelSize: root.fs(24); color: "#555"; elide: Text.ElideRight; text: sn.msg }

    // ---- packs ----
    Item { visible: sn.tab === "packs"; y: 134; width: 858; height: sn.height - 134
        Serif { visible: sn.packs.length === 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#666"
                text: root.t("No preset packs on this tablet. Run scripts/deploy.sh (or copy rmnews/feeds/ to /home/root/rmnews/feeds) to get them.") }
        Column { width: 858
            Repeater { model: sn.packs.slice(sn.ppage * sn.perPage, sn.ppage * sn.perPage + sn.perPage)
                Item { width: 858; height: 112
                    readonly property int have: sn.packState(modelData)
                    readonly property int all: modelData.feeds.length
                    Rectangle { width: 858; height: 2; color: "#ccc" }
                    Column { x: 0; y: 18; width: 600; spacing: 2
                        Serif { text: root.t(({ world: "World", uk: "United Kingdom", us: "United States", canada: "Canada", australia: "Australia", tech: "Technology", science: "Science", sport: "Sport", nl: "Dutch", de: "German", fr: "French" })[modelData.name] || modelData.name); font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                        Serif { width: 600; elide: Text.ElideRight; font.pixelSize: root.fs(22); color: "#666"
                                text: root.t("%1 of %2 sources · %3", have, all, modelData.feeds.map(function (f) { return f[0] }).join(", ")) } }
                        // t: "World"  // t: "United Kingdom"  // t: "United States"  // t: "Canada"  // t: "Australia"  // t: "Technology"
                        // t: "Science"  // t: "Sport"  // t: "Dutch"  // t: "German"  // t: "French"
                    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 220; height: 80; size: 26
                          label: have === all && all > 0 ? root.t("Remove") : root.t("Add"); filled: have === all && all > 0
                          onClicked: sn.togglePack(modelData) }
                }
            }
        }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 120; spacing: 12; visible: sn.packs.length > sn.perPage
            Btn { width: 274; height: 80; size: 28; label: root.t("‹ Prev"); dim: sn.ppage === 0; onClicked: if (sn.ppage > 0) sn.ppage-- }
            Serif { width: 274; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34)
                    text: (sn.ppage + 1) + " / " + Math.max(1, Math.ceil(sn.packs.length / sn.perPage)) }
            Btn { width: 274; height: 80; size: 28; label: root.t("Next ›"); dim: (sn.ppage + 1) * sn.perPage >= sn.packs.length; onClicked: if ((sn.ppage + 1) * sn.perPage < sn.packs.length) sn.ppage++ } }
        Btn { anchors.bottom: parent.bottom; width: 858; height: 90; label: root.t("Refresh news now"); filled: true; onClicked: { sys.refreshNews(); sn.msg = root.t("Refreshing... new stories appear in a minute.") } }
    }

    // ---- current feeds ----
    Item { visible: sn.tab === "feeds"; y: 134; width: 858; height: sn.height - 134
        Serif { visible: sn.feeds.length === 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#666"; text: root.t("No feeds yet. Add a pack or your own feed.") }
        Column { width: 858
            Repeater { model: sn.feeds.slice(sn.fpage * sn.perPage, sn.fpage * sn.perPage + sn.perPage)
                Item { width: 858; height: 112
                    readonly property int gi: sn.fpage * sn.perPage + index
                    Rectangle { width: 858; height: 2; color: "#ccc" }
                    Column { x: 0; y: 18; width: 400; spacing: 2
                        Serif { width: 400; elide: Text.ElideRight; text: modelData[0]; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                        Serif { width: 400; elide: Text.ElideMiddle; font.pixelSize: root.fs(20); color: "#777"; text: modelData[1].replace(/^https?:\/\//, "") } }
                    Btn { x: 410; anchors.verticalCenter: parent.verticalCenter; width: 76; height: 76; size: 34; label: "−"; onClicked: sn.stepMax(gi, -1) }
                    Serif { x: 490; width: 60; height: 112; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34); text: modelData[2] }
                    Btn { x: 554; anchors.verticalCenter: parent.verticalCenter; width: 76; height: 76; size: 34; label: "+"; onClicked: sn.stepMax(gi, 1) }
                    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 210; height: 76; size: 24; label: root.t("Remove"); onClicked: sn.removeFeed(gi) }
                }
            }
        }
        Caps { anchors.bottom: parent.bottom; anchors.bottomMargin: 210; color: "#777"; font.pixelSize: root.fs(18); text: root.t("STORIES PER FEED: − / +") }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 120; spacing: 12; visible: sn.feeds.length > sn.perPage
            Btn { width: 274; height: 80; size: 28; label: root.t("‹ Prev"); dim: sn.fpage === 0; onClicked: if (sn.fpage > 0) sn.fpage-- }
            Serif { width: 274; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(34)
                    text: (sn.fpage + 1) + " / " + Math.max(1, Math.ceil(sn.feeds.length / sn.perPage)) }
            Btn { width: 274; height: 80; size: 28; label: root.t("Next ›"); dim: (sn.fpage + 1) * sn.perPage >= sn.feeds.length; onClicked: if ((sn.fpage + 1) * sn.perPage < sn.feeds.length) sn.fpage++ } }
        Btn { anchors.bottom: parent.bottom; width: 858; height: 90; label: root.t("Refresh news now"); filled: true; onClicked: { sys.refreshNews(); sn.msg = root.t("Refreshing... new stories appear in a minute.") } }
    }

    // ---- add custom ----
    Item { visible: sn.tab === "add"; y: 134; width: 858; height: sn.height - 134
        Column { width: 858; spacing: 14
            Caps { text: root.t("FEED NAME"); color: "#777"; font.pixelSize: root.fs(18) }
            Rectangle { width: 858; height: 84; radius: 12; border.width: sn.target === "name" ? 5 : 3
                Serif { x: 16; width: 826; height: 84; verticalAlignment: Text.AlignVCenter; elide: Text.ElideLeft; font.pixelSize: root.fs(36); color: sn.fName ? "black" : "#777"
                        text: sn.fName ? sn.fName + (sn.target === "name" ? "|" : "") : (sn.target === "name" ? "|" : root.t("My blog")) }
                MouseArea { anchors.fill: parent; onClicked: { sn.target = "name"; kb.text = sn.fName; kb.shift = !sn.fName.length } } }
            Caps { text: root.t("FEED ADDRESS (RSS OR ATOM)"); color: "#777"; font.pixelSize: root.fs(18) }
            Rectangle { width: 858; height: 84; radius: 12; border.width: sn.target === "url" ? 5 : 3
                Serif { x: 16; width: 826; height: 84; verticalAlignment: Text.AlignVCenter; elide: Text.ElideLeft; font.pixelSize: root.fs(30); color: sn.fUrl ? "black" : "#777"
                        text: sn.fUrl ? sn.fUrl + (sn.target === "url" ? "|" : "") : (sn.target === "url" ? "|" : "https://example.com/feed.xml") }
                MouseArea { anchors.fill: parent; onClicked: { sn.target = "url"; kb.text = sn.fUrl; kb.shift = false } } }
            Row { spacing: 12
                Btn { width: 423; height: 90; label: root.t("Add feed"); filled: true; onClicked: sn.addCustom() }
                Btn { width: 423; height: 90; label: root.t("Clear"); onClicked: { sn.fName = ""; sn.fUrl = ""; kb.text = "" } } }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(22); color: "#666"
                    text: root.t("Tap a box, then type. The feed shows up in My feeds with 5 stories; change that there.") }
        }
    }

    // ---- 112 nearby ----
    Item { visible: sn.tab === "near"; y: 134; width: 858; height: sn.height - 134
        Column { width: 858; spacing: 22
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#444"
                    text: sys.config.location && sys.config.location.name ? root.t("112 Nearby shows emergency alerts (P2000) within this distance of your home location (%1).", sys.config.location.name) : root.t("112 Nearby shows emergency alerts (P2000) within this distance of your home location.") }
            Column { width: 858; spacing: 8
                Caps { text: root.t("RADIUS"); color: "#777"; font.pixelSize: root.fs(18) }
                Row { spacing: 10
                    Repeater { model: [[1000, "1 km"], [2500, "2.5 km"], [5000, "5 km"], [10000, "10 km"]]
                        Btn { width: 205; height: 80; size: 28; label: modelData[1]; filled: sn.radius === modelData[0]
                              onClicked: sn.saveNear(modelData[0], sn.muni) } } } }
            Column { width: 858; spacing: 8
                Caps { text: root.t("MUNICIPALITY (OPTIONAL, MORE ACCURATE STREET LOOKUPS)"); color: "#777"; font.pixelSize: root.fs(18) }
                Rectangle { width: 858; height: 84; radius: 12; border.width: sn.target === "muni" ? 5 : 3
                    Serif { x: 16; width: 826; height: 84; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(36); color: sn.muni ? "black" : "#777"
                            text: sn.muni ? sn.muni + (sn.target === "muni" ? "|" : "") : (sn.target === "muni" ? "|" : "Amsterdam") }
                    MouseArea { anchors.fill: parent; onClicked: { sn.target = "muni"; kb.text = sn.muni; kb.shift = !sn.muni.length } } }
                Row { spacing: 12
                    Btn { width: 423; height: 80; size: 28; label: root.t("Save"); filled: true; onClicked: { sn.target = ""; sn.saveNear(sn.radius, sn.muni) } }
                    Btn { width: 423; height: 80; size: 28; label: root.t("Clear"); onClicked: { sn.target = ""; sn.muni = ""; sn.saveNear(sn.radius, "") } } } }
        }
    }

    Keyboard { id: kb; visible: sn.target !== ""; anchors.bottom: parent.bottom
        onTextChanged: { if (sn.target === "name") sn.fName = text; else if (sn.target === "url") sn.fUrl = text; else if (sn.target === "muni") sn.muni = text }
        onEnter: { sn.target = "" }
        onHide: sn.target = "" }
}
