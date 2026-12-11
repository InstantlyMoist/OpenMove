import QtQuick
Item {
    id: od
    property int pageNo: 0
    readonly property string mmdd: root.fmtDate(root.now, "MM/dd")
    property int tab: 0
    readonly property var tabs: [[root.t("Highlights"), "selected"], [root.t("Events"), "events"], [root.t("Births"), "births"], [root.t("Deaths"), "deaths"], [root.t("Holidays"), "holidays"]]
    readonly property var events: {
        var d = feed.data, k = tabs[tab][1]; if (!d || !d[k]) return []
        var l = d[k].slice()
        if (k !== "holidays") l.sort(function(a, b) { return a.year - b.year })
        return l
    }
    readonly property int per: 6
    Net { id: feed; url: "https://api.wikimedia.org/feed/v1/wikipedia/en/onthisday/all/" + od.mmdd; cacheName: "onthisday_all_" + od.mmdd.replace("/", "") }
    Component.onCompleted: feed.load()
    AppHeader { id: hd; title: root.t("On This Day"); note: root.fmtDate(root.now, root.setting("region.dateFormat", "dmy") === "mdy" ? "MMMM d" : "d MMMM").toUpperCase() }
    Serif { visible: od.events.length === 0; anchors.top: tabRow.bottom; anchors.topMargin: 60; color: "#777"
            text: feed.status === "error" ? root.t("Couldn't reach Wikipedia.") : feed.status === "ok" || feed.status === "cached" ? root.t("Nothing listed for this tab.") : root.t("Loading…") }
    Row {
        id: tabRow; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 8
        Repeater { model: od.tabs
            Btn { width: (858 - 32) / 5; height: 70; size: 22; label: modelData[0]; filled: od.tab === index; onClicked: { od.tab = index; od.pageNo = 0 } } }
    }
    Column {
        anchors.top: tabRow.bottom; anchors.topMargin: 14
        Repeater {
            model: od.events.slice(od.pageNo * od.per, od.pageNo * od.per + od.per)
            Item {
                width: 858; height: Math.max(150, body.height + 40)
                Rectangle { width: parent.width; height: index === 0 ? 3 : 1; color: index === 0 ? "black" : "#ccc" }
                Text { y: 20; width: 170; text: modelData.year !== undefined ? modelData.year : "·"; font.family: root.serif; font.pixelSize: root.fs(60); font.weight: Font.DemiBold; color: root.accent }
                Serif { id: body; x: 180; y: 24; width: 858 - 180; wrapMode: Text.WordWrap; font.pixelSize: root.fs(31); lineHeight: 1.05
                        text: modelData.text; maximumLineCount: 5; elide: Text.ElideRight }
            }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 274; label: root.t("‹ Earlier"); dim: od.pageNo === 0; onClicked: if (od.pageNo > 0) od.pageNo-- }
        Caps { width: 274; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; color: "#777"
               text: od.events.length ? (od.pageNo + 1) + " / " + Math.ceil(od.events.length / od.per) : "" }
        Btn { width: 274; label: root.t("Later ›"); dim: (od.pageNo + 1) * od.per >= od.events.length
              onClicked: if ((od.pageNo + 1) * od.per < od.events.length) od.pageNo++ }
    }
}
