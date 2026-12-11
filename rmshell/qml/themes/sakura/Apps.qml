import QtQuick
Item {
    id: ap
    anchors.fill: parent
    readonly property color ink: "#111111"
    readonly property color pink: "#f2a7c3"
    readonly property color deep: "#d6336c"
    readonly property string jp: "Noto Sans JP"
    FontLoader { id: bang; source: "fonts/Bangers-Regular.ttf" }

    // layout: sections packed into pages of manga panels (no scrolling)
    readonly property int contentTop: 282
    readonly property int contentH: 1280
    readonly property int headH: 60
    readonly property int pad: 14
    readonly property int gutter: 16
    property int pg: 0
    function pack(secs, rowH) {
        var out = [[]], used = 0
        for (var s = 0; s < secs.length; s++) {
            var items = secs[s][1], pos = 0, cont = false
            while (pos < items.length) {
                var rows = Math.floor((contentH - used - headH - pad) / rowH)
                if (rows < 1) { out.push([]); used = 0; continue }
                var take = Math.min(Math.ceil((items.length - pos) / 3), rows)
                var chunk = items.slice(pos, pos + take * 3)
                var h = headH + take * rowH + pad
                out[out.length - 1].push({ name: secs[s][0], cont: cont, items: chunk, y: used, h: h, sec: s })
                used += h + gutter; pos += chunk.length; cont = true
                if (pos < items.length) { out.push([]); used = 0 }
            }
        }
        return out
    }
    readonly property var packed: {
        var secs = root.appTabs[root.appsTab][1].map(function (sec) {
            return [sec[0], sec[1].filter(function (a) { return !root.appHidden(a[1]) })] }).filter(function (sec) { return sec[1].length > 0 })
        var sizes = [112, 104, 96, 88]
        for (var i = 0; i < sizes.length; i++) { var p = pack(secs, sizes[i]); if (p.length === 1) return { rowH: sizes[i], pages: p } }
        return { rowH: 88, pages: pack(secs, 88) }
    }
    readonly property int rowH: packed.rowH
    readonly property var pages: packed.pages
    readonly property int pgc: Math.min(pg, pages.length - 1)
    Connections { target: root; function onAppsTabChanged() { ap.pg = 0 } }

    // title bar
    Rectangle {
        x: 36; y: 36; width: 882; height: 110; color: "white"; border.width: 6; border.color: ap.ink
        Tone { x: 6; y: 6; width: 870; height: 98; fx: 600; fy: 100; reach: 420; maxR: 5; step: 14; dot: ap.pink }
        Text { x: 28; anchors.verticalCenter: parent.verticalCenter; text: "アプリ"; font.family: ap.jp; font.weight: Font.Black; font.pixelSize: root.fs(40); color: ap.deep; style: Text.Outline; styleColor: "white" }
        Text { x: 160; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 4; text: root.t("APPS"); font.family: bang.name; font.pixelSize: root.fs(84); font.letterSpacing: 3; color: ap.ink; style: Text.Outline; styleColor: "white" }
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
            width: 190; height: 78; color: ap.ink
            Text { anchors.centerIn: parent; text: "◀ " + root.t("HOME"); font.family: bang.name; font.pixelSize: root.fs(40); font.letterSpacing: 2; color: "white" }
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: root.go("home") }
        }
    }
    Image { x: 560; y: 4; width: 140; height: 100; source: "petal.svg"; visible: false }

    // tabs: volume spines
    Row {
        id: spines
        x: 36; y: 160; spacing: 6
        Repeater {
            model: root.appTabs
            Item {
                readonly property bool sel: root.appsTab === index
                width: (882 - 5 * 6) / 6; height: 122
                Rectangle {
                    anchors.bottom: parent.bottom; width: parent.width; height: sel ? 122 : 100
                    color: sel ? ap.ink : "white"; border.width: 5; border.color: ap.ink
                    Rectangle { visible: !sel; x: 5; y: 5; width: parent.width - 10; height: 14; color: ap.pink }
                    Text { x: 0; y: sel ? 14 : 24; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "巻" + (index + 1)
                           font.family: ap.jp; font.weight: Font.Black; font.pixelSize: root.fs(22); color: sel ? ap.pink : ap.deep }
                    Text { x: 2; y: sel ? 44 : 50; width: parent.width - 4; horizontalAlignment: Text.AlignHCenter; text: root.t(modelData[0])
                           font.family: bang.name; font.pixelSize: root.fs(36); font.letterSpacing: 1; color: sel ? "white" : ap.ink
                           fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20 }
                }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
            }
        }
    }
    Rectangle { x: 36; y: 276; width: 882; height: 6; color: ap.ink }

    // the page of panels
    Item {
        x: 36; y: ap.contentTop; width: 882; height: ap.contentH
        Repeater {
            model: ap.pages[ap.pgc]
            Rectangle {
                y: modelData.y + 16; width: 882; height: modelData.h
                color: modelData.sec % 2 === 0 ? "white" : "#fff4f8"
                border.width: 6; border.color: ap.ink
                Tag { jp: modelData.cont ? "つづき" : "章" + (modelData.sec + 1); en: root.t(modelData.name).toUpperCase(); x: 0; y: 0; height: ap.headH - 8 }
                Text { anchors.right: parent.right; anchors.rightMargin: 18; y: 8; text: modelData.items.length === 1 ? root.t("1 app") : root.t("%1 apps", modelData.items.length)
                       font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(20); color: "#777" }
                Grid {
                    x: 14; y: ap.headH; columns: 3; columnSpacing: 10; rowSpacing: 10
                    Repeater {
                        model: modelData.items
                        Rectangle {
                            width: (882 - 28 - 20) / 3; height: ap.rowH - 10
                            color: "white"; border.width: 4; border.color: ap.ink
                            Rectangle { x: 4; y: 4; width: 12; height: parent.height - 8; color: index % 2 ? ap.deep : ap.pink }
                            Text { x: 26; width: parent.width - 36; height: parent.height; verticalAlignment: Text.AlignVCenter
                                   text: root.t(modelData[0]); font.family: bang.name; font.pixelSize: root.fs(36); font.letterSpacing: 1; color: ap.ink
                                   fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; elide: Text.ElideRight }
                            MouseArea { anchors.fill: parent; onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                        }
                    }
                }
            }
        }
    }

    // pager bar
    Rectangle {
        x: 36; y: 1588; width: 882; height: 72; color: "white"; border.width: 6; border.color: ap.ink
        Rectangle { x: 0; width: 220; height: 72; color: ap.pgc > 0 ? ap.ink : "#bbb"
            Text { anchors.centerIn: parent; text: "◀ " + root.t("PREV"); font.family: bang.name; font.pixelSize: root.fs(40); font.letterSpacing: 2; color: "white" }
            MouseArea { anchors.fill: parent; enabled: ap.pgc > 0; onClicked: ap.pg = ap.pgc - 1 } }
        Text { anchors.centerIn: parent; text: "ページ " + (ap.pgc + 1) + " / " + ap.pages.length; font.family: ap.jp; font.weight: Font.Black; font.pixelSize: root.fs(30); color: ap.ink }
        Rectangle { anchors.right: parent.right; width: 220; height: 72; color: ap.pgc < ap.pages.length - 1 ? ap.deep : "#bbb"
            Text { anchors.centerIn: parent; text: root.t("NEXT") + " ▶"; font.family: bang.name; font.pixelSize: root.fs(40); font.letterSpacing: 2; color: "white" }
            MouseArea { anchors.fill: parent; enabled: ap.pgc < ap.pages.length - 1; onClicked: ap.pg = ap.pgc + 1 } }
    }
}
