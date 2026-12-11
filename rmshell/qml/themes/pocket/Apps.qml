import QtQuick
import "Icons.js" as IC
Item {
    id: pg
    anchors.fill: parent
    property int pageIdx: 0
    property bool dd: false
    readonly property int perPage: 1090
    readonly property var secs: root.appTabs[root.appsTab][1]
        .map(function (s) { return [s[0], s[1].filter(function (a) { return !root.appHidden(a[1]) })] })
        .filter(function (s) { return s[1].length > 0 })
    // rows: {h: "Section"} or {a: [apps...]}; filled greedily page by page
    readonly property var pages: {
        var out = [], cur = [], used = 0
        function push(r, hgt) { if (used + hgt > perPage && cur.length) { out.push(cur); cur = []; used = 0 } cur.push(r); used += hgt }
        for (var i = 0; i < secs.length; i++) {
            var s = secs[i], first = true
            for (var j = 0; j < s[1].length; j += 4) {
                if (first || used + 171 > perPage) {
                    // header (or continuation header) must fit together with one row
                    if (used + 62 + 171 > perPage && cur.length) { out.push(cur); cur = []; used = 0 }
                    cur.push({ h: s[0], cont: !first }); used += 62
                    first = false
                }
                push({ a: s[1].slice(j, j + 4) }, 171)
            }
        }
        if (cur.length || !out.length) out.push(cur)
        return out
    }
    readonly property int nPages: pages.length
    onNPagesChanged: if (pageIdx >= nPages) pageIdx = 0
    Connections { target: root; function onAppsTabChanged() { pg.pageIdx = 0; pg.dd = false } }

    Chrome {
        id: ch
        title: root.t(root.appTabs[root.appsTab][0])
        current: "apps"
        caretOpen: pg.dd
        onTitleTapped: pg.dd = !pg.dd

        Column {
            x: 18; y: 86; width: 838
            Repeater {
                model: pg.pages[Math.min(pg.pageIdx, pg.nPages - 1)]
                Item {
                    width: 838; height: modelData.h !== undefined ? 62 : 171
                    // section header
                    Item { visible: modelData.h !== undefined; anchors.fill: parent
                        Rectangle { y: 10; width: parent.width; height: 40; color: ch.ink
                            Text { x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28; elide: Text.ElideRight
                                   text: (root.t(modelData.h || "") + (modelData.cont ? " " + root.t("(cont.)") : "")).toUpperCase(); font.family: ch.pixB; font.pixelSize: root.fs(22); color: ch.bg } } }
                    Row { visible: modelData.a !== undefined
                        Repeater { model: modelData.a || []
                            Item { width: 838 / 4; height: 171
                                PixelIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 6; cell: 6; key: IC.pick(modelData[0], modelData[1]); ink: ch.ink }
                                Text { x: 4; y: 106; width: parent.width - 8; height: 56; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                       text: root.t(modelData[0]); font.family: ch.pixB; font.pixelSize: root.fs(18); lineHeight: 0.95; color: ch.ink }
                                MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                            } } }
                }
            }
        }

        // pager
        Item { x: 18; y: 1190; width: 838; height: 64
            Rectangle { width: 190; height: 64; color: pg.pageIdx > 0 ? ch.ink : ch.bg; border.width: 3; border.color: pg.pageIdx > 0 ? ch.ink : ch.dim
                Text { anchors.centerIn: parent; text: root.t("< PREV"); font.family: ch.pixB; font.pixelSize: root.fs(24); color: pg.pageIdx > 0 ? ch.bg : ch.dim }
                MouseArea { anchors.fill: parent; onClicked: if (pg.pageIdx > 0) { root.touch(); pg.pageIdx-- } } }
            Text { anchors.centerIn: parent; text: root.t("PAGE %1/%2", pg.pageIdx + 1, pg.nPages); font.family: ch.pixB; font.pixelSize: root.fs(22); color: ch.ink }
            Rectangle { anchors.right: parent.right; width: 190; height: 64; color: pg.pageIdx < pg.nPages - 1 ? ch.ink : ch.bg; border.width: 3; border.color: pg.pageIdx < pg.nPages - 1 ? ch.ink : ch.dim
                Text { anchors.centerIn: parent; text: root.t("NEXT >"); font.family: ch.pixB; font.pixelSize: root.fs(24); color: pg.pageIdx < pg.nPages - 1 ? ch.bg : ch.dim }
                MouseArea { anchors.fill: parent; onClicked: if (pg.pageIdx < pg.nPages - 1) { root.touch(); pg.pageIdx++ } } }
        }

        // category dropdown
        Rectangle { visible: pg.dd; x: 10; y: 76; z: 10; width: 360; height: root.appTabs.length * 72 + 8; color: ch.bg; border.width: 4; border.color: ch.ink
            Column { x: 4; y: 4
                Repeater { model: root.appTabs
                    Rectangle { width: 344; height: 72; color: root.appsTab === index ? ch.ink : ch.bg
                        Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: (root.appsTab === index ? "> " : "  ") + root.t(modelData[0]).toUpperCase(); font.family: ch.pixB; font.pixelSize: root.fs(26); color: root.appsTab === index ? ch.bg : ch.ink }
                        MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.appsTab = index; pg.dd = false } } } } }
        }
    }
}
