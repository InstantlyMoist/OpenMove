import QtQuick
import "InventionsData.js" as I
Item {
    id: iv
    readonly property var all: I.build().sort(function (a, b) { return a.y - b.y })
    property string screen: "list"      // list | detail | quiz | qend
    property int catIdx: 0
    property var list: all
    property int pageNo: 0
    property int idx: 0
    property var qs: []
    property int qi: 0
    property int picked: -1
    property int score: 0
    property var rec: ({ best: 0, played: 0 })
    readonly property int perPage: 6
    readonly property var pageItems: list.slice(pageNo * perPage, pageNo * perPage + perPage)
    readonly property int pages: Math.max(1, Math.ceil(list.length / perPage))
    readonly property var cur: list.length > idx ? list[idx] : null
    readonly property var q: qs.length > qi ? qs[qi] : null

    function save() { sys.writeData("inventions", JSON.stringify(rec)) }
    function cycleCat() {
        catIdx = (catIdx + 1) % I.CATS.length
        var c = I.CATS[catIdx]
        list = c === "All" ? all : all.filter(function (x) { return x.cat === c })
        pageNo = 0
    }
    function openRow(i) { idx = pageNo * perPage + i; screen = "detail" }
    function move(d) { var n = idx + d; if (n >= 0 && n < list.length) idx = n }
    function startQuiz() { qs = I.makeQuiz(all, 10, Math.random); qi = 0; picked = -1; score = 0; screen = "quiz" }
    function pick(i) { if (picked >= 0 || !q) return; picked = i; if (i === q.ans) score++ }
    function next() {
        if (qi >= qs.length - 1) { rec = { best: Math.max(rec.best, score), played: rec.played + 1 }; save(); screen = "qend" }
        else { qi++; picked = -1 }
    }
    Component.onCompleted: {
        try { var d = JSON.parse(sys.readData("inventions") || "{}"); rec = { best: d.best || 0, played: d.played || 0 } } catch (e) {}
    }

    AppHeader {
        id: hd; title: root.t("Inventions")
        note: iv.screen === "quiz" ? root.t("Q %1/10 · SCORE %2", iv.qi + 1, iv.score)
            : iv.screen === "qend" ? root.t("BEST %1/10", iv.rec.best)
            : iv.screen === "detail" && iv.cur ? root.t(iv.cur.cat).toUpperCase() : root.t("100 INVENTIONS")
    }

    // ---- browse, oldest first ----
    Item {
        visible: iv.screen === "list"; anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1300
        Row { id: tr; x: 29; spacing: 14
            Btn { width: 560; height: 84; size: 32; label: root.t("Category: %1", root.t(I.CATS[iv.catIdx])) + "  ›"; onClicked: iv.cycleCat() }
            Btn { width: 255; height: 84; size: 32; label: root.t("Quiz"); filled: true; onClicked: iv.startQuiz() } }
        Repeater {
            model: iv.pageItems
            Item {
                x: 0; y: tr.height + 26 + index * 120; width: 858; height: 120
                Serif { x: 29; width: 640; y: 18; elide: Text.ElideRight; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; text: modelData.n }
                Serif { x: 29; width: 640; y: 66; elide: Text.ElideRight; font.pixelSize: root.fs(28); color: "#555"; text: modelData.who }
                Caps { anchors.right: parent.right; anchors.rightMargin: 29; y: 26; width: 150; horizontalAlignment: Text.AlignRight
                       text: String(modelData.y); font.pixelSize: root.fs(26); color: root.blue }
                Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: iv.openRow(index) }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: iv.pageNo === 0; onClicked: iv.pageNo = Math.max(0, iv.pageNo - 1) }
            Item { width: 200; height: 96 }
            Btn { width: 250; label: root.t("Next ›"); dim: iv.pageNo >= iv.pages - 1; onClicked: iv.pageNo = Math.min(iv.pages - 1, iv.pageNo + 1) }
        }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 170
                font.pixelSize: root.fs(28); color: "#555"; text: root.t("Page %1 of %2 · %3 inventions", iv.pageNo + 1, iv.pages, iv.list.length) }
    }

    // ---- detail ----
    Item {
        visible: iv.screen === "detail" && iv.cur !== null; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 1300
        Serif { id: ivn; x: 29; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(58); font.weight: Font.DemiBold; text: iv.cur ? iv.cur.n : "" }
        Serif { id: ivw; x: 29; anchors.top: ivn.bottom; anchors.topMargin: 16; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); color: "#444"
                text: iv.cur ? root.t("by %1", iv.cur.who) : "" }
        Serif { id: ivy; x: 29; anchors.top: ivw.bottom; anchors.topMargin: 26; font.pixelSize: root.fs(72); font.weight: Font.DemiBold; color: root.blue
                text: iv.cur ? String(iv.cur.y) : "" }
        Rectangle { x: 29; y: ivy.y + ivy.height + 30; width: 800; height: 2; color: "#ddd" }
        Serif { x: 29; anchors.top: ivy.bottom; anchors.topMargin: 60; width: 800; wrapMode: Text.WordWrap
                lineHeightMode: Text.FixedHeight; lineHeight: 50; font.pixelSize: root.fs(36); text: iv.cur ? iv.cur.story : "" }
        Caps { x: 29; y: 1080; text: root.t("CATEGORY · %1", iv.cur ? root.t(iv.cur.cat).toUpperCase() : ""); color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 2 }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: iv.idx === 0; onClicked: iv.move(-1) }
            Btn { width: 200; label: root.t("List"); onClicked: iv.screen = "list" }
            Btn { width: 250; label: root.t("Next ›"); dim: iv.idx >= iv.list.length - 1; onClicked: iv.move(1) }
        }
    }

    // ---- quiz ----
    Item {
        visible: iv.screen === "quiz" && iv.q !== null; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 1300
        Serif { id: qtx; x: 29; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(46); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 56
                height: 150; text: iv.q ? iv.q.q : "" }
        Repeater {
            model: iv.q ? iv.q.opts : []
            Rectangle {
                x: 29; y: qtx.height + qtx.y + 40 + index * 124; width: 800; height: 104; radius: 14; border.width: 3
                color: iv.picked < 0 ? "white" : index === iv.q.ans ? "#d6eedc" : index === iv.picked ? "#f7d0d2" : "white"
                border.color: iv.picked >= 0 && index === iv.q.ans ? root.green : "black"
                Serif { anchors.fill: parent; anchors.margins: 12; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); text: modelData }
                MouseArea { anchors.fill: parent; onClicked: iv.pick(index) }
            }
        }
        Serif { x: 29; width: 800; anchors.top: qtx.bottom; anchors.topMargin: 560; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32)
                color: iv.picked < 0 ? "#555" : iv.picked === iv.q.ans ? root.green : root.accent
                text: iv.picked < 0 ? root.t("Tap the answer") : iv.picked === iv.q.ans ? root.t("Correct!") : root.t("Not quite: %1", iv.q.opts[iv.q.ans]) }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 500; height: 110
              size: 36; filled: iv.picked >= 0; dim: iv.picked < 0
              label: iv.qi >= iv.qs.length - 1 ? root.t("See score") : root.t("Next question ›"); onClicked: if (iv.picked >= 0) iv.next() }
    }

    // ---- quiz end ----
    Item {
        visible: iv.screen === "qend"; anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; height: 1200
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(140); font.weight: Font.DemiBold
                color: iv.score >= 8 ? root.green : iv.score >= 5 ? "black" : root.accent; text: iv.score + " / 10" }
        Serif { y: 200; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(40)
                text: (iv.score >= 8 ? root.t("A true inventor") : iv.score >= 5 ? root.t("Well engineered") : root.t("Keep tinkering")) + "\n" + root.t("Best so far: %1 / 10", iv.rec.best) }
        Column { y: 420; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
            Btn { width: 600; height: 120; size: 38; filled: true; label: root.t("Play again"); onClicked: iv.startQuiz() }
            Btn { width: 600; height: 120; size: 38; label: root.t("Back to list"); onClicked: iv.screen = "list" } }
    }
}
