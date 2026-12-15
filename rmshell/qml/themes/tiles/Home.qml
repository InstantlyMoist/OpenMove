import QtQuick
Item {
    id: page
    anchors.fill: parent
    readonly property int m: 40
    readonly property int u: 208
    readonly property int g: 14
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    readonly property var wx: live.weather
    readonly property bool haveTemp: wx !== undefined && wx !== null && wx.temp !== undefined
    readonly property var headline: root.newsData && root.newsData.length > 0 ? root.newsData[0] : null
    readonly property string thin: root.sans
    function cx(c) { return m + c * (u + g) }
    // the two home panels chosen in Settings > Home screen: "models" shows headlines and "nearby112" shows today, as in the Space and Plants themes
    readonly property string topMode: root.homeTop === "none" ? "" : root.homeTop === "forecast" || root.homeTop === "notebooks" ? root.homeTop : "headlines"
    readonly property string botMode: root.homeBottom === "none" ? "" : root.homeBottom === "notebooks" ? "notebooks" : "today"
    readonly property int panels: (topMode !== "" ? 1 : 0) + (botMode !== "" ? 1 : 0)
    // tile height of the favourites: shrinks when both panels are on, grows when neither is
    readonly property int fh: panels === 2 ? 148 : panels === 1 ? u : 296
    readonly property int favY: 1568 - 3 * (fh + g)
    readonly property int topH: panels === 2 ? 168 : favY - g - 638
    function icon(page) {
        if (page === "sleep") return "icons/sleep.svg"
        var map = { notes: "notes", news: "news", weather: "weather", calendar: "calendar", timer: "timer", sudoku: "sudoku", calc: "calc", system: "system", apps: "apps" }
        return map[page] ? "icons/" + map[page] + ".svg" : "icons/star.svg"
    }
    Rectangle { anchors.fill: parent; color: "#101010" }

    // greeting + status
    Column {
        x: page.m; y: 40; width: 560; spacing: 0
        Text {
            text: { var h = root.now.getHours(); return h < 5 ? root.t("Good night") : h < 12 ? root.t("Good morning") : h < 18 ? root.t("Good afternoon") : root.t("Good evening") }
            font.family: page.thin; font.weight: Font.Thin; font.pixelSize: root.fs(56); color: "white"
        }
    }
    Rectangle {
        id: status
        anchors.right: parent.right; anchors.rightMargin: page.m; y: 52; height: 72; radius: 0
        width: Math.max(220, stxt.implicitWidth + 96)
        color: browser.portal ? "#e65100" : page.online ? "#00897b" : "#444"
        Image { x: 18; anchors.verticalCenter: parent.verticalCenter; source: "icons/wifi.svg"; width: 40; height: 40; sourceSize: Qt.size(80, 80) }
        Text { id: stxt; x: 70; anchors.verticalCenter: parent.verticalCenter
               text: browser.portal ? root.t("Wi-Fi needs login") : page.online ? root.t("online") : root.t("offline")
               font.family: page.thin; font.weight: Font.Normal; font.pixelSize: root.fs(24); color: "white" }
        MouseArea { enabled: browser.portal; anchors.fill: parent; onClicked: root.openBrowser("portal") }
    }

    // clock tile
    Rectangle {
        x: page.m; y: 148; width: 874; height: 262; color: "#1f4fd8"
        Text { x: 30; y: -22; width: 820; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 50; text: root.clock(root.now); font.family: page.thin; font.weight: Font.Thin; font.pixelSize: root.fs(200, true); color: "white" }
        Text { x: 36; y: 204; text: root.longDate(root.now); font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(32); color: "white"; width: 800; elide: Text.ElideRight }
    }

    // weather (wide), battery, light
    Rectangle {
        x: page.cx(0); y: 424; width: page.u * 2 + page.g; height: page.u; color: "#00897b"
        Image { x: 28; y: 28; width: 56; height: 56; source: "icons/weather.svg"; sourceSize: Qt.size(112, 112) }
        Text { x: 28; y: 92; text: page.wx && page.wx.text ? root.t(page.wx.text) : root.t("weather"); font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(24); color: "white"; width: 200; elide: Text.ElideRight }
        Text { x: 28; y: 126; visible: page.haveTemp && page.wx.high !== undefined
               text: page.haveTemp && page.wx.high !== undefined ? root.t("H %1  L %2", root.temp(page.wx.high), root.temp(page.wx.low)) : ""
               font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(22); color: "#d7f2ee" }
        Text { anchors.right: parent.right; anchors.rightMargin: 24; y: 6; text: page.haveTemp ? root.temp(page.wx.temp) : "--"
               font.family: page.thin; font.weight: Font.Thin; font.pixelSize: root.fs(130); color: "white" }
        MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
    }
    Rectangle {
        x: page.cx(2); y: 424; width: page.u; height: page.u; color: sys.battery >= 0 && sys.battery <= 20 ? "#c62828" : "#c2185b"
        Image { x: 24; y: 24; width: 48; height: 48; source: "icons/battery.svg"; sourceSize: Qt.size(96, 96) }
        Text { x: 22; y: 72; text: sys.battery >= 0 ? sys.battery + "%" : "--"; font.family: page.thin; font.weight: Font.Thin; font.pixelSize: root.fs(62); color: "white" }
        Text { x: 24; y: 150; width: 170; elide: Text.ElideRight
               text: sys.charging ? root.t("charging") : root.t("battery"); font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(22); color: "white" }
        Text { x: 24; y: 174; visible: sys.marker >= 0; text: root.t("pen %1%", sys.marker); font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(20); color: "#fbd0e1" }
    }
    Rectangle {
        x: page.cx(3); y: 424; width: page.u; height: page.u; color: "#e65100"
        Image { x: 24; y: 18; width: 44; height: 44; source: "icons/bulb.svg"; sourceSize: Qt.size(88, 88) }
        Text { x: 70; y: 14; text: sys.light >= 0 ? sys.light + "%" : "--"; font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(40); color: "white" }
        Row {
            x: 18; y: 76; spacing: 8
            Repeater {
                model: 5
                Rectangle {
                    width: 28; height: 64; color: sys.light >= (index + 1) * 20 - 10 ? "white" : "#a63c00"
                    MouseArea { anchors.fill: parent; anchors.margins: -2; onClicked: { root.touch(); sys.light = (index + 1) * 20 } }
                }
            }
        }
        Item {
            x: 0; y: 146; width: parent.width; height: 62
            Text { anchors.centerIn: parent; text: root.t("off"); font.family: page.thin; font.weight: Font.Normal; font.pixelSize: root.fs(24); color: "white" }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } }
        }
    }

    // panel tiles (headlines, forecast, notebooks, today)
    TilePanel { id: topT; visible: page.topMode !== ""; mode: page.topMode || "headlines"; thin: page.thin
                x: page.m; y: 638; width: 874; height: page.topH }
    TilePanel { id: botT; visible: page.botMode !== ""; mode: page.botMode || "today"; thin: page.thin
                x: page.m; y: page.topMode !== "" ? 638 + page.topH + page.g : 638; width: 874
                height: page.favY - page.g - y }

    // favourites: wide, square, square / square, square, wide / wide, square, square
    Repeater {
        model: root.homeApps
        Rectangle {
            readonly property var slots: [[0, 0, 2], [2, 0, 1], [3, 0, 1], [0, 1, 1], [1, 1, 1], [2, 1, 2], [0, 2, 2], [2, 2, 1], [3, 2, 1]]
            readonly property var s: slots[index]
            readonly property var cols: ["#c2185b", "#5a9a00", "#6a1b9a", "#00897b", "#e65100", "#1f4fd8", "#c62828", "#5a9a00", "#c2185b"]
            x: page.cx(s[0]); y: page.favY + s[1] * (page.fh + page.g)
            width: s[2] * page.u + (s[2] - 1) * page.g; height: page.fh
            color: cols[index]
            Image { x: 24; y: 24; width: 56; height: 56; source: page.icon(modelData.page); sourceSize: Qt.size(112, 112) }
            Text { x: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; width: parent.width - 40; elide: Text.ElideRight
                   text: root.t(modelData.label).toLowerCase(); font.family: page.thin; font.weight: Font.Light; font.pixelSize: root.fs(34); color: "white" }
            MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
        }
    }

    // all apps
    Rectangle {
        x: page.m; y: page.favY + 3 * (page.fh + page.g); width: 874; height: 1656 - y; color: "#f2f2f2"
        Text { x: 30; anchors.verticalCenter: parent.verticalCenter; text: root.t("all apps"); font.family: page.thin; font.weight: Font.Thin; font.pixelSize: root.fs(56); color: "#101010" }
        Image { anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; source: "icons/arrow-dark.svg"; sourceSize: Qt.size(112, 112) }
        MouseArea { anchors.fill: parent; onClicked: root.go("apps") }
    }
}
