import QtQuick
import "HackerNewsLib.js" as H
Item {
    id: hn
    property string mode: "list"           // list | story
    property var stories: []               // top stories, rank order
    property string status: "loading"      // loading | ok | cached | error
    property int page: 0                   // list page (6 stories)
    property var cur: null                 // story on screen
    property var comments: []              // top-level comments of cur
    property string cstatus: ""            // loading | ok | cached | none | error
    property int cpage: 0                  // comment page (2 comments)
    property int ticket: 0
    property int cticket: 0
    readonly property int pages: Math.max(1, Math.ceil(stories.length / 6))
    readonly property var rows: stories.slice(page * 6, page * 6 + 6)
    readonly property int cpages: Math.max(1, Math.ceil(comments.length / 2))
    readonly property var crows: comments.slice(cpage * 2, cpage * 2 + 2)
    readonly property real nowMs: root.now.getTime()

    Component.onCompleted: { loadCache(); refresh() }

    function loadCache() {
        try { var a = JSON.parse(sys.readData("hn_top") || "null"); if (Array.isArray(a) && a.length) { stories = a; status = "cached" } } catch (e) {}
    }
    function getJSON(url, cb) {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) { try { cb(JSON.parse(x.responseText)) } catch (e) { cb(null) } } else cb(null)
        }
        x.open("GET", url); x.send()
    }
    function refresh() {
        var my = ++ticket
        getJSON(H.TOP_URL, function(ids) {
            if (my !== ticket) return
            if (!Array.isArray(ids) || !ids.length) { if (!stories.length) status = "error"; return }
            var list = ids.slice(0, 30), out = new Array(list.length), left = list.length
            list.forEach(function(id, i) {
                getJSON(H.itemUrl(id), function(it) {
                    out[i] = H.parseStory(it)
                    left--
                    if (left === 0 && my === ticket) {
                        var ok = out.filter(function(s) { return s })
                        if (ok.length) { stories = ok; page = 0; status = "ok"; sys.writeData("hn_top", JSON.stringify(ok)) }
                        else if (!stories.length) status = "error"
                    }
                })
            })
        })
    }
    function openStory(s) {
        cur = s; mode = "story"; cpage = 0; comments = []
        var my = ++cticket
        var cached = null
        try { cached = JSON.parse(sys.readData("hn_c_" + s.id) || "null") } catch (e) {}
        if (Array.isArray(cached)) { comments = cached; cstatus = "cached" } else cstatus = "loading"
        var kids = (s.kids || []).slice(0, 10)
        if (!kids.length) { cstatus = cached ? "cached" : "none"; return }
        var out = new Array(kids.length), left = kids.length
        kids.forEach(function(id, i) {
            getJSON(H.itemUrl(id), function(it) {
                out[i] = H.parseComment(it, hn.nowMs)
                left--
                if (left === 0 && my === cticket && cur && cur.id === s.id) {
                    var ok = out.filter(function(c) { return c })
                    if (ok.length) { comments = ok; cstatus = "ok"; sys.writeData("hn_c_" + s.id, JSON.stringify(ok)) }
                    else if (!comments.length) cstatus = "error"
                }
            })
        })
    }

    Item {
        anchors.fill: parent

        AppHeader { id: hd; title: root.t("Hacker News")
            note: hn.mode === "story" ? root.t("TOP COMMENTS") : hn.status === "ok" ? root.t("TOP 30") : hn.status === "cached" ? root.t("OFFLINE · LAST SAVED") : "" }

        // ── list of top stories ──
        Item {
            anchors.fill: parent; visible: hn.mode === "list"
            Row {
                id: lbar; y: hd.height + 12; anchors.left: parent.left; anchors.leftMargin: 30; anchors.right: parent.right; anchors.rightMargin: 30
                spacing: 20
                Caps { height: 84; verticalAlignment: Text.AlignVCenter; width: 478; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18)
                       text: hn.status === "loading" && !hn.stories.length ? root.t("LOADING STORIES…") : hn.status === "error" ? root.t("COULD NOT REACH HACKER NEWS") : "" }
                Btn { width: 300; height: 84; size: 28; label: root.t("Refresh"); onClicked: hn.refresh() }
            }
            Column {
                anchors.top: lbar.bottom; anchors.topMargin: 14; width: 858
                Repeater {
                    model: hn.rows
                    Item {
                        width: 858; height: 128
                        readonly property var s: modelData
                        readonly property int rank: hn.page * 6 + index + 1
                        Rectangle { width: parent.width; height: 1; color: "#ccc" }
                        Caps { x: 30; y: 22; width: 56; text: String(parent.rank); color: root.blue; font.pixelSize: root.fs(22); font.weight: Font.Bold }
                        Text { x: 96; y: 14; width: 640; textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                               text: parent.s.title; font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 38; height: 80 }
                        Caps { x: 96; y: 96; width: 740; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18)
                               text: "↑ " + parent.s.score + "  ·  " + root.t("%1 COMMENTS", parent.s.descendants) + (parent.s.domain ? "  ·  " + parent.s.domain.toUpperCase() : "") + "  ·  " + root.t(H.age(parent.s.time, hn.nowMs)).toUpperCase() }
                        MouseArea { anchors.fill: parent; onClicked: hn.openStory(parent.s) }
                    }
                }
            }
            Row {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
                Btn { width: 260; label: root.t("‹ Prev"); dim: hn.page === 0; onClicked: hn.page = Math.max(0, hn.page - 1) }
                Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                       text: (hn.page + 1) + " / " + hn.pages }
                Btn { width: 260; label: root.t("Next ›"); dim: hn.page >= hn.pages - 1; onClicked: hn.page = Math.min(hn.pages - 1, hn.page + 1) }
            }
        }

        // ── one story with its top comments ──
        Item {
            anchors.fill: parent; visible: hn.mode === "story" && hn.cur !== null
            Btn { id: sback; y: hd.height + 12; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: root.t("‹ Stories"); onClicked: hn.mode = "list" }
            Serif { id: stitle; anchors.top: sback.bottom; anchors.topMargin: 18; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
                    textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font.pixelSize: root.fs(42); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 46
                    text: hn.cur ? hn.cur.title : "" }
            Caps { id: smeta; anchors.top: stitle.bottom; anchors.topMargin: 12; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
                   elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18)
                   text: hn.cur ? "↑ " + hn.cur.score + "  ·  " + root.t("%1 COMMENTS", hn.cur.descendants) + "  ·  " + (hn.cur.domain ? hn.cur.domain.toUpperCase() + "  ·  " : "") + root.t("BY %1", hn.cur.by.toUpperCase()) : "" }
            Text { id: stext; anchors.top: smeta.bottom; anchors.topMargin: 14; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
                   visible: text.length > 0; textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: 5; elide: Text.ElideRight
                   font.family: root.serif; font.pixelSize: root.fs(28); lineHeightMode: Text.FixedHeight; lineHeight: 36
                   text: hn.cur && hn.cur.text ? H.clip(hn.cur.text, 360) : "" }
            Rectangle { id: sep; anchors.top: stext.visible ? stext.bottom : smeta.bottom; anchors.topMargin: 18; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40; height: 2; color: "black" }
            Caps { id: chead; anchors.top: sep.bottom; anchors.topMargin: 14; anchors.left: parent.left; anchors.leftMargin: 40; color: root.blue; font.pixelSize: root.fs(18)
                   text: hn.cstatus === "loading" ? root.t("LOADING COMMENTS…") : hn.cstatus === "none" ? root.t("NO COMMENTS YET") : hn.cstatus === "error" ? root.t("COULD NOT LOAD COMMENTS") : hn.cstatus === "cached" ? root.t("TOP COMMENTS · OFFLINE") : root.t("TOP COMMENTS") }
            Column {
                anchors.top: chead.bottom; anchors.topMargin: 12; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
                spacing: 26
                Repeater {
                    model: hn.crows
                    Column {
                        width: parent.width; spacing: 8
                        Caps { width: parent.width; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18); text: modelData.by.toUpperCase() + "  ·  " + root.t(modelData.age).toUpperCase() }
                        Text { width: parent.width; textFormat: Text.PlainText; wrapMode: Text.WordWrap; color: "black"; font.family: root.serif; font.pixelSize: root.fs(29)
                               lineHeightMode: Text.FixedHeight; lineHeight: 37; text: modelData.text }
                    }
                }
            }
            Row {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
                Btn { width: 260; label: root.t("‹ Prev"); dim: hn.cpage === 0; onClicked: hn.cpage = Math.max(0, hn.cpage - 1) }
                Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                       text: hn.comments.length ? (hn.cpage + 1) + " / " + hn.cpages : "0 / 0" }
                Btn { width: 260; label: root.t("Next ›"); dim: hn.cpage >= hn.cpages - 1; onClicked: hn.cpage = Math.min(hn.cpages - 1, hn.cpage + 1) }
            }
        }
    }
}
