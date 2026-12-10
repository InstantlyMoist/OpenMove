import QtQuick
import "CountriesData.js" as C
Item {
    id: cn
    property var allC: C.parse().sort(function (a, b) { return a.name < b.name ? -1 : a.name > b.name ? 1 : 0 })
    property string screen: "menu"       // menu | pick | list | detail | quiz | qend
    property string pickMode: "letter"  // letter | cont
    property string listTitle: ""
    property var items: []
    property int pageNo: 0
    property int idx: 0
    property var qs: []
    property int qi: 0
    property int picked: -1
    property int score: 0
    property var rec: ({ best: 0, played: 0 })
    readonly property int perPage: 10
    readonly property var cur: items.length > idx ? items[idx] : null
    readonly property var pageItems: items.slice(pageNo * perPage, pageNo * perPage + perPage)
    readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
    readonly property var letters: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
    readonly property var q: qs.length > qi ? qs[qi] : null
    readonly property var facts: cur ? [["Capital", cur.cap], ["Continent", cur.cont], ["Population", C.popText(cur.popM)],
                                         ["Area", C.areaText(cur.area)], ["Languages", cur.lang], ["Currency", cur.cur],
                                         ["Calling code", cur.code]] : []

    function save() { sys.writeData("countries", JSON.stringify(rec)) }
    function countLetter(l) {
        var n = 0
        for (var i = 0; i < allC.length; i++) if (allC[i].name.charAt(0) === l) n++
        return n
    }
    function countCont(c) {
        var n = 0
        for (var i = 0; i < allC.length; i++) if (allC[i].cont === c) n++
        return n
    }
    function openLetter(l) {
        items = allC.filter(function (c) { return c.name.charAt(0) === l })
        listTitle = "Starts with " + l; pageNo = 0; screen = "list"
    }
    function openCont(c) {
        items = allC.filter(function (x) { return x.cont === c })
        listTitle = c; pageNo = 0; screen = "list"
    }
    function openRow(i) { idx = pageNo * perPage + i; screen = "detail" }
    function move(d) { var n = idx + d; if (n >= 0 && n < items.length) idx = n }
    function startQuiz() {
        qs = C.makeQuiz(allC, 10, Math.random); qi = 0; picked = -1; score = 0; screen = "quiz"
    }
    function pick(i) {
        if (picked >= 0 || !q) return
        picked = i
        if (i === q.ans) score++
    }
    function next() {
        if (qi >= qs.length - 1) {
            rec = { best: Math.max(rec.best, score), played: rec.played + 1 }
            save(); screen = "qend"
        } else { qi++; picked = -1 }
    }
    Component.onCompleted: {
        try { var d = JSON.parse(sys.readData("countries") || "{}"); rec = { best: d.best || 0, played: d.played || 0 } } catch (e) {}
    }

    AppHeader {
        id: hd; title: "Countries"
        note: cn.screen === "quiz" ? "Q " + (cn.qi + 1) + "/10 · SCORE " + cn.score
            : cn.screen === "detail" ? (cn.idx + 1) + " / " + cn.items.length
            : cn.screen === "list" ? cn.items.length + " COUNTRIES"
            : cn.screen === "qend" ? "BEST " + cn.rec.best + "/10" : "195 COUNTRIES"
    }

    // ---- menu ----
    Column {
        visible: cn.screen === "menu"; anchors.top: hd.bottom; anchors.topMargin: 40
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
        Btn { width: 800; height: 120; size: 40; label: "Browse A–Z"; onClicked: { cn.pickMode = "letter"; cn.screen = "pick" } }
        Btn { width: 800; height: 120; size: 40; label: "Browse by continent"; onClicked: { cn.pickMode = "cont"; cn.screen = "pick" } }
        Btn { width: 800; height: 120; size: 40; label: "Quiz · 10 questions"; filled: true; onClicked: cn.startQuiz() }
        Btn { width: 800; height: 120; size: 40; label: "Random country"
              onClicked: { cn.items = [cn.allC[Math.floor(Math.random() * cn.allC.length)]]; cn.idx = 0; cn.listTitle = "Random"; cn.screen = "detail" } }
        Item { width: 1; height: 30 }
        Caps { width: 800; horizontalAlignment: Text.AlignHCenter; text: "YOUR QUIZ RECORD"; color: "#777" }
        Serif { width: 800; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(38)
                text: "Best score: " + cn.rec.best + " / 10\nQuizzes played: " + cn.rec.played }
    }

    // ---- pick a letter or continent ----
    Item {
        visible: cn.screen === "pick"; anchors.top: hd.bottom; anchors.topMargin: 30
        width: 858; height: 1200
        Caps { id: pk; x: 29; text: cn.pickMode === "letter" ? "PICK A LETTER" : "PICK A CONTINENT"; color: "#777" }
        Flow {
            visible: cn.pickMode === "letter"; anchors.top: pk.bottom; anchors.topMargin: 20; x: 29; width: 800; spacing: 8
            Repeater { model: cn.letters
                Btn { width: 114; height: 110; size: 44; label: modelData; dim: cn.countLetter(modelData) === 0
                      onClicked: if (cn.countLetter(modelData) > 0) cn.openLetter(modelData) } }
        }
        Flow {
            visible: cn.pickMode === "cont"; anchors.top: pk.bottom; anchors.topMargin: 20; x: 29; width: 800; spacing: 20
            Repeater { model: C.CONTINENTS
                Btn { width: 390; height: 130; size: 36; label: modelData + " · " + cn.countCont(modelData)
                      onClicked: cn.openCont(modelData) } }
        }
    }

    // ---- list of countries, 10 per page ----
    Item {
        visible: cn.screen === "list"; anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1300
        Caps { x: 29; id: lt; text: cn.listTitle.toUpperCase(); color: "#777" }
        Repeater {
            model: cn.pageItems
            Item {
                x: 0; y: lt.height + 20 + index * 96; width: 858; height: 96
                Serif { x: 29; anchors.verticalCenter: parent.verticalCenter; width: 520; elide: Text.ElideRight; font.pixelSize: root.fs(38); text: modelData.name }
                Serif { anchors.right: parent.right; anchors.rightMargin: 29; anchors.verticalCenter: parent.verticalCenter
                        width: 260; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; font.pixelSize: root.fs(28); color: "#555"; text: modelData.cap }
                Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: cn.openRow(index) }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: "‹ Prev"; dim: cn.pageNo === 0; onClicked: cn.pageNo = Math.max(0, cn.pageNo - 1) }
            Btn { width: 200; label: "Back"; onClicked: cn.screen = "pick" }
            Btn { width: 250; label: "Next ›"; dim: cn.pageNo >= cn.pages - 1; onClicked: cn.pageNo = Math.min(cn.pages - 1, cn.pageNo + 1) }
        }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 170
                font.pixelSize: root.fs(28); color: "#555"; text: "Page " + (cn.pageNo + 1) + " of " + cn.pages }
    }

    // ---- country detail ----
    Item {
        visible: cn.screen === "detail" && cn.cur !== null; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 1300
        Serif { id: nm; x: 29; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; text: cn.cur ? cn.cur.name : "" }
        Column {
            anchors.top: nm.bottom; anchors.topMargin: 30; x: 0; width: 858
            Repeater {
                model: cn.facts
                Item {
                    width: 858; height: 104
                    Caps { x: 29; width: 250; anchors.verticalCenter: parent.verticalCenter; text: modelData[0].toUpperCase(); color: "#777"; font.pixelSize: root.fs(16) }
                    Serif { x: 300; width: 530; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); text: modelData[1] }
                    Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: "‹ Prev"; dim: cn.idx === 0; onClicked: cn.move(-1) }
            Btn { width: 200; label: "List"; onClicked: cn.screen = cn.listTitle === "Random" ? "menu" : "list" }
            Btn { width: 250; label: "Next ›"; dim: cn.idx >= cn.items.length - 1; onClicked: cn.move(1) }
        }
    }

    // ---- quiz ----
    Item {
        visible: cn.screen === "quiz" && cn.q !== null; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 1300
        Serif { id: qtx; x: 29; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(50); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 60
                height: 150; text: cn.q ? cn.q.q : "" }
        Repeater {
            model: cn.q ? cn.q.opts : []
            Rectangle {
                x: 29; y: qtx.height + qtx.y + 40 + index * 124; width: 800; height: 104; radius: 14; border.width: 3
                color: cn.picked < 0 ? "white" : index === cn.q.ans ? "#d6eedc" : index === cn.picked ? "#f7d0d2" : "white"
                border.color: cn.picked >= 0 && index === cn.q.ans ? root.green : "black"
                Serif { anchors.fill: parent; anchors.margins: 12; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); text: modelData }
                MouseArea { anchors.fill: parent; onClicked: cn.pick(index) }
            }
        }
        Serif { x: 29; width: 800; anchors.top: qtx.bottom; anchors.topMargin: 560; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32)
                color: cn.picked < 0 ? "#555" : cn.picked === cn.q.ans ? root.green : root.accent
                text: cn.picked < 0 ? "Tap the answer" : cn.picked === cn.q.ans ? "Correct!" : "Not quite: " + cn.q.opts[cn.q.ans] }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 500; height: 110
              size: 36; filled: cn.picked >= 0; dim: cn.picked < 0
              label: cn.qi >= cn.qs.length - 1 ? "See score" : "Next question ›"; onClicked: if (cn.picked >= 0) cn.next() }
    }

    // ---- quiz end ----
    Item {
        visible: cn.screen === "qend"; anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; height: 1200
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(140); font.weight: Font.DemiBold
                color: cn.score >= 8 ? root.green : cn.score >= 5 ? "black" : root.accent; text: cn.score + " / 10" }
        Serif { id: vd; y: 200; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(40)
                text: (cn.score === 10 ? "Perfect!" : cn.score >= 8 ? "Excellent geography" : cn.score >= 5 ? "Well done" : "Keep exploring")
                      + "\nBest so far: " + cn.rec.best + " / 10" }
        Column { y: 420; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
            Btn { width: 600; height: 120; size: 38; filled: true; label: "Play again"; onClicked: cn.startQuiz() }
            Btn { width: 600; height: 120; size: 38; label: "Menu"; onClicked: cn.screen = "menu" } }
    }
}
