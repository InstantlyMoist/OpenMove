import QtQuick
import "DinoData.js" as D
Item {
    id: dn
    readonly property var all: D.build()
    property string screen: "list"     // list | detail | quiz | qend
    property string filt: "all"        // all | Triassic | Jurassic | Cretaceous | Permian | other
    property var list: []
    property int pageNo: 0
    property int idx: 0
    property var qs: []
    property int qi: 0
    property int picked: -1
    property int score: 0
    property var rec: ({ best: 0, played: 0 })
    readonly property int perPage: 8
    readonly property var pageItems: list.slice(pageNo * perPage, pageNo * perPage + perPage)
    readonly property int pages: Math.max(1, Math.ceil(list.length / perPage))
    readonly property var cur: list.length > idx ? list[idx] : null
    readonly property var q: qs.length > qi ? qs[qi] : null
    readonly property real pxPerM: 20

    function save() { sys.writeData("dinosaurs", JSON.stringify(rec)) }
    function applyFilter(f) {
        filt = f
        list = D.filterBy(all, f).sort(function (a, b) { return b.len - a.len })
        pageNo = 0
    }
    function openRow(i) { idx = pageNo * perPage + i; screen = "detail" }
    function move(d) { var n = idx + d; if (n >= 0 && n < list.length) idx = n }
    function startQuiz() { qs = D.makeQuiz(all, 10, Math.random); qi = 0; picked = -1; score = 0; screen = "quiz" }
    function pick(i) { if (picked >= 0 || !q) return; picked = i; if (i === q.ans) score++ }
    function next() {
        if (qi >= qs.length - 1) { rec = { best: Math.max(rec.best, score), played: rec.played + 1 }; save(); screen = "qend" }
        else { qi++; picked = -1 }
    }
    Component.onCompleted: {
        try { var d = JSON.parse(sys.readData("dinosaurs") || "{}"); rec = { best: d.best || 0, played: d.played || 0 } } catch (e) {}
        applyFilter("all")
    }

    AppHeader {
        id: hd; title: root.t("Dinosaurs")
        note: dn.screen === "quiz" ? root.t("Q %1/10 · SCORE %2", dn.qi + 1, dn.score)
            : dn.screen === "detail" && dn.cur ? root.t(dn.cur.per).toUpperCase()
            : dn.screen === "qend" ? root.t("BEST %1/10", dn.rec.best) : root.t("60 ANIMALS")
    }

    // ---- list with period filters ----
    Item {
        visible: dn.screen === "list"; anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1300
        Flow { id: ff; x: 29; width: 800; spacing: 12
            Repeater {
                model: [["all", root.t("All 60")], ["Triassic", root.t("Triassic")], ["Jurassic", root.t("Jurassic")], ["Cretaceous", root.t("Cretaceous")], ["other", root.t("Not dinosaurs")]]
                Btn { width: 256; height: 76; size: 28; label: modelData[1]; filled: dn.filt === modelData[0]
                      onClicked: dn.applyFilter(modelData[0]) }
            }
        }
        Repeater {
            model: dn.pageItems
            Item {
                x: 0; y: ff.height + 30 + index * 88; width: 858; height: 88
                Serif { x: 29; width: 470; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.pixelSize: root.fs(40); text: modelData.n }
                Serif { anchors.right: parent.right; anchors.rightMargin: 29; width: 330; anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; font.pixelSize: root.fs(28); color: "#555"
                        text: root.t("%1 · %2 m", root.t(modelData.diet), modelData.len) }
                Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: dn.openRow(index) }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: dn.pageNo === 0; onClicked: dn.pageNo = Math.max(0, dn.pageNo - 1) }
            Btn { width: 200; label: root.t("Quiz"); filled: true; onClicked: dn.startQuiz() }
            Btn { width: 250; label: root.t("Next ›"); dim: dn.pageNo >= dn.pages - 1; onClicked: dn.pageNo = Math.min(dn.pages - 1, dn.pageNo + 1) }
        }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 170
                font.pixelSize: root.fs(28); color: "#555"; text: root.t("Page %1 of %2 · sorted longest first", dn.pageNo + 1, dn.pages) }
    }

    // ---- detail with size comparison ----
    Item {
        visible: dn.screen === "detail" && dn.cur !== null; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 1300
        Serif { id: dnm; x: 29; width: 800; font.pixelSize: root.fs(60); font.weight: Font.DemiBold; text: dn.cur ? dn.cur.n : "" }
        Column {
            anchors.top: dnm.bottom; anchors.topMargin: 16; width: 858
            Repeater {
                // t: "Lived"
                // t: "Diet"
                // t: "Length"
                // t: "Found in"
                // t: "Fun fact"
                model: dn.cur ? [["Lived", dn.cur.dino ? root.t(dn.cur.per) : root.t("%1 (not a dinosaur)", root.t(dn.cur.per))], ["Diet", root.t(dn.cur.diet)],
                                 ["Length", root.t("%1 m", dn.cur.len)], ["Found in", dn.cur.where], ["Fun fact", dn.cur.fact]] : []
                Item {
                    width: 858; height: modelData[0] === "Fun fact" ? 150 : 84
                    Caps { x: 29; width: 220; anchors.verticalCenter: parent.verticalCenter; text: root.t(modelData[0]).toUpperCase(); color: "#777"; font.pixelSize: root.fs(16) }
                    Serif { x: 270; width: 560; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); text: modelData[1] }
                    Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                }
            }
        }
        Caps { x: 29; y: 640; text: root.t("SIZE COMPARED WITH A HUMAN"); color: "#777"; font.pixelSize: root.fs(16) }
        Serif { x: 29; y: 672; width: 800; font.pixelSize: root.fs(30); text: dn.cur ? root.t("%1 · %2 m", dn.cur.n, dn.cur.len) : "" }
        Rectangle { x: 29; y: 716; width: dn.cur ? dn.cur.len * dn.pxPerM : 0; height: 48; color: "black" }
        Serif { x: 29; y: 790; width: 800; font.pixelSize: root.fs(30); color: root.blue; text: root.t("Human · 1.7 m") }
        Rectangle { x: 29; y: 834; width: D.HUMAN * dn.pxPerM; height: 48; color: root.blue }
        Serif { x: 29; y: 900; width: 800; font.pixelSize: root.fs(30); color: "#333"
                text: dn.cur ? (dn.cur.len >= 1.7 ? root.t("About %1 times the length of a person.", D.ratio(dn.cur.len)) : root.t("Shorter than a person, at about %1 of their length.", D.ratio(dn.cur.len))) : "" }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: dn.idx === 0; onClicked: dn.move(-1) }
            Btn { width: 200; label: root.t("List"); onClicked: dn.screen = "list" }
            Btn { width: 250; label: root.t("Next ›"); dim: dn.idx >= dn.list.length - 1; onClicked: dn.move(1) }
        }
    }

    // ---- quiz ----
    Item {
        visible: dn.screen === "quiz" && dn.q !== null; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 1300
        Serif { id: qtx; x: 29; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(50); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 60
                height: 150; text: dn.q ? root.t(dn.q.q) : "" }
        Repeater {
            model: dn.q ? dn.q.opts : []
            Rectangle {
                x: 29; y: qtx.height + qtx.y + 40 + index * 124; width: 800; height: 104; radius: 14; border.width: 3
                color: dn.picked < 0 ? "white" : index === dn.q.ans ? "#d6eedc" : index === dn.picked ? "#f7d0d2" : "white"
                border.color: dn.picked >= 0 && index === dn.q.ans ? root.green : "black"
                Serif { anchors.fill: parent; anchors.margins: 12; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); text: root.t(modelData) }
                MouseArea { anchors.fill: parent; onClicked: dn.pick(index) }
            }
        }
        Serif { x: 29; width: 800; anchors.top: qtx.bottom; anchors.topMargin: 560; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32)
                color: dn.picked < 0 ? "#555" : dn.picked === dn.q.ans ? root.green : root.accent
                text: dn.picked < 0 ? root.t("Tap the answer") : dn.picked === dn.q.ans ? root.t("Correct!") : root.t("Not quite: %1", root.t(dn.q.opts[dn.q.ans])) }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 500; height: 110
              size: 36; filled: dn.picked >= 0; dim: dn.picked < 0
              label: dn.qi >= dn.qs.length - 1 ? root.t("See score") : root.t("Next question ›"); onClicked: if (dn.picked >= 0) dn.next() }
    }

    // ---- quiz end ----
    Item {
        visible: dn.screen === "qend"; anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; height: 1200
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(140); font.weight: Font.DemiBold
                color: dn.score >= 8 ? root.green : dn.score >= 5 ? "black" : root.accent; text: dn.score + " / 10" }
        Serif { y: 200; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(40)
                text: (dn.score >= 8 ? root.t("Palaeontologist!") : dn.score >= 5 ? root.t("Good digging") : root.t("Keep fossil hunting")) + "\n" + root.t("Best so far: %1 / 10", dn.rec.best) }
        Column { y: 420; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
            Btn { width: 600; height: 120; size: 38; filled: true; label: root.t("Play again"); onClicked: dn.startQuiz() }
            Btn { width: 600; height: 120; size: 38; label: root.t("Back to list"); onClicked: dn.screen = "list" } }
    }
}
