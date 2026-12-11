import QtQuick
import "SolarData.js" as S
Item {
    id: ss
    readonly property var bodies: S.BODIES
    property string screen: "menu"      // menu | orbits | browse | detail | scale | quiz | qend
    property string filt: "sun"         // sun | dwarf | moon
    property var list: []
    property int idx: 0
    property int pageNo: 0
    property var qs: []
    property int qi: 0
    property int picked: -1
    property int score: 0
    property var rec: ({ best: 0, played: 0 })
    readonly property int perPage: 8
    readonly property var cur: list.length > idx ? list[idx] : null
    readonly property var pageItems: list.slice(pageNo * perPage, pageNo * perPage + perPage)
    readonly property int pages: Math.max(1, Math.ceil(list.length / perPage))
    readonly property var q: qs.length > qi ? qs[qi] : null
    readonly property var facts: cur ? factRows(cur) : []
    readonly property var scaleList: bodies.filter(function (b) { return b.k !== "dwarf" && b.k !== "moon" || b.n === "Moon"; })
                                       .sort(function (a, b) { return b.dia - a.dia })
    readonly property real cx: 429
    readonly property real cy: 429

    function save() { sys.writeData("solar", JSON.stringify(rec)) }
    function factRows(b) {
        // row names stay English (one is compared below) and are translated where shown
        var r = [["Type", b.k === "star" ? root.t("Star") : b.k === "planet" ? root.t("Planet") : b.k === "dwarf" ? root.t("Dwarf planet") : root.t("Moon of %1", b.par)]]
        if (b.au !== undefined) r.push(["From the Sun", root.t("%1 AU · %2 million km", b.au, S.group(Math.round(b.au * 149.6)))])
        r.push(["Diameter", root.t("%1 · %2 Earth", S.kmText(b.dia), S.earthRatio(b.dia))])
        r.push(["Orbit length", b.per])
        if (b.moons !== undefined) r.push(["Known moons", String(b.moons)])
        if (b.temp) r.push(["Temperature", b.temp])
        r.push(["Did you know", b.fact])
        return r
    }
    function setFilter(f) {
        filt = f
        list = f === "sun" ? bodies.filter(function (b) { return b.k === "star" || b.k === "planet" })
             : f === "dwarf" ? S.ofKind("dwarf") : bodies.filter(function (b) { return b.k === "moon" })
        pageNo = 0; screen = "browse"
    }
    function openBody(n) {
        list = bodies.filter(function (b) { return b.k === "star" || b.k === "planet" })
        idx = list.map(function (b) { return b.n }).indexOf(n); screen = "detail"
    }
    function openFrom(i) { idx = pageNo * perPage + i; screen = "detail" }
    function move(d) { var n = idx + d; if (n >= 0 && n < list.length) idx = n }
    function startQuiz() { qs = S.makeQuiz(Math.random, 10); qi = 0; picked = -1; score = 0; screen = "quiz" }
    function pick(i) { if (picked >= 0 || !q) return; picked = i; if (i === q.ans) score++ }
    function next() {
        if (qi >= qs.length - 1) { rec = { best: Math.max(rec.best, score), played: rec.played + 1 }; save(); screen = "qend" }
        else { qi++; picked = -1 }
    }
    // Planet dot positions on the orbit map (planets spread evenly around the ring, not real positions)
    function dotX(i) { return cx + S.orbitR(S.planets()[i].au) * Math.cos(i * Math.PI / 4 - Math.PI / 2) }
    function dotY(i) { return cy + S.orbitR(S.planets()[i].au) * Math.sin(i * Math.PI / 4 - Math.PI / 2) }
    Component.onCompleted: {
        try { var d = JSON.parse(sys.readData("solar") || "{}"); rec = { best: d.best || 0, played: d.played || 0 } } catch (e) {}
    }

    AppHeader {
        id: hd; title: root.t("Solar System")
        note: ss.screen === "quiz" ? root.t("Q %1/10 · SCORE %2", ss.qi + 1, ss.score)
            : ss.screen === "detail" && ss.cur ? ss.cur.n.toUpperCase()
            : ss.screen === "qend" ? root.t("BEST %1/10", ss.rec.best) : root.t("8 PLANETS")
    }

    // ---- menu ----
    Column {
        visible: ss.screen === "menu"; anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
        Btn { width: 800; height: 120; size: 40; label: root.t("Orbit map"); onClicked: ss.screen = "orbits" }
        Btn { width: 800; height: 120; size: 40; label: root.t("Sun & planets"); onClicked: ss.setFilter("sun") }
        Btn { width: 800; height: 120; size: 40; label: root.t("Dwarf planets"); onClicked: ss.setFilter("dwarf") }
        Btn { width: 800; height: 120; size: 40; label: root.t("Moons"); onClicked: ss.setFilter("moon") }
        Btn { width: 800; height: 120; size: 40; label: root.t("Size comparison"); onClicked: ss.screen = "scale" }
        Btn { width: 800; height: 120; size: 40; label: root.t("Quiz · 10 questions"); filled: true; onClicked: ss.startQuiz() }
        Item { width: 1; height: 16 }
        Caps { width: 800; horizontalAlignment: Text.AlignHCenter; text: root.t("YOUR QUIZ RECORD"); color: "#777" }
        Serif { width: 800; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(36)
                text: root.t("Best score: %1 / 10 · played %2", ss.rec.best, ss.rec.played) }
    }

    // ---- orbit map: log-scale distances ----
    Item {
        visible: ss.screen === "orbits"; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 1300
        Item {
            id: map; x: 0; y: 0; width: 858; height: 858
            Repeater {
                model: S.planets()
                Rectangle {
                    readonly property real rr: S.orbitR(modelData.au)
                    x: ss.cx - rr; y: ss.cy - rr; width: rr * 2; height: rr * 2; radius: rr
                    color: "transparent"; border.width: 2; border.color: "#999"
                }
            }
            Rectangle { x: ss.cx - 24; y: ss.cy - 24; width: 48; height: 48; radius: 24; color: root.amber }
            Repeater {
                model: S.planets()
                Item {
                    readonly property real px: ss.dotX(index)
                    readonly property real py: ss.dotY(index)
                    x: px - 40; y: py - 40; width: 80; height: 80
                    Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13
                                color: modelData.n === "Earth" ? root.blue : modelData.n === "Mars" ? root.accent : "black" }
                    Serif { anchors.left: parent.horizontalCenter; anchors.leftMargin: 18; anchors.top: parent.verticalCenter; anchors.topMargin: -8
                            font.pixelSize: root.fs(26); font.weight: Font.DemiBold; text: modelData.n }
                    MouseArea { anchors.fill: parent; onClicked: ss.openBody(modelData.n) }
                }
            }
        }
        Serif { x: 29; y: 880; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#333"
                text: root.t("Distances use a log scale, so the rings are not evenly spaced. Each ring is a planet's average distance from the Sun. Blue is Earth. Tap a planet for its details. Planets are spread around the ring for clarity; their real positions change constantly.") }
        Btn { x: 329; y: 1200; width: 200; height: 96; label: root.t("‹ Menu"); onClicked: ss.screen = "menu" }
    }

    // ---- browse lists ----
    Item {
        visible: ss.screen === "browse"; anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1300
        Row { id: fr; x: 29; spacing: 14
            Btn { width: 262; height: 84; size: 30; label: root.t("Sun & planets"); filled: ss.filt === "sun"; onClicked: ss.setFilter("sun") }
            Btn { width: 262; height: 84; size: 30; label: root.t("Dwarfs"); filled: ss.filt === "dwarf"; onClicked: ss.setFilter("dwarf") }
            Btn { width: 262; height: 84; size: 30; label: root.t("Moons"); filled: ss.filt === "moon"; onClicked: ss.setFilter("moon") } }
        Repeater {
            model: ss.pageItems
            Item {
                x: 0; y: fr.height + 30 + index * 92; width: 858; height: 92
                Serif { x: 29; anchors.verticalCenter: parent.verticalCenter; width: 420; elide: Text.ElideRight; font.pixelSize: root.fs(40); text: modelData.n }
                Serif { anchors.right: parent.right; anchors.rightMargin: 29; anchors.verticalCenter: parent.verticalCenter; width: 380
                        horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; font.pixelSize: root.fs(28); color: "#555"
                        text: (modelData.par ? root.t("Moon of %1", modelData.par) + " · " : "") + S.kmText(modelData.dia) }
                Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: ss.openFrom(index) }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: ss.pageNo === 0; onClicked: ss.pageNo = Math.max(0, ss.pageNo - 1) }
            Btn { width: 200; label: root.t("Menu"); onClicked: ss.screen = "menu" }
            Btn { width: 250; label: root.t("Next ›"); dim: ss.pageNo >= ss.pages - 1; onClicked: ss.pageNo = Math.min(ss.pages - 1, ss.pageNo + 1) }
        }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 170
                font.pixelSize: root.fs(28); color: "#555"; text: root.t("Page %1 of %2", ss.pageNo + 1, ss.pages) }
    }

    // ---- detail ----
    Item {
        visible: ss.screen === "detail" && ss.cur !== null; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 1300
        Serif { id: nm; x: 29; width: 800; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; text: ss.cur ? ss.cur.n : "" }
        Column {
            anchors.top: nm.bottom; anchors.topMargin: 20; width: 858
            Repeater {
                model: ss.facts
                Item {
                    width: 858; height: modelData[0] === "Did you know" ? 150 : 96
                    Caps { x: 29; width: 240; anchors.verticalCenter: parent.verticalCenter; text: root.t(modelData[0]).toUpperCase(); color: "#555"; font.pixelSize: root.fs(18) }
                    // t: "Type"
                    // t: "From the Sun"
                    // t: "Diameter"
                    // t: "Orbit length"
                    // t: "Known moons"
                    // t: "Temperature"
                    // t: "Did you know"
                    Serif { x: 290; width: 540; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); text: modelData[1] }
                    Rectangle { x: 29; y: parent.height - 2; width: 800; height: 2; color: "#ddd" }
                }
            }
        }
        Caps { x: 29; y: 900; text: root.t("SIZE, LOG SCALE (EARTH IN BLUE)"); color: "#555"; font.pixelSize: root.fs(18) }
        Rectangle { x: 29; y: 940; width: ss.cur ? S.logWidth(ss.cur.dia, 800) : 0; height: 56; color: "black" }
        Rectangle { x: 29 + (ss.cur ? S.logWidth(S.EARTH, 800) : 0) - 3; y: 926; width: 6; height: 84; color: root.blue }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: ss.idx === 0; onClicked: ss.move(-1) }
            Btn { width: 200; label: root.t("Back"); onClicked: ss.screen = "browse" }
            Btn { width: 250; label: root.t("Next ›"); dim: ss.idx >= ss.list.length - 1; onClicked: ss.move(1) }
        }
    }

    // ---- size comparison (log bars) ----
    Item {
        visible: ss.screen === "scale"; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: 1300
        Caps { x: 29; text: root.t("DIAMETER · LOG SCALE"); color: "#777" }
        Repeater {
            model: ss.scaleList
            Item {
                x: 0; y: 60 + index * 92; width: 858; height: 92
                Serif { x: 29; width: 190; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(34); elide: Text.ElideRight; text: modelData.n }
                Rectangle { x: 230; anchors.verticalCenter: parent.verticalCenter; height: 44
                            width: S.logWidth(modelData.dia, 400)
                            color: modelData.n === "Earth" ? root.blue : modelData.k === "star" ? root.amber : "black" }
                Serif { anchors.right: parent.right; anchors.rightMargin: 29; anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: root.fs(26); color: "#555"; text: S.earthRatio(modelData.dia) }
            }
        }
        Serif { x: 29; y: 1010; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#333"
                text: root.t("The Sun is about 109 Earths across, yet Jupiter is about 11. Mars is about half of Earth. Bars use a log scale, so a wide difference in size still shows as a short gap.") }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 300; label: root.t("‹ Menu"); onClicked: ss.screen = "menu" }
    }

    // ---- quiz ----
    Item {
        visible: ss.screen === "quiz" && ss.q !== null; anchors.top: hd.bottom; anchors.topMargin: 30; width: 858; height: 1300
        Serif { id: qtx; x: 29; width: 800; wrapMode: Text.WordWrap; font.pixelSize: root.fs(50); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 60
                height: 150; text: ss.q ? ss.q.q : "" }
        Repeater {
            model: ss.q ? ss.q.opts : []
            Rectangle {
                x: 29; y: qtx.height + qtx.y + 40 + index * 124; width: 800; height: 104; radius: 14; border.width: 3
                color: ss.picked < 0 ? "white" : index === ss.q.ans ? "#d6eedc" : index === ss.picked ? "#f7d0d2" : "white"
                border.color: ss.picked >= 0 && index === ss.q.ans ? root.green : "black"
                Serif { anchors.fill: parent; anchors.margins: 12; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); text: modelData }
                MouseArea { anchors.fill: parent; onClicked: ss.pick(index) }
            }
        }
        Serif { x: 29; width: 800; anchors.top: qtx.bottom; anchors.topMargin: 560; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32)
                color: ss.picked < 0 ? "#555" : ss.picked === ss.q.ans ? root.green : root.accent
                text: ss.picked < 0 ? root.t("Tap the answer") : ss.picked === ss.q.ans ? root.t("Correct!") : root.t("Not quite: %1", ss.q.opts[ss.q.ans]) }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 500; height: 110
              size: 36; filled: ss.picked >= 0; dim: ss.picked < 0
              label: ss.qi >= ss.qs.length - 1 ? root.t("See score") : root.t("Next question ›"); onClicked: if (ss.picked >= 0) ss.next() }
    }

    // ---- quiz end ----
    Item {
        visible: ss.screen === "qend"; anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; height: 1200
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(140); font.weight: Font.DemiBold
                color: ss.score >= 8 ? root.green : ss.score >= 5 ? "black" : root.accent; text: ss.score + " / 10" }
        Serif { y: 200; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(40)
                text: (ss.score >= 8 ? root.t("Stellar!") : ss.score >= 5 ? root.t("Well done") : root.t("Keep exploring")) + "\n" + root.t("Best so far: %1 / 10", ss.rec.best) }
        Column { y: 420; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
            Btn { width: 600; height: 120; size: 38; filled: true; label: root.t("Play again"); onClicked: ss.startQuiz() }
            Btn { width: 600; height: 120; size: 38; label: root.t("Menu"); onClicked: ss.screen = "menu" } }
    }
}
