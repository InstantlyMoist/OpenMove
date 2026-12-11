import QtQuick
import "SpaceLib.js" as SL
Item {
    id: sl
    property int page: 0                                 // list page (4 launches)
    property int sel: -1                                 // index into launches when a launch is open
    readonly property var launches: SL.parse(feed.data)
    readonly property int pages: Math.max(1, Math.ceil(launches.length / 4))
    onPagesChanged: if (page > pages - 1) page = pages - 1
    readonly property var rows: launches.slice(page * 4, page * 4 + 4)
    readonly property var chosen: sel >= 0 && sel < launches.length ? launches[sel] : null
    readonly property var toneColors: ({ go: "#178a3c", tbd: "#e09a00", other: "#777" })

    // SL.when with day and month names in the chosen language (English: exactly SL.when)
    function when(iso) {
        var df = root.setting("region.dateFormat", "dmy"), s = SL.when(iso, root.clock24, df)
        if (i18n.lang === "en" || s === "") return s
        var d = new Date(iso)
        return root.fmtDate(d, df === "mdy" ? "ddd MMM d" : df === "ymd" ? "ddd yyyy-MM-dd" : "ddd d MMM") + "  ·  " + root.clock(d)
    }
    Net { id: feed; url: SL.URL; cacheName: "space_launches" }
    Component.onCompleted: feed.load()

    AppHeader { id: hd; title: root.t("Space Launches")
        note: sl.sel >= 0 ? root.t("UPCOMING LAUNCH") : feed.status === "cached" ? root.t("OFFLINE · SAVED LIST") : root.t("NEXT %1", sl.launches.length) }

    // ── list ──
    Item {
        anchors.fill: parent; visible: sl.sel < 0
        Row {
            id: lbar; y: hd.height + 12; anchors.left: parent.left; anchors.leftMargin: 30; anchors.right: parent.right; anchors.rightMargin: 30
            spacing: 20
            Caps { height: 84; verticalAlignment: Text.AlignVCenter; width: lbar.width - 320; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18)
                   text: feed.status === "loading" && !sl.launches.length ? root.t("LOADING LAUNCHES…") : feed.status === "error" && !sl.launches.length ? root.t("COULD NOT REACH THE LAUNCH LIBRARY") : root.t("UPDATES EVERY MINUTE") }
            Btn { width: 300; height: 84; size: 28; label: root.t("Refresh"); onClicked: feed.load() }
        }
        Column {
            anchors.top: lbar.bottom; anchors.topMargin: 12; width: 858
            Repeater {
                model: sl.rows
                Item {
                    width: 858; height: 170
                    readonly property var ln: modelData
                    readonly property int idx: sl.page * 4 + index
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 36; y: 16; width: 560; spacing: 8
                        Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                               text: parent.parent.ln.name; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                               lineHeightMode: Text.FixedHeight; lineHeight: 40; height: 80 }
                        Caps { width: parent.width; elide: Text.ElideRight; color: "#555"; font.pixelSize: root.fs(18)
                               text: parent.parent.ln.provider.toUpperCase() }
                        Text { width: parent.width; elide: Text.ElideRight; color: "#666"; font.family: root.sans; font.pixelSize: root.fs(20)
                               text: parent.parent.ln.pad + (parent.parent.ln.location ? ", " + parent.parent.ln.location : "") } }
                    Column { x: 620; y: 22; width: 220; spacing: 10
                        Text { width: parent.width; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22; font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Bold
                               color: parent.parent.ln.tone === "go" ? root.green : "black"
                               text: root.t(SL.countdown(parent.parent.ln.net, root.now.getTime())) }
                        Caps { width: parent.width; horizontalAlignment: Text.AlignRight; color: "#666"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5; text: sl.when(parent.parent.ln.net) }
                        Rectangle { anchors.right: parent.right; width: chip.width + 24; height: 40; radius: 10; color: sl.toneColors[parent.parent.ln.tone] || "#777"
                            Text { id: chip; anchors.centerIn: parent; text: parent.parent.parent.ln.abbrev.toUpperCase(); color: "white"; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold } } }
                    MouseArea { anchors.fill: parent; onClicked: sl.sel = sl.page * 4 + index }
                }
            }
        }
        Serif { visible: sl.launches.length === 0 && feed.status !== "loading"; anchors.top: lbar.bottom; anchors.topMargin: 70
                anchors.horizontalCenter: parent.horizontalCenter; width: 720; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"
                text: root.t("No launches are saved yet. Tap Refresh when you are online.") }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: root.t("‹ Prev"); dim: sl.page === 0; onClicked: sl.page = Math.max(0, sl.page - 1) }
            Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 96; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: (sl.page + 1) + " / " + sl.pages }
            Btn { width: 260; label: root.t("Next ›"); dim: sl.page >= sl.pages - 1; onClicked: sl.page = Math.min(sl.pages - 1, sl.page + 1) }
        }
    }

    // ── one launch ──
    Item {
        anchors.fill: parent; visible: sl.chosen !== null
        Btn { id: dback; y: hd.height + 12; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: root.t("‹ Launches"); onClicked: sl.sel = -1 }
        Serif { id: dname; anchors.top: dback.bottom; anchors.topMargin: 22; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font.pixelSize: root.fs(46); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 50
                text: sl.chosen ? sl.chosen.name : "" }
        Text { id: dcount; anchors.top: dname.bottom; anchors.topMargin: 16; anchors.left: parent.left; anchors.leftMargin: 40
               font.family: root.sans; font.pixelSize: root.fs(56); font.weight: Font.Bold
               color: sl.chosen && sl.chosen.tone === "go" ? root.green : "black"
               text: sl.chosen ? root.t(SL.countdown(sl.chosen.net, root.now.getTime())) : "" }
        Caps { id: dwhen; anchors.top: dcount.bottom; anchors.topMargin: 8; anchors.left: parent.left; anchors.leftMargin: 40; color: "#555"; font.pixelSize: root.fs(20)
               text: sl.chosen ? sl.when(sl.chosen.net) + "  ·  " + (sl.chosen.abbrev || "").toUpperCase() : "" }
        Text { id: dinfo; anchors.top: dwhen.bottom; anchors.topMargin: 20; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
               wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#333"; lineHeight: 1.2
               text: sl.chosen ? root.t("Rocket: %1", sl.chosen.provider) + "\n" + root.t("Pad: %1", sl.chosen.pad + (sl.chosen.location ? ", " + sl.chosen.location : "")) + (sl.chosen.mission ? "\n" + root.t("Mission: %1", sl.chosen.mission) : "") : "" }
        Rectangle { id: dsep; anchors.top: dinfo.bottom; anchors.topMargin: 18; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40; height: 2; color: "black" }
        Text { anchors.top: dsep.bottom; anchors.topMargin: 18; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
               anchors.bottom: parent.bottom; anchors.bottomMargin: 30; clip: true
               wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(30); lineHeightMode: Text.FixedHeight; lineHeight: 40
               text: sl.chosen ? (sl.chosen.desc ? (sl.chosen.desc.length > 900 ? sl.chosen.desc.slice(0, 900).replace(/\s+\S*$/, "") + "…" : sl.chosen.desc) : root.t("No mission description has been published for this launch yet.")) : "" }
    }
}
