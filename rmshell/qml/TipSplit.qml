import QtQuick
Item {
    id: ts
    property int tip: 10
    property int people: 2
    readonly property real bill: pad.value === "" || pad.value === "." ? 0 : parseFloat(pad.value)
    readonly property real tipAmt: bill * tip / 100
    function eur(x) { return "€ " + x.toFixed(2).replace(".", ",") }
    AppHeader { id: hd; title: root.t("Tip & Split") }
    Rectangle {
        id: display; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 130; radius: 14; border.width: 3
        Caps { x: 24; y: 18; text: root.t("BILL"); color: "#777" }
        Serif { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 24
                text: "€ " + (pad.value || "0").replace(".", ","); font.pixelSize: root.fs(80); font.weight: Font.DemiBold }
    }
    Row {
        id: tips; anchors.top: display.bottom; anchors.topMargin: 18; spacing: 10
        Caps { width: 110; anchors.verticalCenter: parent.verticalCenter; text: root.t("TIP") }
        Repeater { model: [0, 5, 10, 15, 20]
            Btn { width: (858 - 110 - 50) / 5; height: 80; size: 26; label: modelData + "%"; filled: ts.tip === modelData; onClicked: ts.tip = modelData } }
    }
    Row {
        id: ppl; anchors.top: tips.bottom; anchors.topMargin: 14; spacing: 10
        Caps { width: 110; anchors.verticalCenter: parent.verticalCenter; text: root.t("PEOPLE") }
        Btn { width: 120; height: 80; size: 40; label: "−"; onClicked: ts.people = Math.max(1, ts.people - 1) }
        Serif { width: 150; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: ts.people; font.pixelSize: root.fs(60); font.weight: Font.DemiBold }
        Btn { width: 120; height: 80; size: 40; label: "+"; onClicked: ts.people = Math.min(30, ts.people + 1) }
    }
    Column {
        anchors.top: ppl.bottom; anchors.topMargin: 24; spacing: 0
        Repeater {
            model: [[root.t("Tip"), ts.eur(ts.tipAmt)], [root.t("Total"), ts.eur(ts.bill + ts.tipAmt)], [root.t("Each"), ts.eur((ts.bill + ts.tipAmt) / ts.people)]]
            Item { width: 858; height: index === 2 ? 130 : 70
                   Rectangle { width: parent.width; height: index === 2 ? 3 : 1; color: index === 2 ? "black" : "#ddd" }
                   Caps { anchors.verticalCenter: parent.verticalCenter; text: modelData[0].toUpperCase(); color: index === 2 ? root.accent : "#777" }
                   Serif { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]
                           font.pixelSize: root.fs(index === 2 ? 90 : 44); font.weight: index === 2 ? Font.DemiBold : Font.Normal } }
        }
    }
    NumPad { id: pad; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; keyW: 270; keyH: 84; maxLen: 8 }
}
