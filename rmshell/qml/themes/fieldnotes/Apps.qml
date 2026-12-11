import QtQuick
Item {
    id: page
    anchors.fill: parent
    readonly property color paper: "#fbf6e6"
    readonly property color ink: "#26357a"
    readonly property color red: "#d0453b"
    readonly property color rule: "#b6d2ea"
    readonly property var tabColors: ["#e86a5c", "#f0b94a", "#6fae7c", "#5b9bd5", "#a98bd0", "#e58fb0", "#7fc4c4"]
    readonly property int bodyH: 1340
    property int pg: 0
    property int tab: root.appsTab
    onTabChanged: pg = 0
    FontLoader { id: hand; source: "fonts/PatrickHand-Regular.ttf" }

    // rows: headings and pairs of apps, split into pages by height
    readonly property var pages: {
        var secs = root.appTabs[root.appsTab][1]
        var out = [], cur = [], h = 0
        function push(row, rh) { if (h + rh > page.bodyH) { out.push(cur); cur = []; h = 0 } cur.push(row); h += rh }
        for (var i = 0; i < secs.length; i++) {
            var apps = secs[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (!apps.length) continue
            if (h + 92 + 76 > page.bodyH) { out.push(cur); cur = []; h = 0 }
            push({ head: secs[i][0] }, 92)
            for (var j = 0; j < apps.length; j += 2) push({ a: apps.slice(j, j + 2) }, 76)
        }
        if (cur.length) out.push(cur)
        if (!out.length) out.push([])
        return out
    }
    readonly property int pgc: Math.min(pg, pages.length - 1)

    Rectangle { anchors.fill: parent; color: page.paper }
    Repeater { model: 30; Rectangle { x: 0; y: 58 + index * 56; width: 954; height: 2; color: page.rule } }
    Rectangle { x: 108; y: 0; width: 3; height: 1696; color: page.red; opacity: 0.8 }
    Rectangle { x: 114; y: 0; width: 2; height: 1696; color: page.red; opacity: 0.35 }
    Repeater { model: [260, 848, 1436]
        Rectangle { x: 28; y: modelData; width: 40; height: 40; radius: 20; color: "#d9d2bd"; border.width: 2; border.color: "#c2b99c" } }

    Text { x: 140; y: 40; text: root.appsTab === 0 ? root.t("Index") : root.t(root.appTabs[root.appsTab][0]); font.family: hand.name; font.pixelSize: root.fs(84); color: page.ink }
    Image { x: 140; y: 134; width: 300; height: 16; sourceSize: Qt.size(300, 16); source: "underline.svg" }
    Image { x: 470; y: 56; width: 56; height: 56; sourceSize: Qt.size(56, 56); source: "star.svg"; rotation: -10 }

    Column {
        x: 140; y: 176
        Repeater {
            model: page.pages[page.pgc]
            Item {
                width: 660; height: modelData.head !== undefined ? 92 : 76
                Item { visible: modelData.head !== undefined; anchors.fill: parent
                    Text { x: 0; y: 18; text: root.t(modelData.head || ""); font.family: hand.name; font.pixelSize: root.fs(48); color: page.red }
                    Image { x: 0; y: 74; width: Math.max(120, Math.min(560, root.t(modelData.head || "").length * 24 + 20)); height: 12
                            sourceSize: Qt.size(width, 12); source: "underline.svg" } }
                Row { visible: modelData.a !== undefined; spacing: 10
                    Repeater { model: modelData.a || []
                        Item { width: 325; height: 76
                            Text { x: 0; anchors.verticalCenter: parent.verticalCenter; text: "–"; font.family: hand.name; font.pixelSize: root.fs(40); color: page.red }
                            Text { x: 28; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 30; elide: Text.ElideRight
                                   text: root.t(modelData[0]); font.family: hand.name; font.pixelSize: root.fs(40); color: page.ink }
                            MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                        } } }
            }
        }
    }

    // divider tabs on the right edge
    Repeater {
        model: root.appTabs
        Item {
            x: 954 - 134 - (root.appsTab === index ? 14 : 0); y: 170 + index * 150; width: 170; height: 140
            Rectangle { anchors.fill: parent; radius: 16; color: page.tabColors[index % page.tabColors.length]; border.width: 3; border.color: page.ink }
            Text { anchors.verticalCenter: parent.verticalCenter; x: 24; width: 102; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                   text: root.t(modelData[0]); font.family: hand.name; font.pixelSize: root.fs(34); color: page.ink }
            Rectangle { visible: root.appsTab === index; x: 8; y: parent.height / 2 - 6; width: 12; height: 12; radius: 6; color: page.ink }
            MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
        }
    }

    // bottom bar: home, prev, next
    Rectangle { x: 140; y: 1536; width: 190; height: 84; radius: 10; color: "#fffdf5"; border.width: 3; border.color: page.ink
        Text { anchors.centerIn: parent; text: "← " + root.t("home"); font.family: hand.name; font.pixelSize: root.fs(44); color: page.ink }
        MouseArea { anchors.fill: parent; onClicked: root.go("home") } }
    Row { x: 480; y: 1536; spacing: 16; visible: page.pages.length > 1
        Rectangle { width: 130; height: 84; radius: 10; color: page.pgc > 0 ? "#fffdf5" : "transparent"; border.width: 3; border.color: page.pgc > 0 ? page.ink : "#c9c3ad"
            Text { anchors.centerIn: parent; text: "‹ " + root.t("prev"); font.family: hand.name; font.pixelSize: root.fs(40); color: page.pgc > 0 ? page.ink : "#c9c3ad" }
            MouseArea { anchors.fill: parent; enabled: page.pgc > 0; onClicked: page.pg = page.pgc - 1 } }
        Text { width: 70; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: (page.pgc + 1) + "/" + page.pages.length
               font.family: hand.name; font.pixelSize: root.fs(36); color: page.red }
        Rectangle { width: 130; height: 84; radius: 10; color: page.pgc < page.pages.length - 1 ? "#fffdf5" : "transparent"; border.width: 3; border.color: page.pgc < page.pages.length - 1 ? page.ink : "#c9c3ad"
            Text { anchors.centerIn: parent; text: root.t("next") + " ›"; font.family: hand.name; font.pixelSize: root.fs(40); color: page.pgc < page.pages.length - 1 ? page.ink : "#c9c3ad" }
            MouseArea { anchors.fill: parent; enabled: page.pgc < page.pages.length - 1; onClicked: page.pg = page.pgc + 1 } }
    }
}
