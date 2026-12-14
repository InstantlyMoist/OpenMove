import QtQuick
// A column of rows (SetToggle, SetChoice, …) that splits into pages when it is taller than the room it has, with
// ‹ Prev / Next › at the bottom. E-ink pages instead of scrolling. Give it a height:
//   PagedRows { y: tabs.height + 22; height: parent.height - y
//       SetToggle { ... }  SetChoice { ... } }
// It sets the rows' `visible` for paging, so rows can't have their own `visible`.
Item {
    id: pr
    default property alias rows: col.data
    property int pageNo: 0
    property var starts: [0]                  // index of the first row on each page
    width: 858
    function paginate() {
        var kids = col.children, room = bar.y - 20, used = 0, s = [0]
        for (var i = 0; i < kids.length; i++) {
            if (used > 0 && used + kids[i].height > room) { s.push(i); used = 0 }
            used += kids[i].height + col.spacing
        }
        starts = s
        pageNo = Math.min(pageNo, s.length - 1)
        showPage()
    }
    function showPage() {
        var a = starts[pageNo], b = pageNo + 1 < starts.length ? starts[pageNo + 1] : col.children.length
        for (var i = 0; i < col.children.length; i++) col.children[i].visible = i >= a && i < b
    }
    onPageNoChanged: showPage()
    onHeightChanged: paginate()
    onVisibleChanged: if (visible) paginate()
    Component.onCompleted: paginate()
    Column { id: col; width: parent.width; spacing: 20 }
    Row {
        id: bar; y: pr.height - height; spacing: 18; visible: pr.starts.length > 1
        Btn { width: 200; height: 80; size: 26; label: root.t("‹ Prev"); dim: pr.pageNo === 0; onClicked: if (pr.pageNo > 0) pr.pageNo-- }
        Serif { width: 422; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                font.pixelSize: root.fs(26); color: "#666"; text: root.t("Page %1 of %2", pr.pageNo + 1, pr.starts.length) }
        Btn { width: 200; height: 80; size: 26; label: root.t("Next ›"); dim: pr.pageNo === pr.starts.length - 1
              onClicked: if (pr.pageNo < pr.starts.length - 1) pr.pageNo++ }
    }
}
