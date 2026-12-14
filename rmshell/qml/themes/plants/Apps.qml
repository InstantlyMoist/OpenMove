import QtQuick
// Plants: the Apps page. Tabs are tags under a leafy vine, apps are listed in two columns, pages are paged (no scrolling).
Item {
    id: page
    anchors.fill: parent
    readonly property color sky: "#f6f1de"
    readonly property color card: "#e2edd6"
    readonly property color edge: "#2f7a48"
    readonly property color cream: "#1f4d31"      // main ink: deep green
    readonly property color amber: "#c4623a"      // terracotta fill
    readonly property color mist: "#4d6a52"
    readonly property color off: "#9db39a"
    readonly property var dots: ["#c4623a", "#2f7a48", "#d9779a", "#86bd7c", "#efc54a", "#a84e2c"]
    readonly property int bodyH: 1120
    property int pg: 0
    property int tab: root.appsTab
    onTabChanged: pg = 0
    FontLoader { id: aw; source: "fonts/Gloock-Regular.ttf" }

    // rows: headings and pairs of apps, split into pages by height
    readonly property var pages: {
        var secs = root.appTabs[root.appsTab][1]
        var out = [], cur = [], h = 0
        var curHead = null
        function push(row, rh) {
            if (h + rh > page.bodyH) { out.push(cur); cur = []; h = 0; if (row.head === undefined && curHead) { cur.push(curHead); h += 84 } }   // a section carried over to the next page gets its heading again
            if (row.head !== undefined) curHead = row
            cur.push(row); h += rh
        }
        for (var i = 0; i < secs.length; i++) {
            var apps = secs[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (!apps.length) continue
            if (h + 84 + 78 > page.bodyH) { out.push(cur); cur = []; h = 0 }
            push({ head: secs[i][0], sec: i }, 84)
            for (var j = 0; j < apps.length; j += 2) push({ a: apps.slice(j, j + 2), sec: i }, 78)
        }
        if (cur.length) out.push(cur)
        if (!out.length) out.push([])
        return out
    }
    readonly property int pgc: Math.min(pg, pages.length - 1)

    Rectangle { anchors.fill: parent; color: page.sky }
    Image { x: 0; y: 0; width: 954; height: 80; source: "garland.svg"; sourceSize: Qt.size(1908, 160) }

    Text { x: 40; y: 70; text: root.appsTab === 0 ? root.t("All apps") : root.t(root.appTabs[root.appsTab][0]); font.family: aw.name; font.pixelSize: root.fs(64); color: page.cream }
    Image { x: 770; y: 70; width: 150; height: 107; source: "potmore.svg"; sourceSize: Qt.size(300, 214) }

    // tabs: orbit chips
    Flow {
        id: tabRow
        x: 40; y: 186; width: 874; spacing: 12
        Repeater {
            model: root.appTabs
            Rectangle {
                height: 68; width: tl.implicitWidth + 44; radius: 34
                color: root.appsTab === index ? page.amber : "transparent"; border.width: 3; border.color: root.appsTab === index ? page.amber : page.edge
                Text { id: tl; anchors.centerIn: parent; text: root.t(modelData[0]); font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                       color: root.appsTab === index ? "white" : page.cream }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
            }
        }
    }

    Rectangle { id: body; x: 28; y: tabRow.y + tabRow.height + 16; width: 898; height: page.bodyH + 20; radius: 22; color: page.card; border.width: 3; border.color: page.edge }
    Column {
        x: 56; y: body.y + 12
        Repeater {
            model: page.pages[page.pgc]
            Item {
                id: rowItem
                readonly property int sec: modelData.sec
                width: 842; height: modelData.head !== undefined ? 84 : 78
                Item { visible: modelData.head !== undefined; anchors.fill: parent
                    Rectangle { x: 0; y: 44; width: 14; height: 14; radius: 7; color: page.dots[modelData.sec % 6] }
                    Text { x: 28; y: 28; text: root.caps(root.t(modelData.head || "")); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; font.letterSpacing: 4; color: page.dots[modelData.sec % 6] }
                    Rectangle { x: 0; y: 80; width: parent.width; height: 2; color: page.edge } }
                Row { visible: modelData.a !== undefined; spacing: 0
                    Repeater { model: modelData.a || []
                        Item { width: 421; height: 78
                            Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 11; color: page.dots[(rowItem.sec + 2 * index + 3) % 6] }
                            Text { x: 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 52; elide: Text.ElideRight
                                   text: root.t(modelData[0]); font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; color: page.cream }
                            MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                        } } }
            }
        }
    }

    // bottom bar: home, prev, next
    Rectangle { x: 40; y: 1560; width: 230; height: 88; radius: 44; color: page.amber
        Text { anchors.centerIn: parent; text: "‹ " + root.t("Home"); font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Bold; color: "white" }
        MouseArea { anchors.fill: parent; onClicked: root.go("home") } }
    Row { x: 464; y: 1560; spacing: 14; visible: page.pages.length > 1
        Rectangle { width: 140; height: 88; radius: 44; color: "transparent"; border.width: 3; border.color: page.pgc > 0 ? page.cream : page.off
            Text { anchors.centerIn: parent; text: "‹ " + root.t("Prev"); font.family: root.sans; font.pixelSize: root.fs(28); color: page.pgc > 0 ? page.cream : page.off }
            MouseArea { anchors.fill: parent; enabled: page.pgc > 0; onClicked: page.pg = page.pgc - 1 } }
        Text { width: 76; height: 88; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: (page.pgc + 1) + "/" + page.pages.length
               font.family: aw.name; font.pixelSize: root.fs(28); color: page.amber }
        Rectangle { width: 140; height: 88; radius: 44; color: "transparent"; border.width: 3; border.color: page.pgc < page.pages.length - 1 ? page.cream : page.off
            Text { anchors.centerIn: parent; text: root.t("Next") + " ›"; font.family: root.sans; font.pixelSize: root.fs(28); color: page.pgc < page.pages.length - 1 ? page.cream : page.off }
            MouseArea { anchors.fill: parent; enabled: page.pgc < page.pages.length - 1; onClicked: page.pg = page.pgc + 1 } }
    }
}
