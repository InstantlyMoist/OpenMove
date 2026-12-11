import QtQuick
import "PeriodicTable.js" as PT
Item {
    id: pt
    readonly property var els: PT.table()
    property int cur: 0                // 0 = table view, else atomic number
    property string filt: ""
    readonly property var e: cur > 0 ? els[cur - 1] : null
    readonly property int cw: 47
    readonly property int ch: 56
    function cellX(c) { return 6 + (c.col - 1) * cw }
    function cellY(c) { return 8 + (c.row - 1) * (ch + 2) + (c.row >= 8 ? 20 : 0) }

    AppHeader { id: hd; title: root.t("Periodic Table"); note: cur > 0 ? root.t("ELEMENT %1", cur) : root.t("118 ELEMENTS") }

    // ---------- table view ----------
    Item {
        id: tv
        visible: pt.cur === 0
        anchors.top: hd.bottom; anchors.topMargin: 10
        width: 858; height: 1400
        Item {
            id: grid
            width: 858; height: 8 + 9 * (pt.ch + 2) + 24
            Repeater {
                model: pt.els
                Rectangle {
                    readonly property var el: modelData
                    x: pt.cellX(el); y: pt.cellY(el); width: pt.cw - 2; height: pt.ch
                    color: PT.CATS[el.cat].col
                    border.color: "black"; border.width: (pt.filt === "" || pt.filt === el.cat) ? 2 : 0
                    opacity: (pt.filt === "" || pt.filt === el.cat) ? 1 : 0.35
                    Text { x: 3; y: 1; text: el.z; font.family: root.sans; font.pixelSize: root.fs(16); color: "#333" }
                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 4; text: el.sym; font.family: root.serif; font.pixelSize: root.fs(26); font.weight: Font.Bold; color: "black" }
                    MouseArea { anchors.fill: parent; onClicked: pt.cur = el.z }
                }
            }
            Text { x: pt.cellX({col: 3}); y: pt.cellY({row: 6}); width: pt.cw - 2; height: pt.ch; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: "57–71"; font.family: root.sans; font.pixelSize: root.fs(16); color: "#555" }
            Text { x: pt.cellX({col: 3}); y: pt.cellY({row: 7}); width: pt.cw - 2; height: pt.ch; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: "89–103"; font.family: root.sans; font.pixelSize: root.fs(16); color: "#555" }
            Text { x: pt.cellX({col: 3}); y: pt.cellY({row: 1}); width: 6 * pt.cw; height: 3 * pt.ch + 10; wrapMode: Text.WordWrap; lineHeight: 1.1
                   text: root.t("Tap an element for details. Tap a colour below to highlight a family."); font.family: root.serif; font.pixelSize: root.fs(26); color: "#444" }
        }
        Item {
            id: legend
            anchors.top: grid.bottom; anchors.topMargin: 6; width: 858; height: 5 * 62
            Repeater {
                model: PT.CAT_ORDER
                Item {
                    readonly property string k: modelData
                    x: (index % 2) * 429; y: Math.floor(index / 2) * 62; width: 429; height: 62
                    Rectangle { x: 4; y: 4; width: 421; height: 54; radius: 8; color: PT.CATS[k].col
                                border.color: pt.filt === k ? "black" : "#bbb"; border.width: pt.filt === k ? 4 : 1
                        Serif { anchors.verticalCenter: parent.verticalCenter; x: 14; font.pixelSize: root.fs(28); text: root.t(PT.CATS[k].name) } }
                    MouseArea { anchors.fill: parent; onClicked: pt.filt = (pt.filt === k ? "" : k) }
                }
            }
        }
        Row {
            anchors.top: legend.bottom; anchors.topMargin: 14; spacing: 14
            Btn { width: 330; size: 28; label: root.t("Random element"); onClicked: pt.cur = 1 + Math.floor(Math.random() * 118) }
            Btn { width: 330; size: 28; label: root.t("Clear highlight"); dim: pt.filt === ""; onClicked: pt.filt = "" }
        }
    }

    // ---------- detail view ----------
    Item {
        id: dv
        visible: pt.cur > 0
        anchors.top: hd.bottom; anchors.topMargin: 24
        width: 858; height: 1300
        Rectangle {
            id: tile
            width: 300; height: 300; color: pt.e ? PT.CATS[pt.e.cat].col : "white"; border.color: "black"; border.width: 4
            Text { x: 16; y: 10; text: pt.e ? pt.e.z : ""; font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
            Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -6; text: pt.e ? pt.e.sym : ""; font.family: root.serif; font.pixelSize: root.fs(150); font.weight: Font.Bold }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 232; text: pt.e ? pt.e.name : ""; font.family: root.serif; font.pixelSize: root.fs(38) }
            Text { anchors.right: parent.right; anchors.rightMargin: 14; y: 12; text: pt.e ? pt.e.mass : ""; font.family: root.sans; font.pixelSize: root.fs(26) }
        }
        Column {
            x: 330; width: 528; spacing: 6
            Serif { text: pt.e ? pt.e.name : ""; font.pixelSize: root.fs(70); font.weight: Font.DemiBold }
            Caps { text: pt.e ? root.t(PT.CATS[pt.e.cat].name).toUpperCase() : ""; color: root.blue }
            Item { width: 1; height: 8 }
            Repeater {
                model: pt.e ? [[root.t("ATOMIC NUMBER"), "" + pt.e.z], [root.t("ATOMIC MASS"), pt.e.mass + " u"], [root.t("PERIOD"), "" + pt.e.period], [root.t("GROUP"), root.t(pt.e.groupText.replace("Group ", ""))], [root.t("STATE AT 20 °C"), root.t(pt.e.phase)]] : []
                Row { spacing: 12
                    Caps { width: 230; text: modelData[0]; color: "#777"; font.pixelSize: root.fs(18); }
                    Serif { id: vv; text: modelData[1]; font.pixelSize: root.fs(32); width: 280; elide: Text.ElideRight }
                }
            }
        }
        Item {
            id: body
            anchors.top: tile.bottom; anchors.topMargin: 26; width: 858; height: 560
            Rectangle { width: parent.width; height: 3; color: "black" }
            Caps { y: 16; text: root.t("DISCOVERED") }
            Serif { y: 46; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); text: pt.e ? pt.e.disc : "" }
            Caps { id: fl; y: 46 + 100; text: root.t("FUN FACT") }
            Serif { y: 46 + 100 + 30; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); lineHeight: 1.1; text: pt.e ? pt.e.fact : "" }
        }
        Row {
            anchors.top: body.bottom; anchors.topMargin: 10; spacing: 14
            Btn { width: 250; label: "‹ " + (pt.cur > 1 ? pt.els[pt.cur - 2].sym : "–"); dim: pt.cur <= 1; onClicked: if (pt.cur > 1) pt.cur-- }
            Btn { width: 300; label: root.t("Table"); filled: true; onClicked: pt.cur = 0 }
            Btn { width: 250; label: (pt.cur < 118 ? pt.els[pt.cur].sym : "–") + " ›"; dim: pt.cur >= 118; onClicked: if (pt.cur < 118) pt.cur++ }
        }
    }
}
