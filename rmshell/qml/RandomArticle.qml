import QtQuick
import "BooksLib.js" as B
Item {
    id: ra
    property string mode: "read"           // read | saved
    property var art: null                 // a saved article opened from the list (null = latest random one)
    property int pg: 0                     // page inside the article text
    property var favs: []                  // saved articles {title, description, extract}
    property int spage: 0                  // saved-list page (4 per page)
    readonly property var a: art ? art : (feed.data && feed.data.extract ? feed.data : null)
    readonly property var pages: a && a.extract ? B.paginate(a.extract, 1000) : []
    readonly property int spages: Math.max(1, Math.ceil(favs.length / 4))
    readonly property var srows: favs.slice(spage * 4, spage * 4 + 4)
    readonly property bool isFav: a !== null && favIndex(a.title) >= 0

    Net { id: feed; url: "https://en.wikipedia.org/api/rest_v1/page/random/summary"; cacheName: "random_article" }
    Component.onCompleted: { loadFavs(); feed.load() }
    onAChanged: pg = 0

    function favIndex(title) {
        for (var i = 0; i < favs.length; i++) if (favs[i].title === title) return i;
        return -1
    }
    function loadFavs() {
        try { var f = JSON.parse(sys.readData("random_favs") || "[]"); favs = Array.isArray(f) ? f : [] } catch (e) { favs = [] }
    }
    function saveFavs() { sys.writeData("random_favs", JSON.stringify(favs)) }
    function another() {
        art = null; mode = "read"; feed.status = "loading"; feed.load()
    }
    function toggleFav() {
        if (!a) return
        var i = favIndex(a.title)
        var f = favs.slice()
        if (i >= 0) f.splice(i, 1)
        else f.push({ title: a.title, description: a.description || "", extract: a.extract })
        favs = f; saveFavs()
    }
    function removeFav(i) {
        var f = favs.slice(); f.splice(i, 1); favs = f; saveFavs()
        if (spage >= spages) spage = Math.max(0, spages - 1)
    }

    AppHeader { id: hd; title: root.t("Random Article")
        note: ra.mode === "saved" ? root.t("SAVED · %1", ra.favs.length) : feed.status === "cached" ? root.t("OFFLINE · LAST ARTICLE") : root.t("WIKIPEDIA") }

    // ── reading ──
    Item {
        anchors.fill: parent; visible: ra.mode === "read"
        Row {
            id: rbar; y: hd.height + 12; anchors.horizontalCenter: parent.horizontalCenter; spacing: 16
            Btn { width: 300; height: 90; size: 30; label: root.t("Another"); filled: true; onClicked: ra.another() }
            Btn { width: 230; height: 90; size: 30; label: ra.isFav ? root.t("Saved") : root.t("Save"); dim: !ra.a; onClicked: ra.toggleFav() }
            Btn { width: 262; height: 90; size: 30; label: root.t("Saved list (%1)", ra.favs.length); onClicked: { ra.mode = "saved"; ra.spage = 0 } }
        }
        Serif { visible: ra.a === null; anchors.top: rbar.bottom; anchors.topMargin: 90; anchors.horizontalCenter: parent.horizontalCenter; width: 720
                wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"; font.pixelSize: root.fs(38)
                text: feed.status === "error" ? root.t("Could not reach Wikipedia, and no article is saved on the tablet yet.") : root.t("Finding a random article…") }
        Item {
            visible: ra.a !== null
            anchors.top: rbar.bottom; anchors.topMargin: 22; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
            anchors.bottom: rnav.top; anchors.bottomMargin: 16
            Serif { id: ttl; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                    font.pixelSize: root.fs(54); font.weight: Font.DemiBold; lineHeightMode: Text.FixedHeight; lineHeight: 58
                    text: ra.a ? ra.a.title : "" }
            Caps { id: dsc; anchors.top: ttl.bottom; anchors.topMargin: 8; width: parent.width; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(20)
                   text: ra.a && ra.a.description ? ra.a.description.toUpperCase() : "" }
            Text { id: body; anchors.top: dsc.bottom; anchors.topMargin: 22; width: parent.width; height: parent.height - dsc.y - dsc.height - 30
                   clip: true; wrapMode: Text.WordWrap; color: "black"; font.family: root.serif; font.pixelSize: root.fs(32)
                   lineHeightMode: Text.FixedHeight; lineHeight: 43
                   text: ra.pages.length ? ra.pages[ra.pg] : "" }
        }
        Row {
            id: rnav; anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 240; label: root.t("‹ Prev"); dim: ra.pg === 0; onClicked: ra.pg = Math.max(0, ra.pg - 1) }
            Caps { width: 280; horizontalAlignment: Text.AlignHCenter; height: 96; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: ra.pages.length > 1 ? root.t("PAGE %1 / %2", ra.pg + 1, ra.pages.length) : root.t("WIKIPEDIA · CC BY-SA") }
            Btn { width: 240; label: root.t("Next ›"); dim: ra.pg >= ra.pages.length - 1; onClicked: ra.pg = Math.min(ra.pages.length - 1, ra.pg + 1) }
        }
    }

    // ── saved articles ──
    Item {
        anchors.fill: parent; visible: ra.mode === "saved"
        Btn { id: sback; y: hd.height + 12; anchors.left: parent.left; anchors.leftMargin: 30; width: 260; height: 84; label: root.t("‹ Reading"); onClicked: ra.mode = "read" }
        Serif { visible: ra.favs.length === 0; anchors.top: sback.bottom; anchors.topMargin: 80; anchors.horizontalCenter: parent.horizontalCenter; width: 720
                wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"; font.pixelSize: root.fs(38)
                text: root.t("No saved articles yet. Tap Save on any article you want to keep.") }
        Column {
            anchors.top: sback.bottom; anchors.topMargin: 18; width: 858
            Repeater {
                model: ra.srows
                Item {
                    width: 858; height: 150
                    readonly property var f: modelData
                    readonly property int fi: ra.spage * 4 + index
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 40; y: 20; width: 600; spacing: 8
                        Serif { width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; text: parent.parent.f.title }
                        Caps { width: parent.width; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18); text: parent.parent.f.description.toUpperCase() } }
                    Btn { x: 668; y: 40; width: 170; height: 72; size: 24; label: root.t("Remove"); dim: true; onClicked: ra.removeFav(parent.fi) }
                    MouseArea { x: 0; y: 0; width: 640; height: parent.height; onClicked: { ra.art = parent.f; ra.mode = "read" } }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: root.t("‹ Prev"); dim: ra.spage === 0; onClicked: ra.spage = Math.max(0, ra.spage - 1) }
            Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 96; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: (ra.spage + 1) + " / " + ra.spages }
            Btn { width: 260; label: root.t("Next ›"); dim: ra.spage >= ra.spages - 1; onClicked: ra.spage = Math.min(ra.spages - 1, ra.spage + 1) }
        }
    }
}
