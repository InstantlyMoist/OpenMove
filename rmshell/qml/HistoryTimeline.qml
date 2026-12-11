import QtQuick
import "TimelineData.js" as T
Item {
    id: ht
    readonly property var all: T.build()
    property var eraCounts: countEras()
    property string screen: "menu"      // menu | era | quiz | qend
    property int eraIdx: 0
    property var eraList: []
    property int pageNo: 0
    property var qs: []
    property int qi: 0
    property int picked: -1
    property int score: 0
    property var rec: ({ best: 0, played: 0, asked: 0, correct: 0 })
    readonly property int perPage: 6
    readonly property var pageItems: eraList.slice(pageNo * perPage, pageNo * perPage + perPage)
    readonly property int pages: Math.max(1, Math.ceil(eraList.length / perPage))
    readonly property var q: qs.length > qi ? qs[qi] : null

    function save() { sys.writeData("timeline", JSON.stringify(rec)) }
    function countEras() {
        var c = [0, 0, 0, 0, 0, 0, 0]
        for (var i = 0; i < all.length; i++) c[all[i].era]++
        return c
    }
    function openEra(i) {
        eraIdx = i
        eraList = all.filter(function (e) { return e.era === i })
        pageNo = 0; screen = "era"
    }
    function startQuiz() {
        qs = T.makeQuiz(all, 10, Math.random); qi = 0; picked = -1; score = 0; screen = "quiz"
    }
    function pick(i) {
        if (picked >= 0 || !q) return
        picked = i
        var r = { best: rec.best, played: rec.played, asked: rec.asked + 1, correct: rec.correct + (i === q.ans ? 1 : 0) }
        if (i === q.ans) score++
        rec = r; save()
    }
    function next() {
        if (qi >= qs.length - 1) {
            rec = { best: Math.max(rec.best, score), played: rec.played + 1, asked: rec.asked, correct: rec.correct }
            save(); screen = "qend"
        } else { qi++; picked = -1 }
    }
    function eraTitle(i) { return root.t(T.ERAS[i].name) }
    Component.onCompleted: {
        try { var d = JSON.parse(sys.readData("timeline") || "{}")
              rec = { best: d.best || 0, played: d.played || 0, asked: d.asked || 0, correct: d.correct || 0 } } catch (e) {}
    }

    AppHeader {
        id: hd; title: root.t("History")
        note: ht.screen === "quiz" ? root.t("Q %1/10 · SCORE %2", ht.qi + 1, ht.score)
            : ht.screen === "era" ? ht.eraTitle(ht.eraIdx).toUpperCase()
            : ht.screen === "qend" ? root.t("BEST %1/10", ht.rec.best) : root.t("314 EVENTS")
    }

    // ---- menu: choose an era ----
    Column {
        visible: ht.screen === "menu"; anchors.top: hd.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
        Repeater {
            model: T.ERAS
            Btn { width: 800; height: 100; size: 34; label: root.t(modelData.name) + "  ·  " + ht.eraCounts[index]
                  onClicked: ht.openEra(index) }
        }
        Item { width: 1; height: 16 }
        Btn { width: 800; height: 110; size: 38; filled: true; label: root.t("Which came first? · quiz"); onClicked: ht.startQuiz() }
        Item { width: 1; height: 10 }
        Caps { width: 800; horizontalAlignment: Text.AlignHCenter; text: root.t("YOUR QUIZ RECORD"); color: "#777" }
        Serif { width: 800; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(34)
                text: root.t("Best round: %1 / 10 · rounds played %2", ht.rec.best, ht.rec.played) + "\n"
                      + root.t("Correct answers: %1 of %2", ht.rec.correct, ht.rec.asked) }
    }

    // ---- era list, 6 per page ----
    Item {
        visible: ht.screen === "era"; anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 1300
        Repeater {
            model: ht.pageItems
            Item {
                x: 0; y: index * 150; width: 858; height: 150
                Caps { x: 29; width: 200; anchors.top: parent.top; anchors.topMargin: 26; text: root.t(T.yearText(modelData.y))
                       font.pixelSize: root.fs(22); color: root.blue; wrapMode: Text.WordWrap }
                Serif { x: 250; width: 580; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap
                        font.pixelSize: root.fs(32); lineHeightMode: Text.FixedHeight; lineHeight: 38; text: modelData.t }
                Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: ht.pageNo === 0; onClicked: ht.pageNo = Math.max(0, ht.pageNo - 1) }
            Btn { width: 200; label: root.t("Eras"); onClicked: ht.screen = "menu" }
            Btn { width: 250; label: root.t("Next ›"); dim: ht.pageNo >= ht.pages - 1; onClicked: ht.pageNo = Math.min(ht.pages - 1, ht.pageNo + 1) }
        }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 170
                font.pixelSize: root.fs(28); color: "#555"; text: root.t("Page %1 of %2", ht.pageNo + 1, ht.pages) }
    }

    // ---- quiz: which came first ----
    Item {
        visible: ht.screen === "quiz" && ht.q !== null; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 1300
        Serif { id: qh; x: 29; width: 800; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; text: root.t("Which happened first?") }
        Repeater {
            model: 2
            Rectangle {
                readonly property var ev: ht.q ? (index === 0 ? ht.q.a : ht.q.b) : null
                x: 29; y: qh.height + 40 + index * 300; width: 800; height: 260; radius: 14; border.width: 4
                color: ht.picked < 0 ? "white" : index === ht.q.ans ? "#d6eedc" : index === ht.picked ? "#f7d0d2" : "white"
                border.color: ht.picked >= 0 && index === ht.q.ans ? root.green : "black"
                Serif { x: 30; width: 740; y: 24; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); lineHeightMode: Text.FixedHeight; lineHeight: 44
                        text: ev ? ev.t : "" }
                Serif { x: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                        color: ht.picked >= 0 ? "black" : "#666"; text: ht.picked >= 0 && ev ? root.t(T.yearText(ev.y)) : root.t("tap to choose") }
                MouseArea { anchors.fill: parent; onClicked: ht.pick(index) }
            }
        }
        Serif { x: 29; width: 800; y: qh.height + 640; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32)
                color: ht.picked < 0 ? "#555" : ht.picked === ht.q.ans ? root.green : root.accent
                text: ht.picked < 0 ? root.t("Choose the card that happened earlier") : ht.picked === ht.q.ans ? root.t("Correct!") : root.t("The other one came first") }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 500; height: 110
              size: 36; filled: ht.picked >= 0; dim: ht.picked < 0
              label: ht.qi >= ht.qs.length - 1 ? root.t("See score") : root.t("Next ›"); onClicked: if (ht.picked >= 0) ht.next() }
    }

    // ---- quiz end ----
    Item {
        visible: ht.screen === "qend"; anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; height: 1200
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(140); font.weight: Font.DemiBold
                color: ht.score >= 8 ? root.green : ht.score >= 5 ? "black" : root.accent; text: ht.score + " / 10" }
        Serif { y: 200; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(40)
                text: (ht.score >= 8 ? root.t("Sharp sense of time") : ht.score >= 5 ? root.t("Solid chronology") : root.t("Keep studying the dates")) + "\n" + root.t("Best round so far: %1 / 10", ht.rec.best) }
        Column { y: 420; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
            Btn { width: 600; height: 120; size: 38; filled: true; label: root.t("Another round"); onClicked: ht.startQuiz() }
            Btn { width: 600; height: 120; size: 38; label: root.t("Menu"); onClicked: ht.screen = "menu" } }
    }
}
