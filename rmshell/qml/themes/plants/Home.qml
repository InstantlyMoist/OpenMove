import QtQuick
import "../shared"
// Plants: a greenhouse of flat shapes. Cream paper, deep green and terracotta; no fine grey detail.
Item {
    id: page
    anchors.fill: parent
    readonly property color sky: "#f6f1de"        // paper
    readonly property color card: "#e2edd6"       // pale sage
    readonly property color edge: "#2f7a48"
    readonly property color cream: "#1f4d31"      // main ink: deep green
    readonly property color amber: "#a84e2c"      // terracotta
    readonly property color coral: "#b8402e"
    readonly property color mint: "#2f7a48"
    readonly property color mist: "#4d6a52"
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    FontLoader { id: aw; source: "fonts/Gloock-Regular.ttf" }
    readonly property string disp: aw.name

    Rectangle { anchors.fill: parent; color: page.sky }
    Image { x: 0; y: 0; width: 954; height: 1696; source: "sprigs.svg"; sourceSize: Qt.size(954, 1696) }

    // ── date, clock and the ringed planet ──
    Text { x: 40; y: 44; text: root.caps(root.fmtDate(root.now, "dddd") + "   " + root.fullDate(root.now)); font.family: root.sans; font.pixelSize: root.fs(21); font.weight: Font.Bold; font.letterSpacing: 4; color: page.mist }
    Text { x: 34; y: 72; width: 515; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 50; text: root.clock(root.now); font.family: page.disp; font.pixelSize: root.fs(160, true); color: page.cream }
    Image { x: 556; y: -6; width: 380; height: 296; source: "hero.svg"; sourceSize: Qt.size(760, 592) }

    // ── weather: a mission card ──
    Rectangle {
        x: 40; y: 300; width: 874; height: 156; radius: 26; color: page.card; border.width: 3; border.color: page.edge
        Text { visible: live.weather.temp !== undefined; x: 30; y: 8; text: root.temp(live.weather.temp); font.family: page.disp; font.pixelSize: root.fs(92); color: page.amber }
        Text { visible: live.weather.temp === undefined; x: 30; y: 40; text: root.t("Waiting for weather..."); font.family: root.sans; font.pixelSize: root.fs(28); color: page.mist }
        Text { visible: live.weather.temp !== undefined; x: 32; y: 114; width: 420; elide: Text.ElideRight; text: root.t(live.weather.text || ""); font.family: root.serif; font.pixelSize: root.fs(30); color: page.cream }
        Rectangle { x: 470; y: 22; width: 2; height: 112; color: page.edge }
        Column {
            x: 500; y: 22; spacing: 6; visible: live.weather.temp !== undefined
            Text { text: root.t("H %1   L %2", root.temp(live.weather.high), root.temp(live.weather.low)); font.family: root.serif; font.pixelSize: root.fs(34); color: page.cream }
            Text { visible: !!live.weather.sunrise; text: root.t("up %1   down %2", root.hm(live.weather.sunrise), root.hm(live.weather.sunset)); font.family: root.serif; font.pixelSize: root.fs(28); color: page.mist }
            Text { text: root.t("Weather") + " ›"; font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 3; color: page.coral; topPadding: 6 }
        }
        MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
    }

    // ── status line ──
    Row {
        x: 40; y: 470; spacing: 24; height: 40
        Item { width: 64; height: 36; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: 52; height: 30; y: 3; radius: 6; color: "transparent"; border.width: 3; border.color: page.cream
                Rectangle { x: 5; y: 5; height: 14; width: Math.max(2, 34 * Math.min(100, Math.max(0, sys.battery)) / 100); color: sys.battery <= 20 ? page.coral : sys.charging ? page.mint : page.cream } }
            Rectangle { x: 54; y: 11; width: 6; height: 14; color: page.cream } }
        Text { anchors.verticalCenter: parent.verticalCenter; text: sys.charging ? root.t("%1% charging", sys.battery) : sys.battery + "%"; font.family: root.sans; font.pixelSize: root.fs(26); color: page.cream }
        Text { anchors.verticalCenter: parent.verticalCenter; visible: sys.marker >= 0; text: root.t("pen %1%", sys.marker); font.family: root.sans; font.pixelSize: root.fs(26); color: sys.marker <= 15 ? page.coral : page.cream }
        Text { anchors.verticalCenter: parent.verticalCenter; visible: !browser.portal; text: page.online ? root.t("online") : root.t("offline"); font.family: root.sans; font.pixelSize: root.fs(26); color: page.online ? page.mint : page.coral }
    }
    // front light as a row of stars-in-boxes, or the login notice
    Row {
        x: 40; y: 518; spacing: 8; visible: sys.light >= 0 && !browser.portal
        Text { text: root.t("light"); font.family: root.sans; font.pixelSize: root.fs(26); color: page.mist; width: 96; height: 52; verticalAlignment: Text.AlignVCenter }
        Repeater { model: 10
            Rectangle { width: 54; height: 52; radius: 10; color: sys.light >= (index + 1) * 10 - 5 ? page.amber : "transparent"; border.width: 3; border.color: sys.light >= (index + 1) * 10 - 5 ? page.amber : page.edge
                MouseArea { anchors.fill: parent; anchors.margins: -2; onClicked: { root.touch(); sys.light = (index + 1) * 10 } } } }
        Rectangle { width: 70; height: 52; radius: 10; color: sys.light === 0 ? page.cream : "transparent"; border.width: 3; border.color: page.edge
            Text { anchors.centerIn: parent; text: root.t("off"); font.family: root.sans; font.pixelSize: root.fs(24); color: sys.light === 0 ? page.sky : page.cream }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } } }
    }
    Rectangle {
        visible: browser.portal; x: 40; y: 514; width: 874; height: 60; radius: 14; color: page.coral
        Text { anchors.centerIn: parent; text: root.t("! Wi-Fi needs login: tap here"); font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.Bold; color: page.sky }
        MouseArea { anchors.fill: parent; onClicked: root.openBrowser("portal") }
    }

    // ── favourites: nine planets ──
    Grid {
        x: 40; y: 584; columns: 3; columnSpacing: 0; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item {
                width: 291.33; height: 128
                readonly property bool more: modelData.page === "apps"
                Image { x: more ? 100 : 108; y: 0; width: more ? 92 : 76; height: 84; fillMode: Image.PreserveAspectFit
                        source: more ? "potmore.svg" : "pot" + (index % 6) + ".svg"; sourceSize: Qt.size(280, 200) }
                Text { y: 84; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                       text: root.t(modelData.label); font.family: root.serif; font.pixelSize: root.fs(30); font.weight: Font.DemiBold; color: more ? page.amber : page.cream }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }

    // ── panels: the standard settings pick which ones ──
    Rectangle { visible: root.homeTop !== "none"; x: 28; y: 976; width: 898; height: topP.height + 22; radius: 20; color: page.card; border.width: 3; border.color: page.edge }
    Panels {
        id: topP; visible: root.homeTop !== "none"; x: 48; y: 986
        mode: root.homeTop === "forecast" ? "forecast" : root.homeTop === "notebooks" ? "notebooks" : "headlines"
        ink: page.cream; dim: page.mist; rule: page.edge; hot: page.amber; cool: "#2b6a9a"; good: page.mint; head: aw.name; body: root.serif; card: page.sky
    }
    Rectangle { x: 28; y: bottomP.y - 10; width: 898; height: bottomP.height + 22; radius: 20; color: page.card; border.width: 3; border.color: page.edge }
    Panels {
        id: bottomP; x: 48; y: topP.visible ? topP.y + topP.height + 28 : 986
        mode: root.homeBottom === "notebooks" ? "notebooks" : "today"
        ink: page.cream; dim: page.mist; rule: page.edge; hot: page.amber; cool: "#2b6a9a"; good: page.mint; head: aw.name; body: root.serif; card: page.sky
    }
}
