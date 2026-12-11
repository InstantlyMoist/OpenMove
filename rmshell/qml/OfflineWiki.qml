import QtQuick
import Rmshell 1.0
import "OfflineWiki.js" as W
// Offline Wikipedia: the Kiwix tools (kiwix-serve) and a Wikipedia ZIM file, both downloaded only when the user taps
// one of the choices, into <wiki>/. kiwix-serve runs on 127.0.0.1 while this app is open, and the Browser reads its
// pages. See docs/offline-wikipedia.md.
Item {
    id: ow
    // the folder on the tablet (config key offlineWiki.dir is only for testing with a demo folder)
    readonly property string wikiDir: root.setting("offlineWiki.dir", "/home/root/rmshell/wiki")
    property string view: "install"          // install | progress | search | manage
    property string lang: "en"               // install list: en | nl
    property var zims: []                    // installed ZIM file names
    property bool hasTools: false
    property double freeB: 0
    property var books: []                   // [{ name, title }] that kiwix-serve offers
    property int bookIdx: 0
    property string serveState: "off"       // off | starting | up | failed
    property string stage: ""                // tools | zim (while installing)
    property string pending: ""              // the ZIM file being installed
    property bool busy: false                // a folder or unpack step is running
    property bool stopping: false            // paused or cancelled on purpose
    property string msg: ""                  // one line of news for the user
    property int offset: 0
    property var results: []
    property int total: 0
    property string sstate: ""               // "" | loading | error | empty | ok
    property bool typing: true
    property string armed: ""                // delete button waiting for a second tap
    property int ticket: 0
    readonly property bool ready: hasTools && zims.length > 0
    readonly property string book: books.length ? books[Math.min(bookIdx, books.length - 1)].name : ""
    readonly property string tgz: wikiDir + "/" + W.KIWIX_TAR

    LineProcess { id: fs }                   // file helpers: exists, removePath, listDir, freeBytes
    LineProcess { id: mk; onFinished: (code) => ow.step() }
    LineProcess { id: tar; onFinished: (code) => ow.unpacked(code) }
    LineProcess { id: srv }                  // only launches kiwix-serve in the background; probeT notices if it never answers
    LineProcess { id: killer }               // stops a kiwix-serve left running by an earlier visit (its pid is in serve.pid)
    FileDownload { id: dl; onFinished: (ok, text) => ow.downloaded(ok, text) }
    Timer { id: probeT; interval: 500; repeat: true; property int tries: 0
            onTriggered: { tries++; if (tries > 40) { stop(); ow.serveState = "failed"; ow.msg = root.t("The offline reader did not start. Try again later."); ow.killServer() } else ow.probe() } }

    function get(url, cb) {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            cb(x.status === 200 ? x.responseText : null)
        }
        x.open("GET", url); x.send()
    }
    function refresh() {
        hasTools = fs.exists(wikiDir + "/kiwix-serve")
        zims = fs.listDir(wikiDir, ["*.zim"])
        freeB = fs.freeBytes(wikiDir)
    }
    function pendingLabel() { var it = W.itemFor(pending); return it ? root.t(it.label) + " (" + W.fmtItem(it) + ")" : pending }

    // ── the server ──
    function startServer() {
        if (!ready || serveState === "up" || serveState === "starting") return
        serveState = "starting"; msg = ""
        get(W.catalogUrl(W.SERVE_BASE), function (x) {          // already running (kept by an earlier visit)?
            if (x !== null) { ow.online(x); return }
            // started in the background so it outlives this page (the Browser reads from it after the page closes);
            // its pid goes to serve.pid for a later stop
            var args = ["-c", "\"$0/kiwix-serve\" \"$@\" >/dev/null 2>&1 </dev/null & echo $! > \"$0/serve.pid\"", ow.wikiDir,
                        "--address=127.0.0.1", "--port=" + W.SERVE_PORT, "-n", "-m", "-z"]
            for (var i = 0; i < ow.zims.length; i++) args.push(ow.wikiDir + "/" + ow.zims[i])
            srv.start("/bin/sh", args, ow.wikiDir)
            probeT.tries = 0; probeT.start()
        })
    }
    function probe() { get(W.catalogUrl(W.SERVE_BASE), function (x) { if (x !== null) { probeT.stop(); ow.online(x) } }) }
    function online(xml) {
        books = W.parseCatalog(xml); bookIdx = 0; serveState = "up"
        if (view === "search" && query() !== "") search(offset)
    }
    function query() { return kb.text.trim() }
    function stopServer() { probeT.stop(); serveState = "off"; killServer() }
    function killServer() {
        srv.stop()
        // the page may be closing: the kill runs detached, after a second, so it outlives this page
        killer.start("/bin/sh", ["-c", "(sleep 1; kill $(cat \"$0/serve.pid\" 2>/dev/null) 2>/dev/null; rm -f \"$0/serve.pid\") >/dev/null 2>&1 &", wikiDir])
    }

    // ── install ──
    function beginInstall(item) {
        if (busy) return
        refresh()
        if (!W.fits(item, freeB)) { msg = root.t("Not enough free space for this one. Free up room, or pick a smaller choice."); return }
        pending = item.file; msg = ""; stopping = false; busy = true; view = "progress"
        mk.start("/bin/mkdir", ["-p", wikiDir])
    }
    function step() {
        busy = false
        refresh()
        if (!hasTools) {
            if (fs.exists(tgz)) { unpackTools(); return }
            stage = "tools"; dl.start(W.KIWIX_URL, tgz, ""); return
        }
        if (zims.indexOf(pending) < 0) { stage = "zim"; dl.start(W.zimUrl(pending), wikiDir + "/" + pending, ""); return }
        finish()
    }
    function downloaded(ok, text) {
        if (stopping) return
        if (!ok) { msg = root.t("The download stopped (%1). Tap Continue to try again.", text); return }
        if (stage === "tools") { unpackTools(); return }
        finish()
    }
    function unpackTools() {
        busy = true; msg = ""
        tar.start("/bin/tar", ["-xzf", tgz, "-C", wikiDir, "--strip-components=1"])
    }
    function unpacked(code) {
        busy = false
        if (stopping) return                  // paused or cancelled while unpacking
        if (code !== 0) { msg = root.t("Could not unpack the offline reader. Tap Continue to try again."); return }
        fs.removePath(tgz)
        step()
    }
    function finish() {
        refresh(); pending = ""; stage = ""
        view = "search"; typing = true
        startServer()
    }
    function pause() { stopping = true; dl.cancel(); msg = root.t("Paused. Your progress is kept.") }
    function resume() { if (dl.running || busy) return; stopping = false; msg = ""; step() }
    function cancel() {
        stopping = true; dl.cancel(); busy = false
        fs.removePath(tgz + ".part")
        if (pending !== "") fs.removePath(wikiDir + "/" + pending + ".part")
        pending = ""; stage = ""; msg = ""; view = "install"; refresh()
    }

    // ── manage ──
    function removeZim(name) { fs.removePath(wikiDir + "/" + name); refresh(); if (!ready) view = "install" }
    function removeAll() { stopServer(); fs.removePath(wikiDir); refresh(); results = []; sstate = ""; view = "install" }
    function showSearch() { view = "search"; typing = true; startServer() }

    // ── search ──
    function search(off) {
        var q = query(); if (!q || serveState !== "up") return
        offset = off || 0; sstate = "loading"; results = []
        var t = ++ticket
        get(W.searchUrl(W.SERVE_BASE, q, offset, W.PAGE_LEN), function (x) {
            if (t !== ticket) return
            if (x === null) { sstate = "error"; return }
            var r = W.parseSearch(x)
            results = r.items; total = r.total; sstate = r.items.length ? "ok" : "empty"
        })
    }

    Component.onCompleted: { refresh(); if (ready) { view = "search"; startServer() } else view = "install" }
    // leaving for the Browser keeps the server up, so links in an article still work there
    Component.onDestruction: if (serveState !== "off" && root.page.indexOf("app:Browser") !== 0) killServer()

    AppHeader { id: hd; title: root.t("Offline Wikipedia")
        note: ow.view === "search" ? (ow.serveState === "up" ? root.t("OFFLINE") : ow.serveState === "starting" ? root.t("STARTING…") : root.t("NOT RUNNING"))
              : ow.view === "install" ? root.t("DOWNLOAD") : ow.view === "progress" ? root.t("DOWNLOADING") : root.t("INSTALLED") }

    // ── install: pick a download ──
    Item { visible: ow.view === "install"; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; width: 858
        Serif { id: intro; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); lineHeight: 1.15
                text: root.t("Read Wikipedia without a connection. Nothing is downloaded until you tap a choice. Free space on the tablet: %1.", W.fmtBytes(ow.freeB)) }
        Row { id: tabs; anchors.top: intro.bottom; anchors.topMargin: 18; spacing: 14
            Btn { width: 240; height: 90; label: root.t("English"); filled: ow.lang === "en"; onClicked: ow.lang = "en" }
            Btn { width: 240; height: 90; label: root.t("Dutch"); filled: ow.lang === "nl"; onClicked: ow.lang = "nl" } }
        Column { id: opts; anchors.top: tabs.bottom; anchors.topMargin: 18; spacing: 12; width: 858
            Repeater { model: W.catalogFor(ow.lang)
                Rectangle { width: 858; height: 150; radius: 14; border.width: 3
                    border.color: W.fits(modelData, ow.freeB) ? "black" : "#bbb"
                    Serif { x: 22; y: 10; width: 814; elide: Text.ElideRight; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: root.t(modelData.label) }
                    Text { x: 22; y: 58; width: 814; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"; text: root.t(modelData.note) }
                    Text { x: 22; y: 116; width: 814; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold
                           color: W.fits(modelData, ow.freeB) ? "black" : root.accent
                           text: W.fmtItem(modelData) + "  ·  " + (W.fits(modelData, ow.freeB) ? root.t("tap to download") : root.t("not enough free space")) }
                    MouseArea { anchors.fill: parent; onClicked: ow.beginInstall(modelData) } } } }
        Serif { anchors.bottom: back.top; anchors.bottomMargin: 14; visible: ow.msg !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: root.accent; text: ow.msg }
        Btn { id: back; anchors.bottom: parent.bottom; anchors.bottomMargin: 110; width: 858; height: 80; size: 28; visible: ow.ready
              label: root.t("‹ Back to search"); onClicked: ow.showSearch() } }

    // ── progress: one download at a time, resumable ──
    Item { visible: ow.view === "progress"; anchors.top: hd.bottom; anchors.topMargin: 14; anchors.bottom: parent.bottom; width: 858
        Serif { id: pt; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
                text: ow.stage === "tools" ? root.t("Step 1 of 2: the offline reader") : ow.stage === "zim" ? root.t("Step 2 of 2: the articles") : root.t("Getting ready…") }
        Serif { id: pd; anchors.top: pt.bottom; anchors.topMargin: 10; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: "#444"
                text: ow.stage === "zim" ? ow.pendingLabel() : ow.stage === "tools" ? root.t("About %1. Unpacked here, then removed.", W.fmtSize(W.KIWIX_MB)) : "" }
        Rectangle { id: bar; anchors.top: pd.bottom; anchors.topMargin: 40; width: 858; height: 44; border.width: 3; color: "white"
            Rectangle { x: 0; y: 0; height: parent.height; width: parent.width * W.percent(dl.received, dl.total); color: "black" } }
        Serif { anchors.top: bar.bottom; anchors.topMargin: 16; width: 858; font.pixelSize: root.fs(36)
                text: ow.busy ? root.t("Preparing…") : dl.running || ow.stage !== "" ? root.t(W.progressText(dl.received, dl.total)) : "" }
        Serif { id: pm; anchors.top: bar.bottom; anchors.topMargin: 120; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: root.accent; text: ow.msg }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 110; spacing: 14
            Btn { width: 421; height: 90; label: dl.running ? root.t("Pause") : root.t("Continue"); dim: ow.busy
                  onClicked: { if (ow.busy) return; if (dl.running) ow.pause(); else ow.resume() } }
            Btn { width: 421; height: 90; label: root.t("Cancel"); onClicked: ow.cancel() } } }

    // ── search ──
    Item { visible: ow.view === "search"; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.bottom: parent.bottom; width: 858
        Rectangle { id: sbox; width: 858; height: 90; radius: 16; border.width: 3; border.color: kb.visible ? "black" : "#bbb"
            Text { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 818; elide: Text.ElideLeft; font.family: root.sans; font.pixelSize: root.fs(32)
                   text: kb.text.length ? kb.text + (kb.visible ? "▏" : "") : root.t("Search Wikipedia…"); color: kb.text.length ? "black" : "#999" }
            MouseArea { anchors.fill: parent; onClicked: ow.typing = true } }
        Serif { id: st; anchors.top: sbox.bottom; anchors.topMargin: 16; visible: !ow.typing; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: "#777"
                text: ow.serveState === "starting" ? root.t("Starting the offline reader…")
                    : ow.serveState === "failed" ? ow.msg
                    : ow.sstate === "loading" ? root.t("Searching…")
                    : ow.sstate === "error" ? root.t("The search did not work. Try again.")
                    : ow.sstate === "empty" ? root.t("Nothing found. Try other words.")
                    : ow.sstate === "" ? root.t("Type a topic, then tap Search. Read articles here, even without internet.") : "" }
        Column { id: rs; anchors.top: st.bottom; anchors.topMargin: 14; spacing: 10; width: 858; visible: !ow.typing
            Repeater { model: ow.sstate === "ok" ? ow.results : []
                Rectangle { width: 858; height: 120; radius: 14; border.width: 3
                    Serif { x: 22; y: 8; width: 814; elide: Text.ElideRight; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: modelData.title }
                    Text { x: 22; y: 54; width: 814; height: 60; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(23); color: "#555"; text: modelData.snip }
                    MouseArea { anchors.fill: parent; onClicked: root.openBrowser(W.SERVE_BASE + modelData.url) } } } }
        Row { id: pager; anchors.top: rs.bottom; anchors.topMargin: 14; spacing: 14; visible: !ow.typing && ow.sstate === "ok" && ow.total > W.PAGE_LEN
            Btn { width: 260; height: 80; size: 28; label: root.t("‹ Prev"); dim: ow.offset === 0; onClicked: if (ow.offset > 0) ow.search(Math.max(0, ow.offset - W.PAGE_LEN)) }
            Caps { anchors.verticalCenter: parent.verticalCenter; width: 200; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(20); color: "#777"
                   text: root.t("PAGE %1 OF %2", Math.floor(ow.offset / W.PAGE_LEN) + 1, W.pageCount(ow.total, W.PAGE_LEN)) }
            Btn { width: 260; height: 80; size: 28; label: root.t("Next ›"); dim: ow.offset + W.PAGE_LEN >= ow.total
                  onClicked: if (ow.offset + W.PAGE_LEN < ow.total) ow.search(ow.offset + W.PAGE_LEN) } }
        Row { visible: !ow.typing && ow.ready; anchors.bottom: parent.bottom; anchors.bottomMargin: 110; spacing: 10
            Btn { width: 206; height: 90; size: 26; label: root.t("Main page"); dim: ow.serveState !== "up"
                  onClicked: if (ow.serveState === "up" && ow.book !== "") root.openBrowser(W.mainUrl(W.SERVE_BASE, ow.book)) }
            Btn { width: 206; height: 90; size: 26; label: root.t("Random"); dim: ow.serveState !== "up"
                  onClicked: if (ow.serveState === "up" && ow.book !== "") root.openBrowser(W.randomUrl(W.SERVE_BASE, ow.book)) }
            Btn { visible: ow.books.length > 1; width: 206; height: 90; size: 26; label: root.t(W.bookLabel(ow.book))
                  onClicked: ow.bookIdx = (ow.bookIdx + 1) % ow.books.length }
            Btn { width: 206; height: 90; size: 26; label: root.t("Manage"); onClicked: ow.manage() } }
        Column { anchors.bottom: parent.bottom; spacing: 10; width: 858
            Keyboard { id: kb; visible: ow.typing && ow.view === "search"; onEnter: { ow.typing = false; ow.search(0) }
                       onHide: ow.typing = false }
            Btn { visible: !ow.typing && ow.ready; width: 858; label: root.t("Search for another topic"); onClicked: ow.typing = true } } }

    // ── manage: what is on the tablet ──
    Item { visible: ow.view === "manage"; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; width: 858
        Serif { id: mh; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: root.t("Installed on the tablet") }
        Column { id: zl; anchors.top: mh.bottom; anchors.topMargin: 14; spacing: 12; width: 858
            Repeater { model: ow.zims
                Rectangle { width: 858; height: 120; radius: 14; border.width: 3
                    Serif { x: 22; y: 10; width: 560; elide: Text.ElideRight; font.pixelSize: root.fs(32); font.weight: Font.DemiBold; text: root.t(W.labelFor(modelData)) }
                    Text { x: 22; y: 62; width: 560; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"; text: modelData }
                    Btn { x: 614; y: 14; width: 224; height: 88; size: 28; label: ow.armed === modelData ? root.t("Tap again to delete") : root.t("Remove"); filled: ow.armed === modelData
                          onClicked: { if (ow.armed === modelData) { ow.armed = ""; ow.removeZim(modelData) } else { ow.armed = modelData; armT.restart() } } } } } }
        Text { id: nz; anchors.top: zl.bottom; anchors.topMargin: 14; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: ow.zims.length ? root.t("Removing an article set frees its space. The offline reader stays until you remove everything.") : root.t("Nothing is installed yet.") }
        Column { anchors.bottom: parent.bottom; anchors.bottomMargin: 110; spacing: 14; width: 858
            Btn { width: 858; height: 90; size: 28; label: root.t("Add another download"); onClicked: { ow.msg = ""; ow.view = "install" } }
            Btn { width: 858; height: 90; size: 28; label: ow.armed === "*all" ? root.t("Tap again to delete") : root.t("Remove everything"); filled: ow.armed === "*all"
                  onClicked: { if (ow.armed === "*all") { ow.armed = ""; ow.removeAll() } else { ow.armed = "*all"; armT.restart() } } }
            Btn { visible: ow.ready; width: 858; height: 90; size: 28; label: root.t("‹ Back to search"); onClicked: ow.showSearch() } } }

    Timer { id: armT; interval: 3000; onTriggered: ow.armed = "" }
    function manage() { armed = ""; stopServer(); msg = ""; refresh(); view = "manage" }
}
