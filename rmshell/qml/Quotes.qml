import QtQuick
import "QuotesData.js" as Q
import "QuoteImport.js" as QI
Item {
    id: qt
    property string mode: "today"          // today | all | saved | mine | author | authors
    property var list: []                  // quote indices in the current view
    property int pos: 0
    property string who: ""                // author shown in author mode
    property var saved: []                 // quote indices the reader saved
    property int apage: 0                  // page of the author browser
    readonly property var authorList: Q.authors()
    readonly property int apages: Math.max(1, Math.ceil(authorList.length / 6))
    readonly property var pageAuthors: authorList.slice(apage * 6, apage * 6 + 6)
    readonly property int cur: list.length && pos < list.length ? list[pos] : -1
    readonly property var q: cur >= 0 ? Q.QUOTES[cur] : null
    readonly property bool isSaved: cur >= 0 && saved.indexOf(cur) >= 0
    property var mine: []                  // your own quotes [{t, a, b}] (data/quotes_user.json, filled from the phone page)
    property int mi: -1                    // the one shown in "mine"
    property bool confirmDel: false
    readonly property var mq: mode === "mine" && mi >= 0 && mi < mine.length ? mine[mi] : null
    readonly property string shown: mode === "mine" ? (mq ? "“" + mq.t + "”" : root.t("No quotes of your own yet.\nAdd a Kindle My Clippings.txt or a text file on the phone page (Settings › Phone page).")) : q ? "“" + q[0] + "”" : mode === "saved" ? root.t("No saved quotes yet.\nTap Save on any quote to keep it here.") : ""
    readonly property bool quoteMode: mode !== "authors"

    Component.onCompleted: { loadSaved(); mine = QI.load(sys.readData("quotes_user")); setMode("today") }
    // an import from the phone page while this page is open
    Connections { target: web; function onDataChanged(n) { if (n === "quotes_user") { qt.mine = QI.load(sys.readData("quotes_user")); if (qt.mode === "mine") qt.another() } } }
    function another() {
        confirmDel = false
        if (mine.length > 1) { var n; do n = Math.floor(Math.random() * mine.length); while (n === mi); mi = n } else mi = mine.length ? 0 : -1
    }
    function deleteMine() {
        if (!mq) return
        if (!confirmDel) { confirmDel = true; return }
        var m = mine.slice(); m.splice(mi, 1); mine = m
        sys.writeData("quotes_user", JSON.stringify(m))
        another()
    }

    function loadSaved() {
        try { var a = JSON.parse(sys.readData("quotes_saved") || "[]"); saved = Array.isArray(a) ? a : [] } catch (e) { saved = [] }
    }
    function setMode(m) {
        mode = m; pos = 0; confirmDel = false
        if (m === "mine") { another(); return }
        if (m === "today") list = [Q.qotd(root.now)]
        else if (m === "all") list = Q.range()
        else if (m === "saved") list = saved.slice()
        else if (m === "authors") apage = 0
    }
    function openAuthor(name) { mode = "author"; who = name; list = Q.byAuthor(name); pos = 0 }
    function step(d) {
        if (!quoteMode) { apage = Math.max(0, Math.min(apages - 1, apage + d)); return }
        pos = Math.max(0, Math.min(list.length - 1, pos + d))
    }
    function toggleSaved() {
        if (cur < 0) return
        var s = saved.slice(), i = s.indexOf(cur)
        if (i >= 0) s.splice(i, 1); else s.push(cur)
        saved = s
        sys.writeData("quotes_saved", JSON.stringify(s))
        if (mode === "saved") { list = s.slice(); if (pos >= list.length) pos = Math.max(0, list.length - 1) }
    }

    Item {
        anchors.fill: parent

        AppHeader { id: hd; title: root.t("Quotes"); note: root.t("%1 QUOTES", qt.mode === "mine" ? qt.mine.length : Q.QUOTES.length) }

        Row {
            id: tabs
            anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            Btn { width: 164; height: 76; size: 26; label: root.t("Today"); filled: qt.mode === "today"; onClicked: qt.setMode("today") }
            Btn { width: 164; height: 76; size: 26; label: root.t("All"); filled: qt.mode === "all"; onClicked: qt.setMode("all") }
            Btn { width: 164; height: 76; size: 26; label: root.t("Saved %1", qt.saved.length); filled: qt.mode === "saved"; onClicked: qt.setMode("saved") }
            Btn { width: 164; height: 76; size: 26; label: root.t("Mine"); filled: qt.mode === "mine"; onClicked: qt.setMode("mine") }
            Btn { width: 164; height: 76; size: 26; label: root.t("Authors"); filled: qt.mode === "authors" || qt.mode === "author"; onClicked: qt.setMode("authors") }
        }

        // ── quote view ──
        Item {
            id: stage
            visible: qt.quoteMode
            anchors.top: tabs.bottom; anchors.topMargin: 20
            anchors.left: parent.left; anchors.right: parent.right
            anchors.bottom: nav.top; anchors.bottomMargin: 16

            Column {
                anchors.centerIn: parent; width: 740; spacing: 34
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                    text: qt.shown
                    font.family: root.serif; color: "black"
                    font.pixelSize: root.fs(qt.mode === "mine" ? (!qt.mq ? 34 : qt.mq.t.length > 400 ? 32 : qt.mq.t.length > 240 ? 38 : qt.mq.t.length > 130 ? 46 : 56)
                                            : !qt.q ? 40 : qt.q[0].length > 240 ? 36 : qt.q[0].length > 130 ? 44 : 56)
                    lineHeightMode: Text.ProportionalHeight; lineHeight: 1.15
                }
                Text {
                    visible: qt.mq !== null; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: qt.mq ? "— " + QI.byline(qt.mq) : ""; color: "#666"; font.family: root.sans; font.pixelSize: root.fs(24)
                }
                Caps {
                    visible: qt.q !== null && qt.mode !== "mine"; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: qt.q ? qt.q[1].toUpperCase() + "  ·  " + qt.q[2] : ""; color: "#555"; font.pixelSize: root.fs(22)
                }
            }
        }

        // ── author browser ──
        Column {
            id: alist
            visible: qt.mode === "authors"
            anchors.top: tabs.bottom; anchors.topMargin: 24
            anchors.left: parent.left; anchors.right: parent.right
            Repeater {
                model: qt.pageAuthors
                Item {
                    width: 858; height: 116
                    readonly property var a: modelData
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Serif { x: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.a.name; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; width: 600; elide: Text.ElideRight }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
                           text: parent.a.count === 1 ? root.t("1 QUOTE") : root.t("%1 QUOTES", parent.a.count); color: root.blue; font.pixelSize: root.fs(18) }
                    MouseArea { anchors.fill: parent; onClicked: qt.openAuthor(parent.a.name) }
                }
            }
        }

        // ── navigation ──
        Caps {
            id: counter
            visible: qt.mode !== "mine"
            anchors.bottom: nav.top; anchors.bottomMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            color: "#777"; font.pixelSize: root.fs(18)
            text: qt.quoteMode
                  ? (qt.list.length ? (qt.pos + 1) + " / " + qt.list.length : "0 / 0") + (qt.mode === "author" ? "  ·  " + qt.who.toUpperCase() : "")
                  : root.t("PAGE %1 / %2", qt.apage + 1, qt.apages)
        }
        Row {
            id: mnav
            visible: qt.mode === "mine"
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 220; label: qt.confirmDel ? root.t("Sure?") : root.t("Delete"); filled: qt.confirmDel; visible: qt.mq !== null; onClicked: qt.deleteMine() }
            Btn { width: 500; label: root.t("Show another"); filled: true; visible: qt.mine.length > 1; onClicked: qt.another() }
        }
        Row {
            id: nav
            visible: qt.mode !== "mine"
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 240; label: root.t("‹ Prev")
                  dim: qt.quoteMode ? qt.pos === 0 : qt.apage === 0
                  onClicked: qt.step(-1) }
            Btn { width: 200; label: qt.isSaved ? root.t("Saved") : root.t("Save"); filled: qt.isSaved; visible: qt.quoteMode && qt.q !== null
                  onClicked: qt.toggleSaved() }
            Btn { width: 240; label: root.t("Next ›")
                  dim: qt.quoteMode ? qt.pos >= qt.list.length - 1 : qt.apage >= qt.apages - 1
                  onClicked: qt.step(1) }
        }
    }
}
