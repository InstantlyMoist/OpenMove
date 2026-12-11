import QtQuick
Item {
    id: pg
    anchors.fill: parent
    readonly property string ff: root.sans
    readonly property var icoCols: ["#e0452f", "#2f8de0", "#37a526", "#f0a21b", "#8a4fc4", "#17a2a8", "#d9459a", "#5a6b7a", "#c46a1a"]
    readonly property int rowH: 66
    readonly property int perPage: 20
    property int page: 0
    property var flat: build(root.appsTab)
    property var pages: paginate(flat)
    onFlatChanged: page = 0
    Connections { target: root; function onAppsTabChanged() { pg.page = 0 } }

    function build(tab) {
        var out = [], ci = 0
        root.appTabs[tab][1].forEach(function (sec) {
            var apps = sec[1].filter(function (a) { return !root.appHidden(a[1]) })
            if (apps.length === 0) return
            out.push({ h: true, label: root.t(sec[0]) })
            apps.forEach(function (a) { out.push({ h: false, label: root.t(a[0]), page: a[1], c: ci++ }) })
        })
        return out
    }
    function paginate(f) {
        var res = [], cur = []
        for (var i = 0; i < f.length; i++) {
            if (cur.length >= perPage || (f[i].h && cur.length >= perPage - 2)) { res.push(cur); cur = [] }
            cur.push(f[i])
        }
        if (cur.length) res.push(cur)
        return res.length ? res : [[]]
    }

    Rectangle { anchors.fill: parent; color: "#d4e4f9" }

    // header band
    Rectangle { x: 0; y: 0; width: 954; height: 120
        gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 0.5; color: "#1f6fe0" } GradientStop { position: 1; color: "#0a56c8" } }
        Rectangle { x: 40; y: 24; width: 72; height: 72; radius: 36; color: "white"; border.width: 4; border.color: "#ffd84a"
            Rectangle { x: 20; y: 12; width: 32; height: 32; radius: 16; color: "#37a526" }
            Rectangle { x: 12; y: 40; width: 48; height: 26; radius: 13; color: "#2f8de0" } }
        Text { x: 132; height: 120; verticalAlignment: Text.AlignVCenter; text: root.t("All Programs"); color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(48); style: Text.Raised; styleColor: "#073a90" }
        Rectangle { x: 750; y: 28; width: 164; height: 64; radius: 12; color: "#d8412b"; border.width: 3; border.color: "white"
            Text { anchors.centerIn: parent; text: root.t("Close") + "  ×"; color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(28) }
            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.go("home") } }
    }

    // tabs column
    Rectangle { x: 0; y: 120; width: 250; height: 1488; color: "white" }
    Rectangle { x: 250; y: 120; width: 3; height: 1488; color: "#9ec0ee" }
    Column { x: 0; y: 120; width: 250
        Repeater { model: root.appTabs
            Rectangle { width: 250; height: 104; color: root.appsTab === index ? "#1f6fe0" : "white"
                Rectangle { x: 18; y: 28; width: 48; height: 48; radius: 10; color: root.appsTab === index ? "white" : pg.icoCols[index % 9]
                    Text { anchors.centerIn: parent; text: root.t(modelData[0]).charAt(0); color: root.appsTab === index ? "#1f6fe0" : "white"; font.bold: true; font.pixelSize: root.fs(28); font.family: pg.ff } }
                Text { x: 80; width: 160; height: 104; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t(modelData[0]); color: root.appsTab === index ? "white" : "#12233d"; font.family: pg.ff; font.pixelSize: root.fs(30); font.weight: Font.DemiBold }
                Rectangle { x: 0; y: 103; width: 250; height: 1; color: "#dbe6f5" }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index } } } }

    Item { x: 0; y: 760; width: 250; height: 848; clip: true
        Image { x: -352; y: -760; source: "wallpaper.svg" } }
    Rectangle { x: 250; y: 120; width: 3; height: 1488; color: "#9ec0ee" }
    // list
    Column { x: 270; y: 132; width: 664
        Repeater { model: pg.pages[Math.min(pg.page, pg.pages.length - 1)]
            Item { width: 664; height: pg.rowH
                Rectangle { visible: modelData.h; x: 0; y: 10; width: 664; height: pg.rowH - 14; radius: 10
                    gradient: Gradient { GradientStop { position: 0; color: "#7db8f5" } GradientStop { position: 1; color: "#4a96ec" } }
                    Text { x: 18; height: parent.height; verticalAlignment: Text.AlignVCenter; text: modelData.label; color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(28); style: Text.Raised; styleColor: "#1f5fb8" } }
                Rectangle { visible: !modelData.h; x: 0; y: 2; width: 664; height: pg.rowH - 4; radius: 10; color: "white"
                    Rectangle { x: 16; y: 8; width: 42; height: 42; radius: 9; color: pg.icoCols[(modelData.c || 0) % 9]
                        Text { anchors.centerIn: parent; text: modelData.label ? modelData.label.charAt(0) : ""; color: "white"; font.bold: true; font.pixelSize: root.fs(24); font.family: pg.ff } }
                    Text { x: 76; width: 560; height: parent.height; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: modelData.label; color: "#12233d"; font.family: pg.ff; font.pixelSize: root.fs(28); font.weight: Font.DemiBold }
                    Text { x: 620; height: parent.height; verticalAlignment: Text.AlignVCenter; text: ">"; color: "#7aa5dc"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(26) }
                    MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) } }
            } } }

    // pager
    Row { x: 270; y: 1518; spacing: 14; visible: pg.pages.length > 1
        Rectangle { width: 170; height: 72; radius: 12; color: pg.page > 0 ? "#0a56c8" : "#a9c3e6"
            Text { anchors.centerIn: parent; text: "<  " + root.t("Prev"); color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(28) }
            MouseArea { anchors.fill: parent; onClicked: if (pg.page > 0) pg.page-- } }
        Rectangle { width: 296; height: 72; color: "transparent"
            Text { anchors.centerIn: parent; text: root.t("Page %1 of %2", pg.page + 1, pg.pages.length); color: "#0a3f9e"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(26) } }
        Rectangle { width: 170; height: 72; radius: 12; color: pg.page < pg.pages.length - 1 ? "#0a56c8" : "#a9c3e6"
            Text { anchors.centerIn: parent; text: root.t("Next") + "  >"; color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(28) }
            MouseArea { anchors.fill: parent; onClicked: if (pg.page < pg.pages.length - 1) pg.page++ } } }

    // taskbar (start = home)
    Rectangle { x: 0; y: 1608; width: 954; height: 88
        gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 0.12; color: "#2a78e8" } GradientStop { position: 1; color: "#0a4fc0" } }
        Rectangle { x: 0; y: 0; width: 226; height: 88; radius: 24
            gradient: Gradient { GradientStop { position: 0; color: "#6bd04a" } GradientStop { position: 0.5; color: "#35a01f" } GradientStop { position: 1; color: "#26800f" } }
            Rectangle { x: 0; y: 0; width: 30; height: 30; color: "#6bd04a" }
            Rectangle { x: 20; y: 22; width: 44; height: 44; radius: 22; color: "white"
                Rectangle { x: 12; y: 12; width: 20; height: 20; radius: 10; color: "#35a01f" } }
            Text { x: 80; height: 88; verticalAlignment: Text.AlignVCenter; text: root.t("start"); color: "white"; font.family: pg.ff; font.italic: true; font.bold: true; font.pixelSize: root.fs(44); style: Text.Raised; styleColor: "#1f6d0e" }
            MouseArea { anchors.fill: parent; onClicked: root.go("home") } }
        Rectangle { x: 560; y: 0; width: 394; height: 88; color: "#1c8fe6"; border.width: 2; border.color: "#0a56c8"
            Text { anchors.centerIn: parent; text: root.clock(root.now) + (sys.battery >= 0 ? "   " + sys.battery + "%" : ""); color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(32) } }
        Text { x: 250; width: 290; height: 88; verticalAlignment: Text.AlignVCenter; text: root.t("All Programs"); color: "white"; font.family: pg.ff; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; opacity: 0.9 }
    }
}
