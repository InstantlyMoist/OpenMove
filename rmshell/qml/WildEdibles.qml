import QtQuick
import "EdibleData.js" as ED
Item {
    id: we
    property int sel: -1                       // -1 list, -2 warnings, else index into ED.PLANTS
    readonly property var plant: sel >= 0 && sel < ED.PLANTS.length ? ED.PLANTS[sel] : null
    function open(i) { sel = i }

    AppHeader { id: hd; title: root.t("Wild Edibles"); note: we.plant ? root.t("PLANT %1 OF %2", we.sel + 1, ED.PLANTS.length) : (we.sel === -2 ? root.t("NEVER EAT") : root.t("EUROPE")) }

    // ---------- list ----------
    Column {
        visible: we.sel === -1
        anchors.top: hd.bottom; anchors.topMargin: 14; spacing: 8
        Rectangle {
            width: 858; height: 92; radius: 14; color: "#f7d0d2"; border.width: 3; border.color: root.accent
            Text { x: 22; y: 12; width: 814; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); lineHeight: 1.1; font.weight: Font.DemiBold
                   text: root.t("Only eat a plant after certain identification by several features. Never eat by look alone.") }
        }
        Repeater {
            model: ED.PLANTS
            Rectangle {
                width: 858; height: 92; radius: 14; border.width: 3; border.color: "black"; color: "white"
                Serif { x: 24; y: 8; text: modelData.name; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Text { x: 24; y: 56; width: 800; elide: Text.ElideRight; font.family: root.serif; font.italic: true; font.pixelSize: root.fs(24); color: "#555"; text: modelData.latin }
                Text { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter
                       text: "›"; font.family: root.sans; font.pixelSize: root.fs(56) }
                MouseArea { anchors.fill: parent; onClicked: we.open(index) }
            }
        }
        Rectangle {
            width: 858; height: 92; radius: 14; border.width: 3; border.color: root.accent; color: "white"
            Serif { x: 24; y: 8; text: root.t("Never eat: deadly look-alikes"); font.pixelSize: root.fs(40); font.weight: Font.DemiBold; color: root.accent }
            Text { x: 24; y: 56; font.family: root.sans; font.pixelSize: root.fs(20); color: "#555"; text: root.t("Plants to avoid, and plants never to touch") }
            Text { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter
                   text: "›"; font.family: root.sans; font.pixelSize: root.fs(56); color: root.accent }
            MouseArea { anchors.fill: parent; onClicked: we.sel = -2 }
        }
    }

    // ---------- detail ----------
    Item {
        visible: we.plant !== null
        anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 1420
        Serif { x: 0; y: 0; width: 858; text: we.plant ? we.plant.name : ""; font.pixelSize: root.fs(62); font.weight: Font.DemiBold }
        Text { x: 2; y: 72; width: 858; font.family: root.serif; font.italic: true; font.pixelSize: root.fs(30); color: root.green; text: we.plant ? we.plant.latin : "" }
        Caps { x: 2; y: 114; width: 858; wrapMode: Text.WordWrap; color: "#444"; font.pixelSize: root.fs(20)
               text: we.plant ? root.t("IN SEASON: %1", we.plant.season.toUpperCase()) : "" }
        Rectangle { y: 160; width: 858; height: 3; color: "black" }
        Text {
            x: 0; y: 180; width: 858; wrapMode: Text.WordWrap; textFormat: Text.StyledText
            font.family: root.serif; font.pixelSize: root.fs(29); lineHeight: 1.2
            text: we.plant ? "<b>" + root.t("Identify by") + "</b><br>" + we.plant.id + "<br><br>" +
                  "<b><font color='#d4141c'>" + root.t("Look-alikes") + "</font></b><br>" + we.plant.lookalike + "<br><br>" +
                  "<b>" + root.t("Use") + "</b><br>" + we.plant.use + "<br><br>" +
                  "<b>" + root.t("Caution") + "</b><br>" + we.plant.caution : ""
        }
        Btn { x: 0; y: 1300; width: 274; height: 96; size: 30; label: root.t("‹ Plants"); onClicked: we.sel = -1 }
    }

    // ---------- warnings ----------
    Item {
        visible: we.sel === -2
        anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 1420
        Serif { x: 0; y: 0; width: 858; text: root.t("Never eat"); font.pixelSize: root.fs(62); font.weight: Font.DemiBold; color: root.accent }
        Text { x: 0; y: 84; width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(31); lineHeight: 1.2
               text: root.t("These plants and fungi cause serious poisoning or harm. Know them so you can avoid them.") }
        Column {
            id: dangerCol
            x: 0; y: 240; width: 858; spacing: 18
            Repeater {
                model: ED.DANGER
                Rectangle {
                    width: 858; height: 120; radius: 12; border.width: 2; border.color: root.accent; color: "white"
                    Text { x: 20; y: 14; width: 818; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(25); lineHeight: 1.12
                           text: modelData }
                }
            }
        }
        Caps { x: 0; y: dangerCol.y + dangerCol.height + 16; width: 858; wrapMode: Text.WordWrap; color: "#444"; font.pixelSize: root.fs(22)
               text: root.t("Learn plants with a local expert or guide. In an emergency, call 112 or your local poison information centre.") }
        Btn { x: 0; y: 1300; width: 274; height: 96; size: 30; label: root.t("‹ Plants"); onClicked: we.sel = -1 }
    }
}
