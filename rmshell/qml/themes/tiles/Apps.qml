import QtQuick
import "Icons.js" as IC
Item {
    id: page
    anchors.fill: parent
    readonly property string thin: root.sans
    property int pg: 0
    readonly property int rows: 16
    readonly property int rowH: 76
    // flat list of cells for the tab, then split into columns (a heading never sits last in a column)
    readonly property var columns: {
        var secs = root.appTabs[root.appsTab][1], cols = [], cur = []
        for (var i = 0; i < secs.length; i++) {
            var apps = secs[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (apps.length === 0) continue
            if (cur.length > 0 && cur.length + 2 > rows) { cols.push(cur); cur = [] }
            cur.push({ head: secs[i][0], color: IC.colors[(i + root.appsTab) % IC.colors.length] })
            for (var j = 0; j < apps.length; j++) {
                if (cur.length >= rows) { cols.push(cur); cur = [] }
                cur.push({ label: apps[j][0], page: apps[j][1], color: IC.colors[(i + root.appsTab) % IC.colors.length] })
            }
        }
        if (cur.length > 0) cols.push(cur)
        return cols
    }
    readonly property int pages: Math.max(1, Math.ceil(columns.length / 2))
    Connections { target: root; function onAppsTabChanged() { page.pg = 0 } }
    Rectangle { anchors.fill: parent; color: "#101010" }

    // title row
    Text { x: 40; y: 36; text: root.t("all apps"); font.family: page.thin; font.weight: Font.Thin; font.pixelSize: root.fs(60); color: "white" }
    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 40; y: 44; width: 190; height: 72; color: "#1f4fd8"
        Image { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; source: "icons/back.svg"; sourceSize: Qt.size(72, 72) }
        Text { x: 68; anchors.verticalCenter: parent.verticalCenter; text: root.t("home"); font.family: page.thin; font.weight: Font.Normal; font.pixelSize: root.fs(28); color: "white" }
        MouseArea { anchors.fill: parent; onClicked: root.go("home") }
    }

    // pivot headers
    Row {
        x: 40; y: 150; spacing: 26
        Repeater {
            model: root.appTabs
            Item {
                width: ptxt.implicitWidth; height: 84
                Text { id: ptxt; text: root.t(modelData[0]).toLowerCase(); font.family: page.thin; font.pixelSize: root.fs(44)
                       font.weight: root.appsTab === index ? Font.Normal : Font.Thin
                       color: root.appsTab === index ? "white" : "#6e6e6e" }
                Rectangle { y: 72; width: parent.width; height: 6; visible: root.appsTab === index; color: IC.colors[index % IC.colors.length] }
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.appsTab = index }
            }
        }
    }

    // two columns of entries
    Repeater {
        model: 2
        Item {
            readonly property int ci: page.pg * 2 + index
            readonly property var col: ci < page.columns.length ? page.columns[ci] : []
            x: 40 + index * 447; y: 260; width: 427; height: page.rows * page.rowH
            Repeater {
                model: parent.col
                Item {
                    y: index * page.rowH; width: 427; height: page.rowH
                    Text { visible: modelData.head !== undefined; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                           text: modelData.head !== undefined ? root.t(modelData.head).toLowerCase() : ""; font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(34); color: "#f0f0f0" }
                    Rectangle { visible: modelData.head !== undefined; y: parent.height - 3; width: parent.width; height: 2; color: modelData.color }
                    Item {
                        visible: modelData.head === undefined; anchors.fill: parent
                        Rectangle { x: 0; y: 12; width: 52; height: 52; color: modelData.color
                                    Text { anchors.centerIn: parent; text: modelData.label ? root.t(modelData.label).charAt(0).toUpperCase() : ""; font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(28); color: "white" } }
                        Text { x: 70; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 76; elide: Text.ElideRight
                               text: root.t(modelData.label || ""); font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(30); color: "white" }
                        MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
                    }
                }
            }
        }
    }

    // pager
    Rectangle {
        x: 40; y: 1560; width: 190; height: 80; color: page.pg > 0 ? "#00897b" : "#2a2a2a"
        Text { anchors.centerIn: parent; text: "‹  " + root.t("prev"); font.family: page.thin; font.weight: Font.Normal; font.pixelSize: root.fs(28); color: page.pg > 0 ? "white" : "#666" }
        MouseArea { anchors.fill: parent; enabled: page.pg > 0; onClicked: page.pg-- }
    }
    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 1580; text: (page.pg + 1) + " / " + page.pages; font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(30); color: "#9a9a9a" }
    Rectangle {
        x: 954 - 40 - 190; y: 1560; width: 190; height: 80; color: page.pg < page.pages - 1 ? "#00897b" : "#2a2a2a"
        Text { anchors.centerIn: parent; text: root.t("next") + "  ›"; font.family: page.thin; font.weight: Font.Normal; font.pixelSize: root.fs(28); color: page.pg < page.pages - 1 ? "white" : "#666" }
        MouseArea { anchors.fill: parent; enabled: page.pg < page.pages - 1; onClicked: page.pg++ }
    }
}
