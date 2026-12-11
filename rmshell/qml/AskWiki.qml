import QtQuick
import "AskWiki.js" as W
Item {
    id: aw
    property string lang: "en"
    property string view: "search"          // search | article | simple
    property bool typing: true
    property var results: []
    property string sstatus: ""             // "" | loading | empty | error
    property string title: ""
    property string extract: ""
    property string descr: ""
    property string astatus: ""
    property var pages: []
    property int pg: 0
    property string simple: ""
    property bool explaining: false
    property string err: ""
    function get(url, cb) {
        var x = new XMLHttpRequest(), fin = false
        function done(d) { if (fin) return; fin = true; cb(d) }
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) { try { done(JSON.parse(x.responseText)) } catch (e) { done(null) } } else done(null)
        }
        x.ontimeout = function () { done(null) }
        x.onerror = function () { done(null) }
        x.open("GET", url); x.timeout = 15000; x.setRequestHeader("Api-User-Agent", "rmshell/1.0"); x.send()
    }
    property int ticket: 0
    function search() {
        var q = kb.text.trim(); if (!q) return
        typing = false; sstatus = "loading"; results = []; var t = ++ticket
        get(W.searchUrl(lang, q), function(d) {
            if (t !== aw.ticket) return
            var r = d && d.query && d.query.search ? d.query.search : null
            if (!r) { aw.sstatus = "error"; return }
            aw.results = r.map(function(e) { return { title: e.title, snip: W.strip(e.snippet) } })
            aw.sstatus = r.length ? "" : "empty"
        })
    }
    function open(t) {
        title = t; extract = ""; descr = ""; pages = []; pg = 0; simple = ""; astatus = "loading"; view = "article"; var k = ++ticket
        get(W.summaryUrl(lang, t), function(d) {
            if (k !== aw.ticket) return
            if (!d || !d.extract) { aw.astatus = "error"; return }
            aw.title = d.title || t; aw.descr = d.description || ""; aw.extract = d.extract
            aw.pages = W.paginate(d.extract, 560); aw.astatus = "ok"
        })
    }
    // Offline AI settings (Settings > Offline AI); defaults give the original behaviour
    function aiTokens(base) { var l = root.setting("ai.length", "normal"); return Math.round(base * (l === "short" ? 0.5 : l === "long" ? 2 : 1)) }
    function aiTemp(base) { var c = root.setting("ai.creativity", "balanced"); return Math.max(0.1, Math.min(1.2, base + (c === "precise" ? -0.3 : c === "creative" ? 0.3 : 0))) }
    function aiStyle() { var s = root.setting("ai.style", "plain"); return s === "friendly" ? " Be warm and friendly." : s === "concise" ? " Be very concise: one or two short sentences." : "" }
    function aiLang() { var l = root.setting("ai.language", "auto"); return l === "auto" ? "" : " Always answer in " + l + "." }
    function explain() {
        if (!extract || explaining) return
        simple = ""; err = ""; explaining = true; view = "simple"
        var src = extract.length > 900 ? W.paginate(extract, 900)[0] : extract
        llm.ask([{ role: "system", content: "You explain things simply to a 10 year old. Use short, plain sentences, at most 70 words." + (root.setting("ai.language", "auto") !== "auto" ? aiLang() : lang === "nl" ? " Answer in Dutch." : " Answer in English.") + aiStyle() },
                 { role: "user", content: "Explain \"" + title + "\" simply, based on this text:\n" + src }], aiTokens(150), aiTemp(0.5))
    }
    Connections { target: llm
        function onToken(t) { if (aw.explaining) aw.simple += t }
        function onFinished(t) { if (aw.explaining) { aw.explaining = false; aw.simple = t.trim() } }
        function onFailed(e) { if (aw.explaining) { aw.explaining = false; aw.err = root.t("The AI could not answer (%1).", e) } } }

    AppHeader { id: hd; title: root.t("Ask Wiki"); note: aw.view === "article" && aw.pages.length ? root.t("PAGE %1 / %2", aw.pg + 1, aw.pages.length) : aw.view === "simple" ? root.t("EXPLAINED SIMPLY") : root.t("WIKIPEDIA · %1", aw.lang.toUpperCase()) }

    // ── search ──
    Item { visible: aw.view === "search"; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.bottom: parent.bottom; width: 858
        Row { id: top; spacing: 12; width: 858
            Rectangle { width: 628; height: 90; radius: 16; border.width: 3; border.color: aw.typing ? "black" : "#bbb"
                Text { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 588; elide: Text.ElideLeft; font.family: root.sans; font.pixelSize: root.fs(32)
                       text: kb.text.length ? kb.text + (aw.typing ? "▏" : "") : root.t("Search Wikipedia…"); color: kb.text.length ? "black" : "#999" }
                MouseArea { anchors.fill: parent; onClicked: aw.typing = true } }
            Repeater { model: ["en", "nl"]
                Btn { width: 100; height: 90; size: 28; label: modelData.toUpperCase(); filled: aw.lang === modelData
                      onClicked: { aw.lang = modelData; if (kb.text.trim()) aw.search() } } } }
        Column { anchors.top: top.bottom; anchors.topMargin: 14; width: 858; spacing: 10
            Serif { visible: aw.sstatus === "loading"; font.pixelSize: root.fs(34); color: "#777"; text: root.t("Searching…") }
            Serif { visible: aw.sstatus === "empty"; font.pixelSize: root.fs(34); color: "#777"; text: root.t("Nothing found. Try other words.") }
            Serif { visible: aw.sstatus === "error"; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: root.accent; text: root.t("No connection to Wikipedia.") }
            Serif { visible: aw.sstatus === "" && aw.results.length === 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); color: "#999"; text: root.t("Type a topic, then tap Search. Read the summary page by page, or ask the offline AI to explain it simply.") }
            Repeater { model: aw.typing ? [] : aw.results
                Rectangle { width: 858; height: 128; radius: 14; border.width: 3
                    Serif { x: 22; y: 8; width: 814; elide: Text.ElideRight; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; text: modelData.title }
                    Text { x: 22; y: 58; width: 814; height: 60; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(23); color: "#555"; text: modelData.snip }
                    MouseArea { anchors.fill: parent; onClicked: aw.open(modelData.title) } } } }
        Column { anchors.bottom: parent.bottom; spacing: 10; width: 858
            Keyboard { id: kb; visible: aw.typing; onEnter: aw.search(); onHide: aw.typing = false }
            Btn { visible: !aw.typing; width: 858; label: root.t("Type a new search"); onClicked: aw.typing = true } }
    }

    // ── article ──
    Item { visible: aw.view === "article" || aw.view === "simple"; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; width: 858
        Serif { id: ttl; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(54); font.weight: Font.DemiBold; text: aw.title }
        Caps { id: ds; visible: aw.descr !== "" && aw.view === "article"; anchors.top: ttl.bottom; anchors.topMargin: 4; width: 858; elide: Text.ElideRight; font.pixelSize: root.fs(18); color: "#777"; text: aw.descr.toUpperCase() }
        Rectangle { id: rl; anchors.top: ds.visible ? ds.bottom : ttl.bottom; anchors.topMargin: 10; width: 858; height: 3 }
        Serif { anchors.top: rl.bottom; anchors.topMargin: 24; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); lineHeight: 1.18
                color: aw.view === "article" && aw.astatus !== "ok" || aw.view === "simple" && aw.explaining ? "#777" : "black"
                text: aw.view === "article" ? (aw.astatus === "ok" ? aw.pages[aw.pg] : aw.astatus === "error" ? root.t("No summary available for this page.") : root.t("Loading…"))
                                            : (aw.err ? aw.err : aw.simple || (llm.status === "loading" ? root.t("Waking the AI…") : root.t("Thinking…"))) }
        Row { anchors.bottom: parent.bottom; spacing: 14
            Btn { visible: aw.view === "article"; width: 274; label: root.t("‹ Prev"); dim: aw.pg === 0; onClicked: if (aw.pg > 0) aw.pg-- }
            Btn { visible: aw.view === "article"; width: 274; label: root.t("Next ›"); dim: aw.pg >= aw.pages.length - 1; onClicked: if (aw.pg < aw.pages.length - 1) aw.pg++ }
            Btn { visible: aw.view === "article"; width: 274; label: root.t("Explain simply"); size: 26; dim: aw.astatus !== "ok"; filled: aw.astatus === "ok"; onClicked: aw.explain() }
            Btn { visible: aw.view === "simple"; width: 420; label: aw.explaining ? root.t("Stop") : root.t("‹ Original"); filled: aw.explaining
                  onClicked: { if (aw.explaining) { aw.explaining = false; llm.stop() } else aw.view = "article" } }
            Btn { width: aw.view === "simple" ? 424 : 858 - 3 * 288 + 0; visible: aw.view === "simple"; label: root.t("Results"); onClicked: { aw.explaining = false; llm.stop(); aw.view = "search" } } }
        Btn { visible: aw.view === "article"; anchors.bottom: parent.bottom; anchors.bottomMargin: 110; width: 858; height: 80; size: 28; label: root.t("‹ Back to results"); onClicked: aw.view = "search" }
    }
    // "app:AskWiki#demo" (README screenshots): open an article and explain it
    Timer { interval: 300; running: String(root.page).indexOf("#demo") >= 0; onTriggered: aw.open("Octopus") }
    Timer { interval: 7000; running: String(root.page).indexOf("#demo") >= 0; onTriggered: aw.explain() }
}
