import QtQuick
import Rmshell 1.0
import "MapsLib.js" as M
// Maps: offline OpenStreetMap maps, one per region, downloaded on request from download.mapsforge.org (Mapsforge
// map files, saved as <home>/maps/<id>/region.map; our own map.omp packs copied by hand work too).
// Home lists the maps found on the tablet (<home>/maps/*/pack.json, no network needed) and saved places;
// the map is drawn by MapView (C++) and moves on drag (redrawn on release) with +/- and arrow
// buttons; Search finds places in the open region (its name index is built right after the download); Save keeps a spot.
// Map data © OpenStreetMap contributors (ODbL).
Item {
    id: mp
    anchors.fill: parent
    readonly property int pageSize: 4           // search results and the like
    readonly property int dlPageSize: 6         // maps and folders on the download screen

    property string screen: "home"              // home | map | search | download | saved
    property string openId: ""                  // the pack on the map
    property real vLon: 6.13
    property real vLat: 49.61
    property real vZoom: 13
    property int pg: 0                          // paging for the current list
    property var results: []
    property string msg: ""
    property var installed: []                  // ids of packs whose map file is on the tablet
    property var localPacks: []                 // [{id, name, bytes, date, box}] read from <folder>/*/pack.json
    property var bookmarks: []
    property int bmPage: 0
    property string dlPath: ""                  // the folder being browsed on the server: "" (continents), "europe/", "europe/germany/"
    property var rows: []                       // what it holds: folders {dir, title, path} and maps (M.mapEntry)
    property string listStatus: "loading"       // loading | ok | cached | error
    property int listReq: 0
    readonly property string folder: mv.mapsFolder
    readonly property bool hasInstalled: installed.length > 0

    Component.onCompleted: {
        bookmarks = JSON.parse(sys.readData("maps") || "{}").bookmarks || []
        refresh()
        // screenshot hook: app:Maps#map opens the first installed region
        if (root.page.indexOf("#map") > 0 && installed.length) openPack(installed[0])
        if (root.page.indexOf("#download") > 0) { screen = "download"; openDir((/#download=([a-z0-9\/-]*)/.exec(root.page) || ["", ""])[1]) }   // #download=europe/ for screenshots
        if (root.page.indexOf("#search") > 0) screen = "search"   // for screenshots
    }
    Component.onDestruction: { if (dl.running) dl.cancel() }

    function saveBookmarks() { sys.writeData("maps", JSON.stringify({ bookmarks: bookmarks })) }
    function refresh() {
        var list = mv.installedPacks(), got = []
        for (var i = 0; i < list.length; i++) got.push(list[i].id)
        localPacks = list
        installed = got
    }
    function packById(id) { for (var i = 0; i < rows.length; i++) if (!rows[i].dir && rows[i].id === id) return rows[i]; return null }
    function cacheKey(path) { return "mapsdir-" + (path === "" ? "root" : path.replace(/\//g, "_")) }
    // the listing of a server folder: the cached copy first (works offline), then the live one
    function rowsOf(path, html) {
        var out = [], list = M.parseListing(html)
        for (var i = 0; i < list.length; i++) {
            if (list[i].dir) out.push({ dir: true, title: list[i].title, path: path + list[i].href, date: list[i].date })
            else { var e = M.mapEntry(path, list[i]); if (e) { e.dir = false; out.push(e) } }
        }
        return out
    }
    function openDir(path) {
        dlPath = path; pg = 0; rows = []; listStatus = "loading"
        try { var c = JSON.parse(sys.readData(cacheKey(path)) || "null"); if (c && c.rows && c.rows.length) { rows = c.rows; listStatus = "cached" } } catch (e) {}
        var url = M.mapsUrl(path)
        if (url === "") return
        var x = new XMLHttpRequest(), id = ++listReq
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE || id !== listReq) return      // a newer page was opened meanwhile
            var got = x.status === 200 ? rowsOf(path, x.responseText) : []
            if (got.length) { rows = got; listStatus = "ok"; sys.writeData(cacheKey(path), JSON.stringify({ rows: got })) }
            else listStatus = rows.length ? "cached" : "error"
        }
        x.open("GET", url); x.setRequestHeader("Api-User-Agent", "rmshell/1.0"); x.send()
    }
    function parentPath(path) { var p = path.replace(/\/$/, ""); var i = p.lastIndexOf("/"); return i < 0 ? "" : p.slice(0, i + 1) }
    function dirTitle(path) { return path === "" ? root.t("Maps") : M.regionName(path.replace(/\/$/, "").split("/").pop()) }
    function localById(id) { for (var i = 0; i < localPacks.length; i++) if (localPacks[i].id === id) return localPacks[i]; return null }
    function nameOf(id) { var l = localById(id); if (l) return l.name; var p = packById(id); return p ? p.name : id }
    function openPack(id, lon, lat, zoom) {
        openId = id
        if (mv.packDir !== folder + "/" + id || !mv.loaded) mv.packDir = folder + "/" + id    // the same one stays loaded (its name index may be building)
        if (lon !== undefined) { vLon = lon; vLat = lat; vZoom = zoom }
        else if (mv.loaded && mv.box.minLon !== undefined) {
            var v = M.fitView(mv.box, 858, 1060); vLon = v.lon; vLat = v.lat; vZoom = Math.min(v.zoom, 14)
        }
        screen = "map"
    }
    function zoomBy(d) { vZoom = M.clampZoom(vZoom + d) }
    function panPx(dx, dy) { var c = M.panCenter(vLon, vLat, dx, dy, vZoom); vLon = c.lon; vLat = c.lat }
    function runSearch() {
        results = mv.search(kb.text, 60, vLon, vLat)
        pg = 0
        msg = kb.text.trim() === "" ? "" : (results.length ? "" : root.t("Nothing found in %1 for \"%2\". Try a shorter word.", nameOf(openId), kb.text))
    }
    function nearestName() {
        var best = mv.nearestName(vLon, vLat)
        return best !== "" ? best : root.t("Spot %1", bookmarks.length + 1)
    }
    function pageItems(list, size) { var n = size || pageSize; return list.slice(pg * n, pg * n + n) }
    function pageCount(list, size) { return Math.max(1, Math.ceil(list.length / (size || pageSize))) }

    MapView { id: mv; visible: mp.screen === "map"; x: 0; y: 230; width: 858; height: 1060
              centerLon: mp.vLon; centerLat: mp.vLat; zoom: mp.vZoom }

    FileDownload { id: dl
        property string pack: ""
        property var entry: null
        onFinished: (ok, text) => {
            if (ok) {
                // no checksum is published for these files: the Mapsforge header (magic, version, file size) has to agree
                var f = mp.folder + "/" + pack + "/region.map"
                if (!mv.verifyMapsforge(f)) { LineProcess.removePath(f); mp.msg = root.t("The downloaded file is damaged. Tap Download to try again."); return }
                mv.writeMapsforgeInfo(pack, entry ? entry.name : pack, entry ? entry.url : "", entry ? entry.date : "")
                mp.refresh()
                mv.packDir = mp.folder + "/" + pack       // opens it quietly: this starts the name index for search
                mp.msg = root.t("Downloaded %1.", mp.nameOf(pack))
            }
            else mp.msg = root.t("The download did not finish (%1). Check the Wi-Fi and tap Download again to carry on.", text)
        } }
    function startDownload(e) {
        if (dl.running) { msg = root.t("Wait for the current download to finish, or pause it."); return }
        msg = ""; dl.pack = e.id; dl.entry = e
        dl.start(e.url, folder + "/" + e.id + "/region.map", "")
    }

    // ───────── HOME: installed regions, saved places ─────────
    Item {
        visible: mp.screen === "home"
        anchors.fill: parent
        AppHeader { id: hd; title: root.t("Maps"); note: browser.portal ? root.t("WI-FI NEEDS LOGIN · OPEN ›") : sys.network.indexOf("Wi-Fi 1") === 0 ? root.t("ONLINE") : root.t("OFFLINE") }   // same test as the home screen
        Text {
            id: intro; x: 40; y: 150; width: 778; wrapMode: Text.WordWrap
            font.family: root.sans; font.pixelSize: root.fs(28); color: "black"
            text: mp.hasInstalled
                  ? root.t("Tap a region to open its map. Downloaded maps work without Wi-Fi.")
                  : root.t("No maps on the tablet yet. Tap Download maps, pick a region and it is saved here for offline use.")
        }
        Text { id: note; x: 40; y: 150 + intro.height + 16; width: 778; wrapMode: Text.WordWrap
               visible: mp.msg !== ""; font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent; text: mp.msg }

        Text { id: regionsHead; visible: mp.localPacks.length > 0; x: 40; y: note.y + (note.visible ? note.height + 24 : 0) + 4; font.family: root.sans; font.pixelSize: root.fs(22)
               font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("REGIONS ON THIS TABLET") }
        Column {
            id: regionList; x: 40; y: regionsHead.y + (regionsHead.visible ? 44 : 0); width: 778; spacing: 14
            Repeater {
                model: mp.localPacks
                Row {
                    spacing: 14
                    Btn { width: 560; height: 92; label: root.t("Open %1", modelData.name) + "  ·  " + M.sizeLabel(modelData.bytes); size: 30; filled: true; onClicked: mp.openPack(modelData.id) }
                    Btn { width: 204; height: 92; label: root.t("Remove"); size: 28; dim: false
                          onClicked: { var nm = modelData.name; if (modelData.id) LineProcess.removePath(mp.folder + "/" + modelData.id); mp.msg = root.t("Removed %1.", nm); mp.refresh() } }
                }
            }
        }
        Btn { id: dlBtn; x: 40; y: regionList.y + regionList.height + 30; width: 778; height: 92; size: 30
              label: root.t("Download maps"); onClicked: { mp.openDir(""); mp.screen = "download" } }
        Text {
            id: savedHead; x: 40; y: dlBtn.y + dlBtn.height + 36; font.family: root.sans; font.pixelSize: root.fs(22)
            font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("SAVED PLACES")
            visible: mp.bookmarks.length > 0
        }
        Column {
            x: 40; y: savedHead.y + 44; width: 778; spacing: 14; visible: mp.bookmarks.length > 0
            Repeater {
                model: Math.max(0, Math.min(4, mp.bookmarks.length - mp.bmPage * 4))
                Row {
                    spacing: 14
                    readonly property int bi: mp.bookmarks.length - 1 - (mp.bmPage * 4 + index)
                    Btn { width: 640; height: 88; size: 28; label: mp.bookmarks[parent.bi].name + "  ·  " + mp.nameOf(mp.bookmarks[parent.bi].pack || "")
                          onClicked: { var b = mp.bookmarks[parent.bi]; mp.openPack(b.pack, b.lon, b.lat, b.zoom) } }
                    Btn { width: 124; height: 88; size: 24; label: root.t("Delete"); dim: true
                          onClicked: { mp.bookmarks = M.removeBookmark(mp.bookmarks, parent.bi); mp.saveBookmarks()
                                       if (mp.bmPage * 4 >= mp.bookmarks.length) mp.bmPage = Math.max(0, Math.ceil(mp.bookmarks.length / 4) - 1) } }
                }
            }
        }
        Row {
            x: 40; y: 1400; spacing: 14; visible: mp.bookmarks.length > 4
            Btn { width: 382; height: 70; size: 24; label: root.t("‹ Newer"); dim: mp.bmPage === 0; onClicked: if (mp.bmPage > 0) mp.bmPage-- }
            Btn { width: 382; height: 70; size: 24; label: root.t("Older ›"); dim: (mp.bmPage + 1) * 4 >= mp.bookmarks.length; onClicked: if ((mp.bmPage + 1) * 4 < mp.bookmarks.length) mp.bmPage++ }
        }
        Text { x: 40; y: 1500; width: 778; font.family: root.sans; font.pixelSize: root.fs(18); color: "#777"
               text: root.t("Map data © OpenStreetMap contributors (ODbL).") }
    }

    // ───────── DOWNLOAD: browse download.mapsforge.org (continent, country, region) ─────────
    Item {
        visible: mp.screen === "download"
        anchors.fill: parent
        AppHeader { title: root.t("Maps"); note: root.t("DOWNLOAD") }
        Btn { x: 40; y: 140; width: 778; height: 84; size: 26
              label: mp.dlPath === "" ? root.t("‹ Back to my maps") : mp.parentPath(mp.dlPath) === "" ? root.t("‹ Back to all continents") : root.t("‹ Back to %1", mp.dirTitle(mp.parentPath(mp.dlPath)))
              onClicked: { if (mp.dlPath === "") mp.screen = "home"; else mp.openDir(mp.parentPath(mp.dlPath)) } }
        Text { id: dlIntro; x: 40; y: 244; width: 778; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26)
               text: mp.rows.length ? (mp.dlPath === "" ? root.t("Pick a continent, then a country or region. Each map is saved on the tablet, so you can use it without Wi-Fi. A download can be paused and carried on later.")
                                                         : root.t("%1: pick a country or region. Big countries are large files.", mp.dirTitle(mp.dlPath)))
                                    : mp.listStatus === "loading" ? root.t("Loading the list of maps ...")
                                    : root.t("The list of maps could not be loaded. Connect to Wi-Fi and try again.") }
        Btn { x: 40; y: dlIntro.y + dlIntro.height + 10; width: 300; height: 70; size: 26; visible: mp.listStatus === "error"; label: root.t("Try again"); onClicked: mp.openDir(mp.dlPath) }
        Text { x: 40; y: dlIntro.y + dlIntro.height + 14; width: 778; wrapMode: Text.WordWrap; visible: mp.msg !== "" && mp.listStatus !== "error"
               font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent; text: mp.msg }
        Column {
            x: 40; y: 430; width: 778; spacing: 14
            Repeater {
                model: mp.pageItems(mp.rows, mp.dlPageSize)
                Rectangle {
                    width: 778; height: 150; radius: 14; border.width: 3; border.color: "black"
                    readonly property bool have: !modelData.dir && mp.installed.indexOf(modelData.id) >= 0
                    readonly property bool busy: !modelData.dir && dl.running && dl.pack === modelData.id
                    readonly property bool upd: have && M.hasUpdate(mp.localById(modelData.id), modelData)
                    Text { x: 24; y: 18; width: 410; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                           text: modelData.title !== undefined ? modelData.title : modelData.name }
                    Text { x: 24; y: 80; width: 410; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"
                           text: busy ? (dl.total > 0 ? root.t("Downloading %1%", Math.round(dl.received / dl.total * 100)) : root.t("Downloading ..."))
                               : modelData.dir ? root.t("Regions inside")
                               : (have ? root.t("On the tablet") + "  ·  " : "") + M.sizeLabel(modelData.bytes) + (!have && modelData.date ? "  ·  " + modelData.date.slice(0, 10) : "") }
                    Btn { x: 450; y: 36; width: 304; height: 78; size: 28; visible: modelData.dir; label: root.t("Open ›"); filled: true; onClicked: mp.openDir(modelData.path) }
                    Btn { x: 450; y: 36; width: 304; height: 78; size: 28; visible: !modelData.dir && !busy; dim: dl.running   // one download at a time
                          label: !have ? root.t("Download") : upd ? root.t("Update") : root.t("Download again"); filled: !have || upd
                          onClicked: mp.startDownload(modelData) }
                    Btn { x: 450; y: 36; width: 304; height: 78; size: 28; visible: busy; label: root.t("Pause"); onClicked: dl.cancel() }
                }
            }
        }
        Row {
            x: 40; y: 1430; spacing: 18; visible: mp.rows.length > mp.dlPageSize
            Btn { width: 250; height: 80; size: 28; label: root.t("‹ Prev"); dim: mp.pg === 0; onClicked: if (mp.pg > 0) mp.pg-- }
            Text { width: 200; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(26); text: (mp.pg + 1) + " / " + mp.pageCount(mp.rows, mp.dlPageSize) }
            Btn { width: 250; height: 80; size: 28; label: root.t("Next ›"); dim: mp.pg >= mp.pageCount(mp.rows, mp.dlPageSize) - 1
                  onClicked: if (mp.pg < mp.pageCount(mp.rows, mp.dlPageSize) - 1) mp.pg++ }
        }
        Text { x: 40; y: 1520; width: 778; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(18); color: "#777"
               text: root.t("Maps come from download.mapsforge.org (Mapsforge), built from OpenStreetMap: © OpenStreetMap contributors (ODbL). Downloads are large: use Wi-Fi.") }
    }

    // ───────── MAP: drawing, pan, zoom, search, save ─────────
    Item {
        id: mapScreen
        visible: mp.screen === "map"
        anchors.fill: parent
        Row {
            x: 24; y: 120; spacing: 12
            Btn { width: 190; height: 88; size: 28; label: root.t("‹ Maps"); onClicked: { mp.screen = "home"; mp.msg = "" } }
            Btn { width: 190; height: 88; size: 28; label: root.t("Search"); filled: true; onClicked: { kb.text = ""; mp.results = []; mp.msg = ""; mp.pg = 0; mp.screen = "search" } }
            Btn { width: 190; height: 88; size: 28; label: root.t("Save spot")
                  onClicked: { var b = M.addBookmark(mp.bookmarks, { name: mp.nearestName(), pack: mp.openId, lon: mp.vLon, lat: mp.vLat, zoom: mp.vZoom })
                               mp.bookmarks = b; mp.saveBookmarks(); mp.msg = root.t("Saved %1.", b[b.length - 1].name) } }
        }
        Rectangle { x: 24; y: 1170; width: 810; height: 56; color: "white"; border.width: 2; border.color: "#777"; visible: mp.msg !== ""
                    Text { anchors.fill: parent; anchors.leftMargin: 16; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                           font.family: root.sans; font.pixelSize: root.fs(24); color: "black"; text: mp.msg } }
        // drag the map: it moves when the finger is lifted
        MouseArea {
            x: 0; y: 230; width: 858; height: 1060
            property real px: 0; property real py: 0
            onPressed: (m) => { px = m.x; py = m.y }
            onReleased: (m) => { var dx = m.x - px, dy = m.y - py; if (Math.abs(dx) + Math.abs(dy) > 12) mp.panPx(dx, dy) }
        }
        Btn { x: 724; y: 250; width: 110; height: 110; size: 56; label: "+"; onClicked: mp.zoomBy(1) }
        Btn { x: 724; y: 380; width: 110; height: 110; size: 56; label: "−"; onClicked: mp.zoomBy(-1) }
        Btn { x: 724; y: 510; width: 110; height: 110; size: 22; label: root.t("Centre")
              onClicked: { if (mv.loaded) { var v = M.fitView(mv.box, 858, 1060); mp.vLon = v.lon; mp.vLat = v.lat; mp.vZoom = Math.min(v.zoom, 14) } } }
        Row {
            x: 24; y: 1310; spacing: 12
            Btn { width: 150; height: 90; size: 34; label: "◀"; onClicked: mp.panPx(200, 0) }
            Btn { width: 150; height: 90; size: 34; label: "▲"; onClicked: mp.panPx(0, 200) }
            Btn { width: 150; height: 90; size: 34; label: "▼"; onClicked: mp.panPx(0, -200) }
            Btn { width: 150; height: 90; size: 34; label: "▶"; onClicked: mp.panPx(-200, 0) }
        }
        // distance scale and credit
        readonly property var scaleBar: M.scaleBar(mp.vLat, mp.vZoom, 240, root.imperial)
        Rectangle { x: 24; y: 1450; width: mapScreen.scaleBar.px; height: 10; color: "black" }
        Text { x: 24; y: 1462; font.family: root.sans; font.pixelSize: root.fs(24); color: "black"; text: mapScreen.scaleBar.label }
        Text { x: 24; y: 1500; width: 810; visible: mv.searchState === "building"; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"
               text: root.t("Preparing search … %1%", mv.searchProgress) }
        Text { x: 24; y: 1530; width: 810; font.family: root.sans; font.pixelSize: root.fs(18); color: "#444"
               text: mp.nameOf(mp.openId) + "  ·  " + root.t("Map data © OpenStreetMap contributors") + (mv.format === "mapsforge" ? "  ·  mapsforge.org" : "") }
    }

    // ───────── SEARCH: type a place, pick it ─────────
    Item {
        visible: mp.screen === "search"
        anchors.fill: parent
        Btn { x: 24; y: 120; width: 250; height: 88; size: 28; label: root.t("‹ Map"); onClicked: mp.screen = "map" }
        Text { x: 300; y: 120; width: 534; height: 88; verticalAlignment: Text.AlignVCenter; font.family: root.sans; font.pixelSize: root.fs(26)
               color: "#444"; text: root.t("Type a town, street or place in %1, then tap Enter.", mp.nameOf(mp.openId)) }
        Rectangle { x: 24; y: 226; width: 810; height: 84; border.width: 3; border.color: "black"; radius: 12
                    Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; font.family: root.sans; font.pixelSize: root.fs(34)
                           text: kb.text === "" ? root.t("Search…") : kb.text; color: kb.text === "" ? "#888" : "black" } }
        Text { x: 24; y: 330; width: 810; wrapMode: Text.WordWrap; visible: mp.msg !== "" || mv.searchState !== "ready"; font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent
               text: mv.searchState === "building" ? root.t("Preparing search … %1%. The map works meanwhile; search starts working when this is done.", mv.searchProgress)
                   : mv.searchState === "none" ? root.t("Search is not available for this map.") : mp.msg }
        Column {
            x: 24; y: 330; width: 810; spacing: 12
            Repeater {
                model: mp.pageItems(mp.results)
                Btn { width: 810; height: 92; size: 28; label: modelData.name + "  ·  " + root.t(modelData.kind)   // t: "city"  // t: "town"  // t: "village"  // t: "suburb"  // t: "street"  // t: "poi"
                      onClicked: { mp.vLon = modelData.lon; mp.vLat = modelData.lat; mp.vZoom = 15; mp.screen = "map" } }
            }
        }
        Row {
            x: 24; y: 330 + mp.pageSize * 104 + 10; spacing: 18; visible: mp.results.length > mp.pageSize   // above the keyboard
            Btn { width: 250; height: 90; size: 28; label: root.t("‹ Prev"); dim: mp.pg === 0; onClicked: if (mp.pg > 0) mp.pg-- }
            Text { width: 200; height: 90; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(26); text: (mp.pg + 1) + " / " + mp.pageCount(mp.results) }
            Btn { width: 250; height: 90; size: 28; label: root.t("Next ›"); dim: mp.pg >= mp.pageCount(mp.results) - 1
                  onClicked: if (mp.pg < mp.pageCount(mp.results) - 1) mp.pg++ }
        }
        Keyboard { id: kb; visible: mp.screen === "search"; onEnter: mp.runSearch(); onHide: mp.screen = "map" }
    }
}
