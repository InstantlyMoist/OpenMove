import QtQuick
import "SurvivalData.js" as SD
Item {
    id: sg
    property int sel: -1                       // -1 = topic list, else index into SD.TOPICS
    property int pageNo: 0
    readonly property var topic: sel >= 0 && sel < SD.TOPICS.length ? SD.TOPICS[sel] : null
    readonly property int lineH: 44
    readonly property int pageH: 25 * 44
    readonly property int pages: Math.max(1, Math.ceil(txt.contentHeight / sg.pageH))
    function open(i) { pageNo = 0; sel = i }

    AppHeader { id: hd; title: root.t("Survival Guide"); note: sg.topic ? root.t("TOPIC %1/%2", sg.sel + 1, SD.TOPICS.length) : root.t("OFFLINE") }

    // ---------- topic list ----------
    Column {
        visible: sg.sel < 0
        anchors.top: hd.bottom; anchors.topMargin: 16; spacing: 12
        Repeater {
            model: SD.TOPICS
            Rectangle {
                width: 858; height: 124; radius: 16; border.width: 3; border.color: "black"; color: "white"
                Serif { x: 28; y: 12; text: modelData.name; font.pixelSize: root.fs(50); font.weight: Font.DemiBold }
                Caps { x: 28; y: 80; text: modelData.sub; color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5 }
                Text { anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter
                       text: "›"; font.family: root.sans; font.pixelSize: root.fs(64) }
                MouseArea { anchors.fill: parent; onClicked: sg.open(index) }
            }
        }
        Caps { x: 4; topPadding: 12; text: root.t("General guidance. Training and local advice come first."); color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5 }
    }

    // ---------- reading view ----------
    Item {
        visible: sg.sel >= 0
        anchors.top: hd.bottom; anchors.topMargin: 16; width: 858; height: 1440
        Serif { id: ttl; x: 0; y: 0; width: 858; text: sg.topic ? sg.topic.name : ""; font.pixelSize: root.fs(60); font.weight: Font.DemiBold }
        Caps { id: subl; x: 2; y: 72; width: 858; elide: Text.ElideRight; text: sg.topic ? sg.topic.sub.toUpperCase() : ""; color: root.blue; font.pixelSize: root.fs(18); font.letterSpacing: 1.5 }
        Rectangle { y: 110; width: 858; height: 3; color: "black" }
        Item {
            id: body
            y: 128; width: 858; height: sg.pageH; clip: true
            Text {
                id: txt
                width: 858; y: -sg.pageNo * sg.pageH
                wrapMode: Text.WordWrap; textFormat: Text.StyledText
                text: sg.topic ? sg.topic.text.replace(/\n/g, "<br>") : ""
                font.family: root.serif; font.pixelSize: root.fs(31)
                lineHeightMode: Text.FixedHeight; lineHeight: sg.lineH
            }
        }
        Row {
            y: 128 + sg.pageH + 20; spacing: 12
            Btn { width: 200; height: 96; size: 28; label: root.t("‹ Topics"); onClicked: sg.sel = -1 }
            Btn { width: 170; height: 96; size: 30; label: root.t("‹ Prev"); dim: sg.pageNo === 0; onClicked: sg.pageNo = Math.max(0, sg.pageNo - 1) }
            Text { width: 140; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: (sg.pageNo + 1) + " / " + sg.pages; font.family: root.sans; font.pixelSize: root.fs(28) }
            Btn { width: 170; height: 96; size: 30; label: root.t("Next ›"); dim: sg.pageNo >= sg.pages - 1; onClicked: sg.pageNo = Math.min(sg.pages - 1, sg.pageNo + 1) }
        }
    }
}
