import QtQuick
// Your recent reMarkable notebooks and documents. Tapping one opens it in the reMarkable app.
Item {
    id: nb
    property var docs: sys.recentDocuments(60)
    property int pg: 0
    readonly property int perPage: 6
    readonly property int pages: Math.max(1, Math.ceil(docs.length / perPage))
    function ago(ms) {
        var d = Math.floor((Date.now() - ms) / 86400000)
        return d <= 0 ? root.t("TODAY") : d === 1 ? root.t("YESTERDAY") : d < 30 ? root.t("%1 DAYS AGO", d) : root.shortDate(new Date(ms)).toUpperCase()
    }

    AppHeader { id: hd; title: root.t("Notebooks"); note: root.t("%1 RECENT", nb.docs.length) }

    Grid {
        anchors.top: hd.bottom; anchors.topMargin: 16
        columns: 2; spacing: 18
        Repeater {
            model: nb.docs.slice(nb.pg * nb.perPage, nb.pg * nb.perPage + nb.perPage)
            Item {
                width: 420; height: 420
                Rectangle { width: 420; height: 330; color: "#f1f1ee"; border.width: 1; border.color: "#bbb"
                    Image { anchors.fill: parent; anchors.margins: 2; fillMode: Image.PreserveAspectFit
                            sourceSize.width: 420; sourceSize.height: 330; asynchronous: true; cache: false
                            source: modelData.thumb ? "file://" + modelData.thumb : "" }
                    // t: "notebook"
                    // t: "pdf"
                    // t: "epub"
                    Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(root.t(modelData.type || "notes")); font.family: root.sans
                           font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 3; color: "#888" }
                }
                Text { y: 336; width: 420; elide: Text.ElideRight; text: modelData.name
                       font.family: root.serif; font.pixelSize: root.fs(30); font.weight: Font.DemiBold }
                Text { y: 380; width: 420; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 1; color: "#777"
                       text: (modelData.pages === 1 ? root.t("1 PAGE") : root.t("%1 PAGES", modelData.pages)) + "  ·  " + nb.ago(modelData.lastOpened) }
                MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
            }
        }
    }
    Text { visible: nb.docs.length === 0; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; wrapMode: Text.WordWrap
           font.family: root.serif; font.pixelSize: root.fs(34); color: "#777"; text: root.t("No notebooks found.") }

    Row {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; spacing: 24
        visible: nb.pages > 1
        Btn { label: root.t("‹ Prev"); dim: nb.pg === 0; onClicked: nb.pg = Math.max(0, nb.pg - 1) }
        Caps { width: 160; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               text: (nb.pg + 1) + " / " + nb.pages }
        Btn { label: root.t("Next ›"); dim: nb.pg >= nb.pages - 1; onClicked: nb.pg = Math.min(nb.pages - 1, nb.pg + 1) }
    }
}
