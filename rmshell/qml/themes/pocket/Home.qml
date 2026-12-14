import QtQuick
import "Icons.js" as IC
Item {
    id: pg
    anchors.fill: parent
    readonly property string topMode: root.homeTop === "forecast" ? "forecast" : root.homeTop === "notebooks" ? "notebooks" : root.homeTop === "none" ? "" : "headlines"
    readonly property string botMode: root.homeBottom === "notebooks" ? "notebooks" : root.homeBottom === "none" ? "" : "today"
    readonly property real gridY: sys.light >= 0 ? 436 : 366     // without a front light the grid moves up into its row
    readonly property real infoTop: gridY + 450
    readonly property real infoRoom: 1256 - infoTop
    readonly property real topH: topMode === "" ? 0 : botMode === "" ? infoRoom : (infoRoom - 14) / 2
    readonly property real botH: botMode === "" ? 0 : topMode === "" ? infoRoom : (infoRoom - 14) / 2
    function openFor(m) { m === "headlines" ? root.go("news") : m === "forecast" ? root.go("weather") : m === "notebooks" ? sys.openNotebooks() : root.go("app:Quotes") }
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    readonly property bool wx: live.weather.temp !== undefined
    Chrome {
        id: ch
        title: root.t("All")
        current: "home"
        onTitleTapped: root.go("apps")

        // ── date + weather widgets ──
        Item {
            id: wid
            x: 18; y: 86; width: 838; height: 196
            Rectangle { width: 480; height: parent.height; color: ch.bg; border.width: 4; border.color: ch.ink
                Text { x: 18; y: 6; text: root.caps(root.fmtDate(root.now, "dddd")); font.family: ch.pixB; font.pixelSize: root.fs(26); color: ch.ink }
                Text { x: 14; y: 30; text: root.fmtDate(root.now, "d"); font.family: ch.vt; font.pixelSize: root.fs(150); color: ch.ink }
                Text { x: 18 + (root.fmtDate(root.now, "d").length * 62) + 14; y: 66; width: 480 - 40 - root.fmtDate(root.now, "d").length * 62 - 10
                       text: root.caps(root.fmtDate(root.now, "MMMM")); font.family: ch.pixB; font.pixelSize: root.fs(26); color: ch.ink; elide: Text.ElideRight }
                Text { x: 18 + (root.fmtDate(root.now, "d").length * 62) + 14; y: 104; text: root.fmtDate(root.now, "yyyy"); font.family: ch.pix; font.pixelSize: root.fs(24); color: ch.dim }
                Text { x: 18; y: 158; text: root.t("WEEK %1", root.isoWeek(root.now)); font.family: ch.pix; font.pixelSize: root.fs(20); color: ch.dim }
            }
            Rectangle { x: 498; width: 340; height: parent.height; color: ch.ink
                Text { x: 18; y: 8; text: root.t("WEATHER"); font.family: ch.pix; font.pixelSize: root.fs(20); color: ch.bg }
                Text { x: 14; y: 28; text: wx ? root.temp(live.weather.temp) : "--"; font.family: ch.vt; font.pixelSize: root.fs(108); color: ch.bg }
                Text { x: 18; y: 128; width: 306; elide: Text.ElideRight; text: wx ? root.t(live.weather.text || "") : root.t("no data yet"); font.family: ch.vt; font.pixelSize: root.fs(32); color: ch.bg }
                Text { x: 18; y: 160; visible: wx; text: root.t("H%1 L%2", root.temp(live.weather.high), root.temp(live.weather.low)); font.family: ch.pix; font.pixelSize: root.fs(20); color: ch.bg }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.go("weather") } }
            }
        }

        // ── status line ──
        Item {
            id: st
            x: 18; y: 296; width: 838; height: 52
            Item { id: batt; y: 6; width: 238; height: 40
                Rectangle { x: 0; y: 6; width: 76; height: 28; color: "transparent"; border.width: 3; border.color: ch.ink }
                Rectangle { x: 76; y: 14; width: 6; height: 12; color: ch.ink }
                Row { x: 6; y: 12; spacing: 3
                    Repeater { model: 8; Rectangle { width: 6; height: 16; color: sys.battery >= 0 && sys.battery > index * 12.5 ? ch.ink : ch.bg; border.width: 1; border.color: ch.dim } } }
                Text { x: 94; anchors.verticalCenter: parent.verticalCenter; text: sys.battery >= 0 ? sys.battery + "%" + (sys.charging ? "+" : "") : "--"; font.family: ch.pixB; font.pixelSize: root.fs(24); color: ch.ink }
                Text { x: 168; visible: sys.marker >= 0; anchors.verticalCenter: parent.verticalCenter; text: root.t("PEN %1%", sys.marker); font.family: ch.pix; font.pixelSize: root.fs(20); color: ch.ink }
            }
            Rectangle { id: net; anchors.right: parent.right; width: 330; height: 44; y: 4
                color: browser.portal ? ch.ink : ch.bg; border.width: 3; border.color: ch.ink
                Text { anchors.centerIn: parent; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                       text: browser.portal ? root.t("WI-FI NEEDS LOGIN >") : online ? root.t("ONLINE") : root.t("OFFLINE")
                       font.family: ch.pixB; font.pixelSize: root.fs(browser.portal ? 20 : 24); color: browser.portal ? ch.bg : ch.ink }
                MouseArea { enabled: browser.portal; anchors.fill: parent; anchors.margins: -10; onClicked: root.openBrowser("portal") }
            }
        }

        // ── front light ──
        Item {
            x: 18; y: 362; width: 838; height: 64; visible: sys.light >= 0
            Text { id: lt; anchors.verticalCenter: parent.verticalCenter; text: root.t("LIGHT"); font.family: ch.pixB; font.pixelSize: root.fs(22); color: ch.ink }
            Row { x: 110; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                Repeater { model: 10
                    Rectangle { width: 54; height: 54; color: sys.light >= (index + 1) * 10 - 5 ? ch.ink : ch.bg; border.width: 3; border.color: ch.ink
                        MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: { root.touch(); sys.light = (index + 1) * 10 } } } } }
            Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 78; height: 54
                color: sys.light === 0 ? ch.ink : ch.bg; border.width: 3; border.color: ch.ink
                Text { anchors.centerIn: parent; text: root.t("OFF"); font.family: ch.pixB; font.pixelSize: root.fs(20); color: sys.light === 0 ? ch.bg : ch.ink }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } } }
        }

        // ── launcher grid ──
        Grid {
            x: 18; y: pg.gridY; columns: 3; columnSpacing: 0; rowSpacing: 0
            Repeater { model: root.homeApps
                Item { width: 838 / 3; height: 146
                    PixelIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 2; cell: 6; key: IC.pick(modelData.label, modelData.page); ink: ch.ink }
                    Text { y: 100; width: parent.width - 12; x: 6; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                           text: root.t(modelData.label); font.family: ch.pixB; font.pixelSize: root.fs(21); color: ch.ink }
                    Text { y: 126; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "0" + (index + 1); font.family: ch.pix; font.pixelSize: root.fs(18); color: ch.dim }
                    MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
                }
            }
        }

        // ── information panels: the two picked in Settings > Home screen ──
        // "models" shows the headlines and "nearby112" the today panel here
        Info { visible: pg.topMode !== ""; mode: pg.topMode; x: 18; y: pg.infoTop; width: 838; height: pg.topH; onOpened: pg.openFor(mode) }
        Info { visible: pg.botMode !== ""; mode: pg.botMode; x: 18; y: pg.infoTop + (pg.topMode === "" ? 0 : pg.topH + 14); width: 838; height: pg.botH; onOpened: pg.openFor(mode) }
    }
}
