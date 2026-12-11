import QtQuick
import "CellRulesLib.js" as C
Item {
    id: cr
    readonly property int w: 142          // cells across (852 px at 6 px a cell)
    readonly property int h: 150          // rows per page
    readonly property int cs: 6           // cell size in px
    property int rule: 30
    property int seedMode: 0              // 0 = single cell, 1 = random row
    property var page: []                 // rows of the current page, top to bottom
    property int pages: 1
    readonly property var presets: [[30, "chaotic, a common random source"], [90, "Sierpinski triangle"], [110, "complex, can compute"], [184, "traffic jams"]]
    // t: "chaotic, a common random source"  // t: "Sierpinski triangle"  // t: "complex, can compute"  // t: "traffic jams"
    readonly property string note: {
        for (var i = 0; i < presets.length; i++) if (presets[i][0] === rule) return presets[i][1]
        return ""
    }

    function save() { sys.writeData("cellrules", JSON.stringify({ rule: rule, seedMode: seedMode })) }
    function seedRow() {
        var s = []
        for (var x = 0; x < w; x++)
            s.push(seedMode === 0 ? (x === Math.floor(w / 2) ? 1 : 0) : (Math.random() < 0.5 ? 1 : 0))
        return s
    }
    function restart() {
        page = C.generate(seedRow(), rule, h)
        pages = 1
        cv.requestPaint()
    }
    function nextPage() {
        var last = page[page.length - 1], more = [], cur = last
        for (var i = 0; i < h; i++) { cur = C.nextRow(cur, rule); more.push(cur) }
        page = more
        pages++
        cv.requestPaint()
    }
    function setRule(v) {
        rule = Math.max(0, Math.min(255, v))
        save(); restart()
    }
    Component.onCompleted: {
        try {
            var d = JSON.parse(sys.readData("cellrules") || "{}")
            if (d.rule !== undefined) rule = d.rule
            if (d.seedMode !== undefined) seedMode = d.seedMode
        } catch (e) {}
        restart()
    }

    AppHeader { id: hd; title: root.t("Cell Rules"); note: root.t("RULE %1", cr.rule) }
    Serif { id: info; anchors.top: hd.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(32); color: "#444"
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22
            text: root.t("Rule %1", cr.rule) + "  " + C.bits(cr.rule) + (cr.note ? "  ·  " + root.t(cr.note) : "") }
    Rectangle {
        id: frame; anchors.top: info.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
        width: cr.w * cr.cs + 4; height: cr.h * cr.cs + 4; color: "white"; border.width: 2; border.color: "#bbb"
        Canvas {
            id: cv; x: 2; y: 2; width: cr.w * cr.cs; height: cr.h * cr.cs
            onPaint: {
                var ctx = getContext("2d")
                ctx.fillStyle = "#ffffff"; ctx.fillRect(0, 0, width, height)
                var rows = cr.page
                for (var y = 0; y < rows.length; y++) {
                    var row = rows[y]
                    ctx.fillStyle = (y === 0 && cr.pages === 1) ? "#d4141c" : "#111111"
                    for (var x = 0; x < row.length; x++) if (row[x]) ctx.fillRect(x * cr.cs, y * cr.cs, cr.cs, cr.cs)
                }
            }
        }
    }
    Serif { id: pg; anchors.top: frame.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#666"
            text: root.t("Each row is one generation. Page %1, red row is the start.", cr.pages) }
    Row {
        id: r1; anchors.top: pg.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 16
        Btn { width: 200; label: "- 1"; size: 36; onClicked: cr.setRule(cr.rule - 1) }
        Btn { width: 200; label: "+ 1"; size: 36; onClicked: cr.setRule(cr.rule + 1) }
        Btn { width: 200; label: root.t("Random"); size: 36; onClicked: cr.setRule(Math.floor(Math.random() * 256)) }
        Btn { width: 200; label: cr.seedMode === 0 ? root.t("1 cell") : root.t("Random"); size: 36
              onClicked: { cr.seedMode = 1 - cr.seedMode; cr.save(); cr.restart() } }
    }
    Row {
        id: r2; anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 16
        Repeater {
            model: cr.presets.length
            Btn { width: 200; label: root.t("Rule %1", cr.presets[index][0]); size: 36; filled: cr.rule === cr.presets[index][0]
                  onClicked: cr.setRule(cr.presets[index][0]) }
        }
    }
    Btn { anchors.bottom: parent.bottom; width: 858; label: root.t("Next page ›"); size: 36; onClicked: cr.nextPage() }
}
