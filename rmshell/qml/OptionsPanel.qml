import QtQuick
// In-game options: a white panel over the game with SetChoice / SetToggle rows, split into pages when they don't fit,
// and a Done button. Put it last in the game so it covers the board, below the header:
//   OptionsPanel { id: opts; y: hd.y + hd.height; onClosed: game.resume()
//       SetChoice { label: root.t("SIZE"); path: "games.loop.size"; dflt: 7; note: root.t("From the next game.") ... }
//       SetToggle { ... } }
//   Btn { label: root.t("Options"); onClicked: opts.show() }
// The panel sets the rows' `visible` for paging, so rows can't have their own `visible`.
// While `shown` is true the game should not move by itself (computer turns, auto steps).
Rectangle {
    id: op
    default property alias rows: col.data
    readonly property bool shown: visible
    property int pageNo: 0
    property var starts: [0]                  // index of the first row on each page
    signal closed
    function show() { pageNo = 0; visible = true; paginate() }
    function hide() { visible = false; closed() }
    function paginate() {
        var kids = col.children, room = bar.y - col.y - 20, used = 0, s = [0]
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
    visible: false; width: 858; height: parent.height - y; color: "white"; z: 900
    MouseArea { anchors.fill: parent }                     // the game below doesn't get taps
    Caps { id: title; y: 6; font.pixelSize: root.fs(22)
           text: op.starts.length > 1 ? root.t("OPTIONS · %1 OF %2", op.pageNo + 1, op.starts.length) : root.t("OPTIONS") }
    Column { id: col; y: title.y + title.height + 20; width: 858; spacing: 18 }
    Row {
        id: bar; y: op.height - height - 10; spacing: 18
        Btn { visible: op.starts.length > 1; width: 200; label: root.t("‹ Prev"); dim: op.pageNo === 0
              onClicked: if (op.pageNo > 0) op.pageNo-- }
        Btn { visible: op.starts.length > 1; width: 200; label: root.t("Next ›"); dim: op.pageNo === op.starts.length - 1
              onClicked: if (op.pageNo < op.starts.length - 1) op.pageNo++ }
        Btn { width: op.starts.length > 1 ? 404 : 858; label: root.t("Done"); filled: true; onClicked: op.hide() }
    }
}
