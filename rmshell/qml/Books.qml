import QtQuick
import "BooksLib.js" as B
Item {
    id: bk
    property string mode: "lib"          // lib | results | reader
    property bool typing: false          // keyboard open for a search
    property var lib: []                 // downloaded books: {id,title,author,pages,page}
    property int libPage: 0
    property var results: []             // catalogue entries on screen
    property string rlabel: ""
    property string rstatus: ""          // "" | loading | empty | error | cached
    property int rpage: 0
    property int ticket: 0
    property string dl: ""               // "" | downloading | error
    property var cur: null               // library entry being read
    property var pages: []
    property int pg: 0
    readonly property int pageChars: 1200
    readonly property int libPages: Math.max(1, Math.ceil(lib.length / 5))
    readonly property int rpages: Math.max(1, Math.ceil(results.length / 5))
    readonly property var libRows: lib.slice(libPage * 5, libPage * 5 + 5)
    readonly property var resRows: results.slice(rpage * 5, rpage * 5 + 5)

    Component.onCompleted: {
        var qi = String(root.page).indexOf("#search=")
        if (qi >= 0) Qt.callLater(function() { fetchList(B.searchUrl(String(root.page).slice(qi + 8)), "books_search", "Search: " + String(root.page).slice(qi + 8)) })
        try { var a = JSON.parse(sys.readData("books_lib") || "[]"); lib = Array.isArray(a) ? a : [] } catch (e) { lib = [] }
    }
    function saveLib() { sys.writeData("books_lib", JSON.stringify(lib)) }
    function libEntry(id) {
        for (var i = 0; i < lib.length; i++) if (lib[i].id === id) return lib[i];
        return null
    }
    function readCache(key) {
        try { var c = JSON.parse(sys.readData(key) || "null"); return c && c.items ? c : null } catch (e) { return null }
    }

    // ── catalogue (Gutenberg OPDS) ──
    function fetchList(url, key, label) {
        var my = ++ticket
        mode = "results"; rlabel = label; results = []; rpage = 0; rstatus = "loading"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || my !== ticket) return
            var items = null
            if (x.status === 200) {
                try { items = B.summarizeOpds(x.responseText) } catch (e) { items = null }
            }
            if (items) {
                sys.writeData(key, JSON.stringify({ label: label, items: items }))
                results = items; rstatus = items.length ? "" : "empty"
            } else {
                var c = readCache(key)
                if (c) { results = c.items; rlabel = c.label; rstatus = "cached" } else rstatus = "error"
            }
        }
        x.open("GET", url); x.send()
    }
    function search() {
        var q = kb.text.trim()
        typing = false
        if (q) fetchList(B.searchUrl(q), "books_search", "Search: " + q)
    }
    function popular() { fetchList(B.POPULAR_URL, "books_popular", "Most downloaded") }

    // ── download and store a book as plain text ──
    function download(b) {
        if (dl === "downloading") return
        dl = "downloading"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status !== 200) { dl = "error"; return }
            var text = B.clean(x.responseText)
            if (text.length < 500) { dl = "error"; return }
            sys.writeData("book_" + b.id, text)
            var entry = { id: b.id, title: b.title, author: b.author, pages: B.paginate(text, pageChars).length, page: 0 }
            var rest = lib.filter(function(e) { return e.id !== b.id })
            rest.unshift(entry)
            lib = rest; saveLib(); dl = ""
            openBook(entry)
        }
        x.open("GET", b.url); x.send()
    }
    function openBook(e) {
        var t = sys.readData("book_" + e.id)
        if (!t) { dl = "error"; return }
        cur = e; pages = B.paginate(t, pageChars)
        pg = Math.max(0, Math.min(pages.length - 1, e.page || 0))
        mode = "reader"
    }
    Connections { target: root; function onPageTurn(d) { if (bk.mode === "reader") bk.turn(d) } }   // page turners and keyboards (Main.qml)
    function turn(d) {
        if (!cur) return
        pg = Math.max(0, Math.min(pages.length - 1, pg + d))
        var a = lib.slice()
        for (var i = 0; i < a.length; i++) if (a[i].id === cur.id) a[i] = { id: a[i].id, title: a[i].title, author: a[i].author, pages: a[i].pages, page: pg }
        lib = a; saveLib()
    }
    function removeBook() {
        if (!cur) return
        sys.writeData("book_" + cur.id, "")
        lib = lib.filter(function(e) { return e.id !== cur.id })
        saveLib(); cur = null; pages = []; mode = "lib"
    }

    AppHeader { id: hd; title: "Books"
        note: bk.mode === "reader" && bk.cur ? "PAGE " + (bk.pg + 1) + " / " + bk.pages.length
              : bk.mode === "results" ? "PROJECT GUTENBERG" : bk.lib.length + (bk.lib.length === 1 ? " BOOK" : " BOOKS") + " OFFLINE" }

    // ── library ──
    Item {
        anchors.fill: parent; visible: bk.mode === "lib" && !bk.typing
        Row {
            id: libBar; y: hd.height + 14; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 418; height: 90; size: 30; label: "Find a book"; onClicked: bk.typing = true }
            Btn { width: 418; height: 90; size: 30; label: "Popular"; onClicked: bk.popular() }
        }
        Serif { visible: bk.lib.length === 0; anchors.top: libBar.bottom; anchors.topMargin: 60
                anchors.horizontalCenter: parent.horizontalCenter; width: 700; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"
                text: "No books downloaded yet.\n\nTap Find a book or Popular, then tap a title to download it. Books you download are kept on the tablet for offline reading." }
        Column {
            anchors.top: libBar.bottom; anchors.topMargin: 20; width: 858
            Repeater {
                model: bk.libRows
                Item {
                    width: 858; height: 124
                    readonly property var e: modelData
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 40; anchors.verticalCenter: parent.verticalCenter; width: 600; spacing: 4
                        Serif { text: parent.parent.e.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: 38; font.weight: Font.DemiBold }
                        Caps { text: parent.parent.e.author.toUpperCase(); color: "#666"; font.pixelSize: 16; width: parent.width; elide: Text.ElideRight } }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; color: root.blue; font.pixelSize: 18
                           text: "p. " + (parent.e.page + 1) + " / " + parent.e.pages }
                    MouseArea { anchors.fill: parent; onClicked: bk.openBook(parent.e) }
                }
            }
        }
        Text { visible: bk.dl === "error"; anchors.bottom: libNav.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
               font.family: "Noto Sans"; font.pixelSize: 24; color: root.accent; text: "Could not download that book. Check the connection and try again." }
        Caps { id: libCount; anchors.bottom: libNav.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; color: "#777"; font.pixelSize: 18
               visible: bk.dl !== "error"; text: "PAGE " + (bk.libPage + 1) + " / " + bk.libPages }
        Row {
            id: libNav; anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: "‹ Prev"; dim: bk.libPage === 0; onClicked: bk.libPage = Math.max(0, bk.libPage - 1) }
            Btn { width: 260; label: "Next ›"; dim: bk.libPage >= bk.libPages - 1; onClicked: bk.libPage = Math.min(bk.libPages - 1, bk.libPage + 1) }
        }
    }

    // ── search entry ──
    Item {
        anchors.fill: parent; visible: bk.typing
        Serif { id: prompt; y: hd.height + 30; anchors.horizontalCenter: parent.horizontalCenter; width: 780
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#555"; font.pixelSize: 34
                text: "Type a title or author, then press Enter. Search covers English books on Project Gutenberg." }
        Text { id: field; anchors.top: prompt.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter
               font.family: "EB Garamond"; font.pixelSize: 56; elide: Text.ElideRight
               text: kb.text.length ? kb.text + "▏" : "…" ; color: kb.text.length ? "black" : "#aaa" }
    }
    Keyboard { id: kb; visible: bk.typing; onEnter: bk.search(); onHide: bk.typing = false }

    // ── results from the catalogue ──
    Item {
        anchors.fill: parent; visible: bk.mode === "results" && !bk.typing
        Btn { id: back; y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: "‹ Library"; onClicked: bk.mode = "lib" }
        Caps { anchors.left: back.right; anchors.leftMargin: 24; anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: back.verticalCenter
               elide: Text.ElideRight; color: "#666"; font.pixelSize: 20; text: bk.rlabel + (bk.rstatus === "cached" ? "  ·  OFFLINE, LAST RESULTS" : "") }
        Serif { visible: bk.rstatus === "loading" || bk.rstatus === "empty" || bk.rstatus === "error"; anchors.top: back.bottom; anchors.topMargin: 70
                anchors.horizontalCenter: parent.horizontalCenter; width: 720; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"
                text: bk.rstatus === "loading" ? "Searching Project Gutenberg…" : bk.rstatus === "empty" ? "Nothing found. Try another title or author." : "Could not reach Project Gutenberg, and nothing is cached yet." }
        Column {
            anchors.top: back.bottom; anchors.topMargin: 20; width: 858
            Repeater {
                model: bk.resRows
                Item {
                    width: 858; height: 124
                    readonly property var b: modelData
                    readonly property var have: bk.libEntry(modelData.id)
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 40; anchors.verticalCenter: parent.verticalCenter; width: 580; spacing: 4
                        Serif { text: parent.parent.b.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: 36; font.weight: Font.DemiBold }
                        Caps { text: parent.parent.b.author.toUpperCase(); color: "#666"; font.pixelSize: 16; width: parent.width; elide: Text.ElideRight } }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 18
                           color: parent.have ? root.blue : "black"; text: parent.have ? "IN LIBRARY ›" : "DOWNLOAD ›" }
                    MouseArea { anchors.fill: parent; onClicked: parent.have ? bk.openBook(parent.have) : bk.download(parent.b) }
                }
            }
        }
        Text { visible: bk.dl === "downloading" || bk.dl === "error"; anchors.bottom: rNav.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
               font.family: "Noto Sans"; font.pixelSize: 24; color: bk.dl === "error" ? root.accent : "#333"
               text: bk.dl === "error" ? "Download failed. Check the connection and try again." : "Downloading… this can take a moment for long books." }
        Row {
            id: rNav; anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: "‹ Prev"; dim: bk.rpage === 0; onClicked: bk.rpage = Math.max(0, bk.rpage - 1) }
            Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: 18
                   text: (bk.rpage + 1) + " / " + bk.rpages }
            Btn { width: 260; label: "Next ›"; dim: bk.rpage >= bk.rpages - 1; onClicked: bk.rpage = Math.min(bk.rpages - 1, bk.rpage + 1) }
        }
    }

    // ── reader ──
    Item {
        anchors.fill: parent; visible: bk.mode === "reader" && bk.cur !== null
        Btn { id: rback; y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: "‹ Library"; onClicked: bk.mode = "lib" }
        Btn { id: rrm; y: hd.height + 14; anchors.right: parent.right; anchors.rightMargin: 30; width: 200; height: 84; label: "Remove"; dim: true; onClicked: bk.removeBook() }
        Column {
            anchors.left: rback.right; anchors.leftMargin: 24; anchors.right: rrm.left; anchors.rightMargin: 24
            anchors.verticalCenter: rback.verticalCenter
            Serif { width: parent.width; elide: Text.ElideRight; font.pixelSize: 34; font.weight: Font.DemiBold; text: bk.cur ? bk.cur.title : "" }
            Caps { width: parent.width; elide: Text.ElideRight; color: "#666"; font.pixelSize: 16; text: bk.cur ? bk.cur.author.toUpperCase() : "" }
        }
        Text {
            id: body
            anchors.top: rback.bottom; anchors.topMargin: 22; anchors.left: parent.left; anchors.leftMargin: 40
            anchors.right: parent.right; anchors.rightMargin: 40; anchors.bottom: rnav.top; anchors.bottomMargin: 18
            clip: true; wrapMode: Text.WordWrap; color: "black"
            font.family: "EB Garamond"; font.pixelSize: 30
            lineHeightMode: Text.FixedHeight; lineHeight: 42
            text: bk.pages.length ? bk.pages[bk.pg] : ""
        }
        Row {
            id: rnav; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Btn { width: 140; height: 84; size: 28; label: "«10"; dim: bk.pg === 0; onClicked: bk.turn(-10) }
            Btn { width: 190; height: 84; size: 28; label: "‹ Prev"; dim: bk.pg === 0; onClicked: bk.turn(-1) }
            Caps { width: 150; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: 18
                   text: bk.pages.length ? Math.round((bk.pg + 1) / bk.pages.length * 100) + "% READ" : "" }
            Btn { width: 190; height: 84; size: 28; label: "Next ›"; dim: bk.pg >= bk.pages.length - 1; onClicked: bk.turn(1) }
            Btn { width: 140; height: 84; size: 28; label: "10»"; dim: bk.pg >= bk.pages.length - 1; onClicked: bk.turn(10) }
        }
    }
}
