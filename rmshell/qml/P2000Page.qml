import QtQuick
Item {
    id: pp
    property int pageNo: 0
    readonly property int perPage: 6
    readonly property int pages: Math.max(1, Math.ceil(live.p2000.length / perPage))
    onPagesChanged: if (pageNo > pages - 1) pageNo = pages - 1
    Header { id: ph; title: "112 Nearby" }
    Text { id: pst; anchors.top: ph.bottom; anchors.topMargin: 6; text: live.p2000Status; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555" }
    Column {
        anchors.top: pst.bottom; anchors.topMargin: 24; spacing: 22
        Text { visible: live.p2000.length === 0; text: "No alerts within range yet."; font.family: root.sans; font.pixelSize: root.fs(30) }
        Repeater {
            model: live.p2000.slice(pp.pageNo * pp.perPage, (pp.pageNo + 1) * pp.perPage)
            P2000Row { alert: modelData; lines: 3 }
        }
    }
    Row {
        anchors.bottom: parent.bottom; spacing: 22
        Button { label: "‹ Prev"; width: 260; onClicked: pp.pageNo = Math.max(0, pp.pageNo - 1) }
        Text { text: (pp.pageNo + 1) + " / " + pp.pages; font.family: root.sans; font.pixelSize: root.fs(32); width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
        Button { label: "Next ›"; width: 260; onClicked: pp.pageNo = Math.min(pp.pages - 1, pp.pageNo + 1) }
    }
}
