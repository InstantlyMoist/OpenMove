import QtQuick
Item {
    id: page
    anchors.fill: parent
    FontLoader { id: vt; source: "fonts/VT323-Regular.ttf" }
    readonly property string mono: vt.name
    readonly property color fg: "#33ff66"
    readonly property color dim: "#1d9c3e"
    readonly property color amber: "#ffb000"
    property int pg: 0
    readonly property int rowH: 74
    readonly property int budget: 17
    // flatten the tab into rows: {h: section} or {a: [up to 3 apps]}
    readonly property var rows: {
        var out = [], t = root.appTabs[root.appsTab][1]
        for (var i = 0; i < t.length; i++) {
            var apps = t[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (!apps.length) continue
            out.push({ h: t[i][0] })
            for (var j = 0; j < apps.length; j += 3) out.push({ a: apps.slice(j, j + 3) })
        }
        return out
    }
    readonly property var pages: {
        var ps = [], cur = [], n = 0
        for (var i = 0; i < rows.length; i++) {
            var r = rows[i]
            if (n + 1 > budget || (r.h && n + 2 > budget)) { ps.push(cur); cur = []; n = 0 }
            // t: "(continued)"
            if (r.a && cur.length === 0 && ps.length) cur.push({ h: "(continued)" }), n++
            cur.push(r); n++
        }
        ps.push(cur)
        return ps
    }
    Connections { target: root; function onAppsTabChanged() { page.pg = 0 } }
    readonly property var cur: pages[Math.min(pg, pages.length - 1)]

    Rectangle { anchors.fill: parent; color: "#000" }
    Canvas { anchors.fill: parent
        onPaint: { var c = getContext("2d"); c.reset(); c.fillStyle = "#0a1f0e"; for (var y = 0; y < height; y += 4) c.fillRect(0, y, width, 1) } }
    Rectangle { x: 14; y: 14; width: 926; height: 1668; color: "transparent"; border.width: 2; border.color: page.dim }

    Text { x: 44; y: 36; text: "user@openmove:~$ ls /apps/" + root.appTabs[root.appsTab][0].toLowerCase().replace(/[^a-z0-9]+/g, "_"); font.family: page.mono; font.pixelSize: root.fs(36); color: page.fg; width: 866; elide: Text.ElideRight }
    Row {
        id: tabs; x: 44; y: 90; spacing: 0
        Repeater { model: root.appTabs
            Item { width: 866 / root.appTabs.length; height: 76
                Rectangle { anchors.fill: parent; anchors.margins: 3; color: root.appsTab === index ? page.fg : "transparent"; border.width: root.appsTab === index ? 0 : 2; border.color: page.dim }
                Text { anchors.centerIn: parent; text: "[" + root.t(modelData[0]) + "]"; font.family: page.mono; font.pixelSize: root.fs(34); color: root.appsTab === index ? "#000" : page.fg }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index } } }
    }
    Rectangle { x: 44; y: 180; width: 866; height: 2; color: page.dim }

    Column {
        x: 44; y: 196; width: 866
        Repeater { model: page.cur
            Item { width: 866; height: page.rowH
                Text { visible: !!modelData.h; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 6
                       text: "## " + root.t(modelData.h || "").toLowerCase(); font.family: page.mono; font.pixelSize: root.fs(44); color: page.amber }
                Row { visible: !!modelData.a
                    Repeater { model: modelData.a || []
                        Item { width: 866 / 3; height: page.rowH
                            Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 6; elide: Text.ElideRight
                                   text: root.t(modelData[0]).toLowerCase(); font.family: page.mono; font.pixelSize: root.fs(42); color: page.fg }
                            MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) } } } }
            }
        }
    }

    Rectangle { x: 44; y: 1500; width: 866; height: 2; color: page.dim }
    Row { x: 44; y: 1516; spacing: 14
        Rectangle { width: 250; height: 80; color: "transparent"; border.width: 3; border.color: page.fg
            Text { anchors.centerIn: parent; text: "<- [" + root.t("home") + "]"; font.family: page.mono; font.pixelSize: root.fs(44); color: page.fg }
            MouseArea { anchors.fill: parent; onClicked: root.go("home") } }
        Rectangle { width: 288; height: 80; color: "transparent"; border.width: 3; border.color: page.pg > 0 ? page.fg : page.dim
            Text { anchors.centerIn: parent; text: "[ " + root.t("prev") + " ]"; font.family: page.mono; font.pixelSize: root.fs(40); color: page.pg > 0 ? page.fg : page.dim }
            MouseArea { anchors.fill: parent; enabled: page.pg > 0; onClicked: page.pg-- } }
        Rectangle { width: 288; height: 80; color: "transparent"; border.width: 3; border.color: page.pg < page.pages.length - 1 ? page.fg : page.dim
            Text { anchors.centerIn: parent; text: page.pg < page.pages.length - 1 ? "-- " + root.t("more") + " --" : "[ " + root.t("end") + " ]"; font.family: page.mono; font.pixelSize: root.fs(40); color: page.pg < page.pages.length - 1 ? page.fg : page.dim }
            MouseArea { anchors.fill: parent; enabled: page.pg < page.pages.length - 1; onClicked: page.pg++ } }
    }
    Text { x: 44; y: 1618; text: root.t("page %1/%2", Math.min(page.pg, page.pages.length - 1) + 1, page.pages.length) + "   $ _"; font.family: page.mono; font.pixelSize: root.fs(30); color: page.dim }
}
