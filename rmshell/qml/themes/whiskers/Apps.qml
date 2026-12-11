import QtQuick
Item {
    id: page
    anchors.fill: parent
    readonly property color cream: "#fbf1dc"
    readonly property color orange: "#e8892b"
    readonly property color amber: "#f6c27a"
    readonly property color ink: "#4a3322"
    readonly property color kraft: "#d9a468"
    FontLoader { id: fred; source: "fonts/Fredoka.ttf" }
    readonly property string fam: fred.name
    property int pg: 0

    // sections for the current tab, split into box segments that fit a page
    readonly property var pages: {
        var secs = root.appTabs[root.appsTab][1].map(function (s) { return [s[0], s[1].filter(function (a) { return !root.appHidden(a[1]) })] })
                                                 .filter(function (s) { return s[1].length > 0 })
        var H = 1330, headH = 84, rowH = 76, pad = 26, gap = 22
        var out = [[]], used = 0
        secs.forEach(function (s) {
            var rem = s[1].slice(), cont = false
            while (rem.length) {
                var avail = H - used - headH - pad
                var rows = Math.floor(avail / rowH)
                if (rows < 1) { out.push([]); used = 0; continue }
                var take = rem.splice(0, rows * 3)
                out[out.length - 1].push({ title: root.t(s[0]) + (cont ? " " + root.t("(more)") : ""), apps: take })
                used += headH + pad + Math.ceil(take.length / 3) * rowH + gap
                cont = true
            }
        })
        return out
    }
    readonly property int pageCount: pages.length
    onPagesChanged: if (pg >= pageCount) pg = 0
    Connections { target: root; function onAppsTabChanged() { page.pg = 0 } }

    Rectangle { anchors.fill: parent; color: page.cream }

    // ── tabs as cat-ear buttons
    Row {
        id: tabs
        x: 40; y: 40; spacing: 10
        Repeater {
            model: root.appTabs
            Item {
                width: (874 - 10 * (root.appTabs.length - 1)) / root.appTabs.length; height: 112
                readonly property bool sel: root.appsTab === index
                readonly property color tc: sel ? page.orange : "#fff8ea"
                Image { x: 8; y: 0; width: 44; height: 44; source: sel ? "ear_o.svg" : "ear_c.svg"; sourceSize.width: 88 }
                Image { x: parent.width - 52; y: 0; width: 44; height: 44; mirror: true; source: sel ? "ear_o.svg" : "ear_c.svg"; sourceSize.width: 88 }
                Rectangle { y: 30; width: parent.width; height: 82; radius: 24; color: tc; border.width: 4; border.color: page.ink }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 30; height: 82; verticalAlignment: Text.AlignVCenter
                       width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                       text: root.t(modelData[0]); font.family: page.fam; font.pixelSize: root.fs(28); font.variableAxes: ({"wght": sel ? 700 : 500}); color: sel ? page.cream : page.ink }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
            }
        }
    }

    // ── cardboard boxes
    Column {
        x: 40; y: 182; spacing: 22
        Repeater {
            model: page.pages[Math.min(page.pg, page.pages.length - 1)]
            Item {
                width: 874; height: 84 + 26 + Math.ceil(modelData.apps.length / 3) * 76
                Rectangle { anchors.fill: parent; radius: 22; color: page.kraft; border.width: 5; border.color: page.ink }
                Rectangle { x: 5; y: 5; width: parent.width - 10; height: 74; radius: 18; color: page.amber }
                Rectangle { x: 5; y: 60; width: parent.width - 10; height: 5; color: page.ink; opacity: 0.0 }
                Rectangle { x: 5; y: 79; width: parent.width - 10; height: 5; color: page.ink }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 5; width: 150; height: 40; radius: 6; color: page.kraft; border.width: 3; border.color: page.ink; opacity: 0.0 }
                Image { x: 24; y: 14; width: 54; height: 54; source: "face.svg"; sourceSize.width: 108 }
                Text { x: 94; y: 5; height: 74; verticalAlignment: Text.AlignVCenter; text: modelData.title
                       font.family: page.fam; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink }
                Image { anchors.right: parent.right; anchors.rightMargin: 24; y: 24; width: 34; height: 34; source: "paw.svg"; sourceSize.width: 68 }
                Grid {
                    x: 20; y: 84 + 13; columns: 3; columnSpacing: 12; rowSpacing: 12
                    Repeater {
                        model: modelData.apps
                        Rectangle {
                            width: (874 - 40 - 24) / 3; height: 64; radius: 18; color: page.cream; border.width: 3; border.color: page.ink
                            Text { anchors.centerIn: parent; width: parent.width - 18; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                   text: root.t(modelData[0]); font.family: page.fam; font.pixelSize: root.fs(28); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: page.ink }
                            MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                        }
                    }
                }
            }
        }
    }

    // ── bottom bar
    Row {
        x: 40; y: 1566; spacing: 16
        Rectangle {
            width: 250; height: 80; radius: 40; color: page.ink
            Row { anchors.centerIn: parent; spacing: 12
                Image { source: "face.svg"; width: 44; height: 44; sourceSize.width: 88; anchors.verticalCenter: parent.verticalCenter }
                Text { text: root.t("Home"); font.family: page.fam; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.cream; anchors.verticalCenter: parent.verticalCenter } }
            MouseArea { anchors.fill: parent; onClicked: root.go("home") }
        }
        Rectangle {
            width: 150; height: 80; radius: 40; color: page.pg > 0 ? page.amber : "#fff8ea"; border.width: 4; border.color: page.ink; opacity: page.pg > 0 ? 1 : 0.5
            visible: page.pageCount > 1
            Text { anchors.centerIn: parent; text: root.t("‹ Prev"); font.family: page.fam; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink }
            MouseArea { anchors.fill: parent; enabled: page.pg > 0; onClicked: page.pg-- }
        }
        Text { visible: page.pageCount > 1; width: 90; height: 80; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
               text: (page.pg + 1) + " / " + page.pageCount; font.family: page.fam; font.pixelSize: root.fs(28); color: page.ink }
        Rectangle {
            width: 150; height: 80; radius: 40; color: page.pg < page.pageCount - 1 ? page.amber : "#fff8ea"; border.width: 4; border.color: page.ink; opacity: page.pg < page.pageCount - 1 ? 1 : 0.5
            visible: page.pageCount > 1
            Text { anchors.centerIn: parent; text: root.t("Next ›"); font.family: page.fam; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink }
            MouseArea { anchors.fill: parent; enabled: page.pg < page.pageCount - 1; onClicked: page.pg++ }
        }
    }
}
