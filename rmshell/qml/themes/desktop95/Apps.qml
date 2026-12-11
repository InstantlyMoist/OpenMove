import QtQuick
Item {
    id: pg
    anchors.fill: parent
    readonly property string pix: pixf.name
    readonly property var kinds: ["folder", "doc", "monitor", "floppy", "window", "mail"]
    FontLoader { id: pixf; source: "fonts/PixelifySans.ttf" }
    property int pn: 0
    readonly property int rowH: 76
    readonly property int hdrH: 62
    readonly property int paneH: 1290

    function kindOf(s) { var n = 0; for (var i = 0; i < s.length; i++) n += s.charCodeAt(i); return pg.kinds[n % 6] }
    readonly property var pages: {
        var secs = root.appTabs[root.appsTab][1], out = [[]], y = 0, col = 0
        for (var i = 0; i < secs.length; i++) {
            var apps = secs[i][1].filter(function (a) { return !root.appHidden(a[1]) })
            if (apps.length === 0) continue
            if (col !== 0) { y += rowH; col = 0 }
            if (y + hdrH + rowH > paneH) { out.push([]); y = 0 }
            out[out.length - 1].push({ hdr: true, y: y, label: secs[i][0] })
            y += hdrH
            for (var j = 0; j < apps.length; j++) {
                if (col === 0 && y + rowH > paneH) { out.push([]); y = 0 }
                out[out.length - 1].push({ hdr: false, y: y, col: col, label: apps[j][0], page: apps[j][1] })
                col++
                if (col === 2) { col = 0; y += rowH }
            }
        }
        return out
    }
    readonly property int cur: Math.min(pn, pages.length - 1)
    Connections { target: root; function onAppsTabChanged() { pg.pn = 0 } }

    Rectangle { anchors.fill: parent; color: "#008080" }

    Bevel {
        x: 24; y: 36; width: 906; height: 1530
        Rectangle {
            x: 4; y: 4; width: parent.width - 8; height: 60
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#000080" } GradientStop { position: 1; color: "#1084d0" } }
            Image { x: 10; y: 14; width: 32; height: 32; source: "icons_folder.svg"; sourceSize: Qt.size(16, 16); smooth: false }
            Text { x: 54; anchors.verticalCenter: parent.verticalCenter; text: root.t("Programs - %1", root.t(root.appTabs[root.appsTab][0])); font.family: pg.pix; font.pixelSize: root.fs(30); font.weight: Font.Bold; color: "white" }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Repeater { model: ["_", "□", "×"]
                    Bevel { width: 48; height: 48
                        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: index === 0 ? -6 : 0; text: modelData; font.family: pg.pix; font.pixelSize: root.fs(30); font.weight: Font.Bold }
                        MouseArea { anchors.fill: parent; enabled: index === 2; onClicked: root.go("home") } } }
            }
        }
        Item {
            x: 4; y: 68; width: parent.width - 8; height: parent.height - 72
            Row { x: 8; spacing: 26; height: 40
                Repeater { model: [root.t("File"), root.t("Edit"), root.t("View"), root.t("Help")]
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData; font.family: pg.pix; font.pixelSize: root.fs(24); font.weight: Font.Medium } } }
            Rectangle { y: 42; width: parent.width; height: 2; color: "#808080" }
            Rectangle { y: 44; width: parent.width; height: 2; color: "#ffffff" }

            // folder tree
            Bevel {
                id: tree; x: 10; y: 58; width: 250; height: parent.height - 58 - 10
                sunken: true; face: "#ffffff"
                Column {
                    x: 6; y: 8; width: parent.width - 16
                    Repeater {
                        model: root.appTabs
                        Item {
                            width: parent.width; height: Math.min(120, (tree.height - 24) / Math.max(1, root.appTabs.length))
                            readonly property bool sel: root.appsTab === index
                            Rectangle { anchors.fill: parent; anchors.margins: 3; color: sel ? "#000080" : "transparent" }
                            Image { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; source: sel ? "icons_folder.svg" : "icons_folder.svg"; sourceSize: Qt.size(16, 16); smooth: false }
                            Text { x: 64; width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: root.t(modelData[0])
                                   font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: sel ? Font.Bold : Font.Medium; color: sel ? "white" : "black" }
                            MouseArea { anchors.fill: parent; onClicked: root.appsTab = index }
                        }
                    }
                }
            }
            // contents
            Bevel {
                id: pane; x: 270; y: 58; width: parent.width - 280; height: pg.paneH + 8
                sunken: true; face: "#ffffff"
                Repeater {
                    model: pg.pages[pg.cur]
                    Item {
                        readonly property bool hdr: modelData.hdr
                        x: hdr ? 10 : 8 + modelData.col * 292; y: 4 + modelData.y
                        width: hdr ? pane.width - 24 : 292; height: hdr ? pg.hdrH : pg.rowH
                        // group header
                        Rectangle { visible: hdr; x: 0; y: 40; width: parent.width; height: 2; color: "#808080" }
                        Rectangle { visible: hdr; x: 0; y: 42; width: parent.width; height: 2; color: "#ffffff" }
                        Rectangle { visible: hdr; x: 0; y: 22; width: ht.implicitWidth + 20; height: 40; color: "white" }
                        Text { id: ht; visible: hdr; x: 10; y: 22; text: hdr ? root.t(modelData.label) : ""; font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Bold; color: "#000080" }
                        // app entry
                        Image { visible: !hdr; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48
                                source: hdr ? "" : "icons_" + pg.kindOf(modelData.label) + ".svg"; sourceSize: Qt.size(16, 16); smooth: false }
                        Text { visible: !hdr; x: 66; width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                               text: hdr ? "" : root.t(modelData.label); font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Medium }
                        MouseArea { enabled: !hdr; anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
                    }
                }
            }
            // pager
            Row {
                anchors.right: parent.right; anchors.rightMargin: 10; y: parent.height - 84; spacing: 10; visible: pg.pages.length > 1
                Bevel { width: 150; height: 70; opacity: pg.cur > 0 ? 1 : 0.4
                    Text { anchors.centerIn: parent; text: "< " + root.t("Prev"); font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; onClicked: if (pg.cur > 0) pg.pn = pg.cur - 1 } }
                Item { width: 150; height: 70
                    Text { anchors.centerIn: parent; text: (pg.cur + 1) + " / " + pg.pages.length; font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: Font.Medium } }
                Bevel { width: 150; height: 70; opacity: pg.cur < pg.pages.length - 1 ? 1 : 0.4
                    Text { anchors.centerIn: parent; text: root.t("Next") + " >"; font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; onClicked: if (pg.cur < pg.pages.length - 1) pg.pn = pg.cur + 1 } }
            }
            Text { x: 10; y: parent.height - 66; text: root.t("%1 folders", root.appTabs.length); font.family: pg.pix; font.pixelSize: root.fs(22); color: "#404040"; visible: false }
        }
    }

    // taskbar
    Bevel {
        x: 0; y: 1604; width: 954; height: 92
        Bevel {
            x: 8; y: 8; width: 210; height: 76; sunken: true; face: "#dfdfdf"
            Row { anchors.centerIn: parent; spacing: 14
                Rectangle { width: 46; height: 46; color: "#000080"; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { x: 3; y: 3; width: 40; height: 40; color: "#00a0a0" }
                    Text { anchors.centerIn: parent; text: "OM"; font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Bold; color: "white" } }
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.t("Start"); font.family: pg.pix; font.pixelSize: root.fs(38); font.weight: Font.Bold } }
            MouseArea { anchors.fill: parent; onClicked: root.go("home") }
        }
        Bevel {
            x: 226; y: 8; width: 210; height: 76; sunken: true; face: "#dfdfdf"
            Row { anchors.centerIn: parent; spacing: 8
                Image { width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter; source: "icons_folder.svg"; sourceSize: Qt.size(16, 16); smooth: false }
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.t("Programs"); font.family: pg.pix; font.pixelSize: root.fs(24); font.weight: Font.Bold } }
        }
        Bevel {
            x: 446; y: 8; width: 500; height: 76; sunken: true
            Text { anchors.verticalCenter: parent.verticalCenter; x: 18; text: root.t("Tap Start to go home"); font.family: pg.pix; font.pixelSize: root.fs(22); color: "#404040" }
            Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                   text: root.clock(root.now); font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: Font.Bold }
        }
    }
}
