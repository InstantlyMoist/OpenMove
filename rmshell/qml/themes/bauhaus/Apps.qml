import QtQuick
Item {
    id: page
    anchors.fill: parent
    clip: true
    readonly property color paper: "#f3eee1"
    readonly property color red: "#d8261f"
    readonly property color yellow: "#f5c400"
    readonly property color blue: "#1f4fa8"
    readonly property color ink: "#111111"
    readonly property var cols: [red, yellow, blue, ink, red, yellow]
    readonly property var colText: ["white", ink, "white", "white", "white", ink]
    property string hf: head.name
    property int pg: 0
    FontLoader { id: head; source: "fonts/ArchivoBlack-Regular.ttf" }
    Rectangle { anchors.fill: parent; color: page.paper }

    // lines of the current tab: headers and 2-column rows, packed into pages
    readonly property var pages: {
        var secs = root.appTabs[root.appsTab][1], lines = [], si = 0
        for (var i = 0; i < secs.length; i++) {
            var apps = secs[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (!apps.length) continue
            lines.push({ h: true, t: root.t(secs[i][0]), si: si++ })
            for (var j = 0; j < apps.length; j += 2) lines.push({ h: false, a: apps[j], b: apps[j + 1] || null, si: si - 1 })
        }
        var out = [], cur = [], y = 0, budget = 1070
        for (var k = 0; k < lines.length; k++) {
            var L = lines[k], hh = L.h ? 96 : 76
            if (y + hh > budget || (L.h && y + hh + 76 > budget)) { out.push(cur); cur = []; y = 0
                if (!L.h) { var sh = null
                    for (var m = k - 1; m >= 0; m--) if (lines[m].h) { sh = lines[m]; break }
                    if (sh) { cur.push({ h: true, t: sh.t + " " + root.t("(cont.)"), si: L.si }); y += 96 } } }
            cur.push(L); y += hh
        }
        if (cur.length) out.push(cur)
        return out
    }
    readonly property int npages: Math.max(1, pages.length)
    readonly property int cp: Math.min(pg, npages - 1)
    Connections { target: root; function onAppsTabChanged() { page.pg = 0 } }

    // ── tabs: coloured blocks ──
    Row {
        id: tabs; y: 0
        Repeater {
            model: root.appTabs
            Rectangle {
                width: 954 / root.appTabs.length; height: 120
                readonly property bool on: root.appsTab === index
                color: on ? page.cols[index % 6] : page.paper
                Rectangle { anchors.fill: parent; color: "transparent"; border.width: 4; border.color: page.ink }
                Rectangle { visible: !parent.on; x: 14; y: 14; width: 22; height: 22; radius: index % 2 ? 0 : 11; color: page.cols[index % 6] }
                Text { x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; text: "0" + (index + 1); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Black
                       color: parent.on ? page.colText[index % 6] : page.ink; visible: true }
                Text { x: 14; y: 14; visible: parent.on; text: ""; font.pixelSize: root.fs(1) }
                Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                       width: parent.width - 60; horizontalAlignment: Text.AlignRight
                       text: root.t(modelData[0]).toUpperCase(); font.family: page.hf; font.pixelSize: root.fs(21); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 15
                       color: parent.on ? page.colText[index % 6] : page.ink }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
            }
        }
    }

    // ── poster title ──
    Rectangle { x: 640; y: 160; width: 260; height: 260; radius: 130; color: page.cols[root.appsTab % 6]; opacity: 1 }
    Shape { kind: "tri"; fill: page.ink; x: 40; y: 150; width: 90; height: 90; visible: false }
    Text { x: 36; y: 128; text: root.t(root.appTabs[root.appsTab][0]).toUpperCase(); font.family: page.hf; font.pixelSize: root.fs(132)
           width: 880; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 60; color: page.ink }
    Text { x: 40; y: 292; text: root.t("PAGE %1 / %2", page.cp + 1, page.npages); font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Black; font.letterSpacing: 4; color: page.ink }
    Rectangle { x: 0; y: 350; width: parent.width; height: 12; color: page.ink }

    // ── the list ──
    Column {
        x: 40; y: 384
        Repeater {
            model: page.pages[page.cp] || []
            Item {
                width: 874; height: modelData.h ? 96 : 76
                // section header
                Item {
                    visible: modelData.h; anchors.fill: parent
                    Rectangle { x: 0; y: 28; width: 50; height: 50; color: page.cols[(modelData.si + root.appsTab) % 4]; radius: modelData.si % 3 === 0 ? 25 : 0 }
                    Shape { kind: "tri2"; fill: page.cols[(modelData.si + root.appsTab) % 4]; x: 0; y: 28; width: 50; height: 50; visible: modelData.si % 3 === 2 }
                    Rectangle { visible: modelData.si % 3 === 1; x: 0; y: 28; width: 50; height: 50; color: page.paper }
                    Shape { kind: "quarter"; fill: page.cols[(modelData.si + root.appsTab) % 4]; x: 0; y: 28; width: 50; height: 50; visible: modelData.si % 3 === 1 }
                    Text { x: 70; y: 24; text: modelData.h ? modelData.t.toUpperCase() : ""; font.family: page.hf; font.pixelSize: root.fs(36); color: page.ink }
                    Rectangle { x: 0; y: 88; width: parent.width; height: 6; color: page.ink }
                }
                // two apps per row
                Row {
                    visible: !modelData.h; spacing: 30
                    Repeater {
                        model: modelData.h ? [] : [modelData.a, modelData.b]
                        Item {
                            width: 422; height: 76
                            visible: modelData !== null
                            Rectangle { width: parent.width; height: 2; color: page.ink }
                            Rectangle { x: 0; y: 26; width: 24; height: 24; color: page.cols[(index + 1) % 4 === 3 ? 0 : (index === 0 ? 2 : 0)] ; visible: false }
                            Text { x: 4; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 8
                                   text: modelData ? root.t(modelData[0]).toUpperCase() : ""; font.family: page.hf; font.pixelSize: root.fs(27)
                                   fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; elide: Text.ElideRight; color: page.ink }
                            MouseArea { anchors.fill: parent; enabled: modelData !== null
                                        onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                        }
                    }
                }
            }
        }
    }

    // ── poster footer: shapes ──
    Rectangle { x: 40; y: 1480; width: 874; height: 8; color: page.ink }
    Rectangle { x: 40; y: 1500; width: 56; height: 56; radius: 28; color: page.red }
    Shape { kind: "quarter"; fill: page.yellow; x: 116; y: 1500; width: 56; height: 56 }
    Shape { kind: "tri2"; fill: page.blue; x: 192; y: 1500; width: 56; height: 56 }
    Rectangle { x: 268; y: 1500; width: 56; height: 56; color: page.ink }
    Rectangle { x: 344; y: 1500; width: 570; height: 56; color: page.cols[root.appsTab % 6] }
    // ── bottom bar: home, prev, next ──
    Rectangle { x: 0; y: 1560; width: parent.width; height: 12; color: page.ink }
    Rectangle { x: 0; y: 1572; width: 330; height: 124; color: page.red
        Text { anchors.centerIn: parent; text: "< " + root.t("HOME"); font.family: page.hf; font.pixelSize: root.fs(40); color: "white" }
        MouseArea { anchors.fill: parent; onClicked: root.go("home") } }
    Rectangle { x: 330; y: 1572; width: 312; height: 124; color: page.cp > 0 ? page.yellow : page.paper
        Text { anchors.centerIn: parent; text: root.t("< PREV"); font.family: page.hf; font.pixelSize: root.fs(36); color: page.cp > 0 ? page.ink : "#bbb" }
        MouseArea { anchors.fill: parent; enabled: page.cp > 0; onClicked: page.pg = page.cp - 1 } }
    Rectangle { x: 642; y: 1572; width: 312; height: 124; color: page.cp < page.npages - 1 ? page.blue : page.paper
        Text { anchors.centerIn: parent; text: root.t("NEXT >"); font.family: page.hf; font.pixelSize: root.fs(36); color: page.cp < page.npages - 1 ? "white" : "#bbb" }
        MouseArea { anchors.fill: parent; enabled: page.cp < page.npages - 1; onClicked: page.pg = page.cp + 1 } }
}
