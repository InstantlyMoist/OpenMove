import QtQuick
import "FirstAidData.js" as FA
Item {
    id: fa
    property int sel: -1
    property int pageNo: 0
    readonly property var topic: sel >= 0 && sel < FA.TOPICS.length ? FA.TOPICS[sel] : null
    readonly property int lineH: 44
    readonly property int pageH: 25 * 44
    readonly property int pages: Math.max(1, Math.ceil(txt.contentHeight / fa.pageH))
    function open(i) { pageNo = 0; sel = i }

    AppHeader { id: hd; title: root.t("First Aid"); note: fa.topic ? root.t("TOPIC %1 OF %2", fa.sel + 1, FA.TOPICS.length) : root.t("CALL 112") }

    // ---------- topic grid ----------
    Column {
        visible: fa.sel < 0
        anchors.top: hd.bottom; anchors.topMargin: 16; spacing: 16; width: 858
        Rectangle {
            width: 858; height: 150; radius: 14; color: "#f7d0d2"; border.width: 3; border.color: root.accent
            Text { x: 24; y: 14; width: 810; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; lineHeight: 1.1
                   text: root.t("Emergency? Call 112 (EU) now.") }
            Text { x: 24; y: 74; width: 810; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(21); color: "#333"; lineHeight: 1.1
                   text: root.t("This guide is not a substitute for professional medical care or a training course.") }
        }
        Grid {
            columns: 2; spacing: 16
            Repeater {
                model: FA.TOPICS
                Rectangle {
                    width: 421; height: 112; radius: 14; border.width: 3; border.color: "black"; color: "white"
                    Serif { x: 20; y: 12; width: 381; elide: Text.ElideRight; text: modelData.name; font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
                    Caps { x: 20; y: 72; width: 381; elide: Text.ElideRight; text: modelData.sub; color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 0.5 }
                    MouseArea { anchors.fill: parent; onClicked: fa.open(index) }
                }
            }
        }
    }

    // ---------- reading view ----------
    Item {
        visible: fa.sel >= 0
        anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1440
        Serif { id: ttl; x: 0; y: 0; width: 700; text: fa.topic ? fa.topic.name : ""; font.pixelSize: root.fs(60); font.weight: Font.DemiBold }
        Caps { x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignRight; text: root.t("CALL 112"); color: root.accent; font.pixelSize: root.fs(18) }
        Caps { id: subl; x: 2; y: 72; width: 858; elide: Text.ElideRight; text: fa.topic ? fa.topic.sub.toUpperCase() : ""; color: root.blue; font.pixelSize: root.fs(18) }
        Rectangle { y: 110; width: 858; height: 3; color: "black" }
        Item {
            id: body
            y: 128; width: 858; height: fa.pageH; clip: true
            Text {
                id: txt
                width: 858; y: -fa.pageNo * fa.pageH
                wrapMode: Text.WordWrap; textFormat: Text.StyledText
                text: fa.topic ? fa.topic.text.replace(/\n/g, "<br>") : ""
                font.family: root.serif; font.pixelSize: root.fs(31)
                lineHeightMode: Text.FixedHeight; lineHeight: fa.lineH
            }
        }
        Row {
            y: 128 + fa.pageH + 20; spacing: 12
            Btn { width: 200; height: 96; size: 28; label: root.t("‹ Topics"); onClicked: fa.sel = -1 }
            Btn { width: 170; height: 96; size: 30; label: root.t("‹ Prev"); dim: fa.pageNo === 0; onClicked: fa.pageNo = Math.max(0, fa.pageNo - 1) }
            Text { width: 140; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: (fa.pageNo + 1) + " / " + fa.pages; font.family: root.sans; font.pixelSize: root.fs(28) }
            Btn { width: 170; height: 96; size: 30; label: root.t("Next ›"); dim: fa.pageNo >= fa.pages - 1; onClicked: fa.pageNo = Math.min(fa.pages - 1, fa.pageNo + 1) }
        }
    }
}
