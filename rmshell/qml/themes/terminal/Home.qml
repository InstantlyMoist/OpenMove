import QtQuick
Item {
    id: page
    anchors.fill: parent
    FontLoader { id: vt; source: "fonts/VT323-Regular.ttf" }
    readonly property string mono: vt.name
    readonly property color fg: "#33ff66"
    readonly property color dim: "#1d9c3e"
    readonly property color amber: "#ffb000"
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    readonly property bool hasWx: live.weather.temp !== undefined
    function bar(p, n) {
        var f = Math.max(0, Math.min(n, Math.round(n * p / 100))), s = "["
        for (var i = 0; i < n; i++) s += i < f ? "#" : "-"
        return s + "]"
    }
    function pad(s, n) { s = "" + s; while (s.length < n) s += " "; return s.substring(0, n) }

    Rectangle { anchors.fill: parent; color: "#000" }
    // scanlines (static, drawn once)
    Canvas {
        anchors.fill: parent
        onPaint: { var c = getContext("2d"); c.reset(); c.fillStyle = "#0a1f0e"
            for (var y = 0; y < height; y += 4) c.fillRect(0, y, width, 1) }
    }
    Rectangle { x: 14; y: 14; width: 926; height: 1668; color: "transparent"; border.width: 2; border.color: page.dim }

    // prompt + clock
    Text { id: p1; x: 44; y: 36; text: "user@openmove:~$ date"; font.family: page.mono; font.pixelSize: root.fs(36); color: page.fg }
    Text { id: dl; x: 44; y: 78; text: root.caps(root.fmtDate(root.now, "dddd")) + "  " + root.fullDate(root.now); font.family: page.mono; font.pixelSize: root.fs(40); color: page.fg }
    Text { id: big; x: 30; y: 110; width: 894; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 50; text: root.clock(root.now); font.family: page.mono; font.pixelSize: root.fs(300, true); color: page.fg }
    Rectangle { x: 44; y: 372; width: 866; height: 2; color: page.dim }

    Column {
        id: col
        x: 44; y: 392; width: 866; spacing: 6
        Text { text: "$ weather"; font.family: page.mono; font.pixelSize: root.fs(38); color: page.fg }
        Text { width: 866; font.family: page.mono; font.pixelSize: root.fs(44); color: page.fg; lineHeight: 0.9; bottomPadding: 12
               text: page.hasWx ? root.t("temp: %1   %2\nhigh: %3   low: %4\nsun:  up %5  down %6", root.temp(live.weather.temp), root.t(live.weather.text || ""), root.temp(live.weather.high), root.temp(live.weather.low), root.hm(live.weather.sunrise), root.hm(live.weather.sunset))
                              : root.t("temp: waiting for data...") }
        Text { text: "$ battery"; font.family: page.mono; font.pixelSize: root.fs(38); color: page.fg }
        Text { width: 866; font.family: page.mono; font.pixelSize: root.fs(44); lineHeight: 0.9; bottomPadding: 12
               color: sys.battery <= 20 && !sys.charging ? page.amber : page.fg
               text: root.t("tablet") + " " + page.bar(sys.battery, 16) + " " + sys.battery + "%" + (sys.charging ? "+" : "") + (sys.marker >= 0 ? "\n" + root.t("marker") + " " + page.bar(sys.marker, 16) + " " + sys.marker + "%" + (sys.markerCharging ? "+" : "") : "") }
        Row { spacing: 24; bottomPadding: 6
            Text { text: "$ netstat"; font.family: page.mono; font.pixelSize: root.fs(38); color: page.fg; anchors.baseline: wf.baseline }
            Text { id: wf; text: "wifi: " + (page.online ? root.t("online") : root.t("OFFLINE")); font.family: page.mono; font.pixelSize: root.fs(44); color: page.online ? page.fg : page.amber }
        }
        Rectangle {
            visible: browser.portal; width: 866; height: 72
            color: "transparent"; border.width: 2; border.color: page.amber
            Text { anchors.centerIn: parent; text: root.t("!! WARNING: network requires login [open]"); font.family: page.mono; font.pixelSize: root.fs(36); color: page.amber }
            MouseArea { anchors.fill: parent; onClicked: root.openBrowser("portal") }
        }
        Item {
            width: 866; height: 72; visible: sys.light >= 0
            Text { id: ll; anchors.verticalCenter: parent.verticalCenter; text: root.t("light"); font.family: page.mono; font.pixelSize: root.fs(44); color: page.fg }
            Row {
                anchors.left: ll.right; anchors.leftMargin: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Repeater { model: 10
                    Rectangle { width: 52; height: 48; color: sys.light >= (index + 1) * 10 - 5 ? page.fg : "transparent"; border.width: 2; border.color: page.fg
                        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { root.touch(); sys.light = (index + 1) * 10 } } } }
            }
            Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 84; height: 48; color: sys.light === 0 ? page.fg : "transparent"; border.width: 2; border.color: page.fg
                Text { anchors.centerIn: parent; text: root.t("off"); font.family: page.mono; font.pixelSize: root.fs(34); color: sys.light === 0 ? "#000" : page.fg }
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { root.touch(); sys.light = 0 } } }
        }
    }

    Item {
        id: lower; x: 44; width: 866; anchors.bottom: sep.top; anchors.bottomMargin: 16; height: sep.y - 16 - (col.y + col.height + 8)
        Text { id: p4; text: "$ ./launch --menu"; font.family: page.mono; font.pixelSize: root.fs(38); color: page.fg }
        Grid {
            y: 46; columns: 3; columnSpacing: 0; rowSpacing: 0
            Repeater { model: root.homeApps
                Item { width: 866 / 3; height: 60
                    Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 6; elide: Text.ElideRight
                           text: "[" + (index + 1) + "]" + root.t(modelData.label).toLowerCase(); font.family: page.mono; font.pixelSize: root.fs(40); color: page.fg }
                    MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) } } }
        }
        // the two panels chosen in Settings > Home screen share the space under the menu (the top one first)
        // "models" shows headlines and "nearby112" shows today, as in the Space and Plants themes
        readonly property string topMode: root.homeTop === "none" ? "" : root.homeTop === "forecast" || root.homeTop === "notebooks" ? root.homeTop : "headlines"
        readonly property string botMode: root.homeBottom === "none" ? "" : root.homeBottom === "notebooks" ? "notebooks" : "today"
        readonly property int regionY: 46 + 3 * 60 + 20
        readonly property int region: height - regionY
        readonly property int gap: 16
        readonly property int topH: topMode === "" ? 0 : botMode === "" ? Math.min(region, topP.wantH) : Math.min(topP.wantH, Math.max(topP.minH, Math.round(region * 0.42)))
        readonly property int botH: botMode === "" ? 0 : Math.min(botP.wantH, region - (topH > 0 ? topH + gap : 0))
        TermPanel { id: topP; visible: lower.topMode !== ""; mode: lower.topMode || "headlines"; mono: page.mono; fg: page.fg; dim: page.dim; amber: page.amber
                    y: lower.regionY; height: lower.topH }
        TermPanel { id: botP; visible: lower.botMode !== ""; mode: lower.botMode || "today"; mono: page.mono; fg: page.fg; dim: page.dim; amber: page.amber
                    y: lower.regionY + (lower.topH > 0 ? lower.topH + lower.gap : 0); height: lower.botH }
    }

    // apps link
    Rectangle { id: sep; x: 44; y: 1480; width: 866; height: 2; color: page.dim }
    Text { id: p6; x: 44; y: 1498; text: "$ ls apps/"; font.family: page.mono; font.pixelSize: root.fs(36); color: page.fg }
    Rectangle { x: 44; y: 1544; width: 866; height: 84; color: "transparent"; border.width: 3; border.color: page.fg
        Text { anchors.verticalCenter: parent.verticalCenter; x: 24; text: "-> [" + root.t("all apps") + "]"; font.family: page.mono; font.pixelSize: root.fs(48); color: page.fg }
        Item { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 46
            Rectangle { anchors.fill: parent; color: page.fg } }
        MouseArea { anchors.fill: parent; onClicked: root.go("apps") } }
}
