import QtQuick
import "ShoppingLib.js" as SL
Item {
    id: sh
    readonly property var base: ["Milk", "Bread", "Eggs", "Cheese", "Butter", "Yoghurt", "Coffee", "Tea", "Fruit", "Bananas", "Apples", "Vegetables",
                                  "Tomatoes", "Onions", "Potatoes", "Pasta", "Rice", "Chicken", "Mince", "Fish", "Sauce", "Cereal", "Peanut butter", "Water",
                                  "Juice", "Beer", "Snacks", "Chocolate", "Toilet paper", "Kitchen roll", "Soap", "Shampoo", "Toothpaste", "Detergent", "Bin bags", "Batteries"]
    property var need: ({})
    // t: "Milk"  // t: "Bread"  // t: "Eggs"  // t: "Cheese"  // t: "Butter"  // t: "Yoghurt"  // t: "Coffee"  // t: "Tea"  // t: "Fruit"
    // t: "Bananas"  // t: "Apples"  // t: "Vegetables"  // t: "Tomatoes"  // t: "Onions"  // t: "Potatoes"  // t: "Pasta"  // t: "Rice"
    // t: "Chicken"  // t: "Mince"  // t: "Fish"  // t: "Sauce"  // t: "Cereal"  // t: "Peanut butter"  // t: "Water"  // t: "Juice"  // t: "Beer"
    // t: "Snacks"  // t: "Chocolate"  // t: "Toilet paper"  // t: "Kitchen roll"  // t: "Soap"  // t: "Shampoo"  // t: "Toothpaste"
    // t: "Detergent"  // t: "Bin bags"  // t: "Batteries"
    property var own: ({ extra: [], hidden: [] })     // the tablet's own list: shopping_items.json
    property bool editing: false
    property bool typing: false
    property string note: ""
    readonly property var items: SL.items(base, own)
    readonly property int count: Object.keys(need).length
    function saveOwn(o) { own = o; sys.writeData("shopping_items", JSON.stringify(o)) }
    function saveNeed(o) { need = o; sys.writeData("shopping", JSON.stringify(o)) }
    function toggle(n) { var o = JSON.parse(JSON.stringify(need)); if (o[n]) delete o[n]; else o[n] = true; saveNeed(o) }
    function dropItem(n) {
        saveOwn(SL.remove(own, base, n))
        var o = JSON.parse(JSON.stringify(need)); if (o[n]) { delete o[n]; saveNeed(o) }
    }
    function addItem() {
        var r = SL.add(own, base, kb.text, root.t)
        if (!r) { note = root.t("That name is empty or already on the list."); return }
        saveOwn(r.own)
        var o = JSON.parse(JSON.stringify(need)); o[r.name] = true; saveNeed(o)
        note = ""; typing = false; kb.text = ""
    }
    function reload() {
        try { need = JSON.parse(sys.readData("shopping") || "{}") } catch (e) { need = {} }
        if (!need || typeof need !== "object" || Array.isArray(need)) need = {}
        var m = SL.merge(SL.parseOwn(sys.readData("shopping_items")), base, Object.keys(need))   // phone-added items stay for good
        own = m.own
        if (m.changed) sys.writeData("shopping_items", JSON.stringify(m.own))
    }
    Component.onCompleted: reload()
    Connections { target: web; function onDataChanged(n) { if (n === "shopping" || n === "shopping_items") sh.reload() } }
    AppHeader { id: hd; title: root.t("Shopping"); note: sh.count ? root.t("%1 TO GET", sh.count) : root.t("LIST EMPTY") }
    Serif { id: hint; visible: !sh.typing; anchors.top: hd.bottom; anchors.topMargin: 6; width: 858; wrapMode: Text.WordWrap; color: sh.editing ? root.accent : "#777"; font.pixelSize: root.fs(28)
            text: sh.editing ? root.t("Tap an item to take it off the list.") : root.t("Tap what you need. Tap again in the shop when it's in the basket.") }
    Flickable {
        visible: !sh.typing
        anchors.top: hint.bottom; anchors.topMargin: 20; width: 858; height: bar.y - y - 12
        contentWidth: width; contentHeight: gr.height; clip: true; boundsBehavior: Flickable.StopAtBounds
    Grid {
        id: gr; columns: 3; spacing: 12
        Repeater { model: sh.items
            Rectangle { width: (858 - 24) / 3; height: 92; radius: 12; border.width: 3
                readonly property bool on: !sh.editing && sh.need[modelData] === true
                color: on ? "black" : "white"
                Text { anchors.centerIn: parent; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20
                       text: sh.editing ? root.t(modelData) + " \u00d7" : root.t(modelData); font.family: root.serif; font.pixelSize: root.fs(36); font.weight: parent.on ? Font.DemiBold : Font.Normal
                       color: parent.on ? "white" : "black" }
                MouseArea { anchors.fill: parent; onClicked: { if (sh.editing) sh.dropItem(modelData); else sh.toggle(modelData) } } } }
    }
    }
    Row { id: bar; visible: !sh.typing; anchors.bottom: parent.bottom; spacing: 12
        Btn { visible: !sh.editing; width: 423; label: root.t("Clear the list"); dim: sh.count === 0
              onClicked: { sh.need = {}; sys.writeData("shopping", "{}") } }
        Btn { visible: !sh.editing; width: 423; label: root.t("Edit"); onClicked: sh.editing = true }
        Btn { visible: sh.editing; width: 290; wrap: true; size: 28; label: root.t("Add an item"); onClicked: { sh.note = ""; kb.text = ""; sh.typing = true } }
        Btn { visible: sh.editing; width: 370; wrap: true; size: 28; label: root.t("Restore the standard items"); dim: sh.own.hidden.length === 0
              onClicked: if (sh.own.hidden.length) sh.saveOwn(SL.restore(sh.own)) }
        Btn { visible: sh.editing; width: 174; size: 28; label: root.t("Done"); filled: true; onClicked: sh.editing = false }
    }
    // new item
    Item {
        visible: sh.typing; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: kb.y - y - 8
        Serif { width: parent.width; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: root.t("New item") }
        Rectangle { y: 70; width: parent.width; height: 96; radius: 14; border.width: 3; border.color: "black"
            Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; elide: Text.ElideLeft; font.family: root.serif; font.pixelSize: root.fs(40)
                   text: kb.text || root.t("Item name"); color: kb.text ? "black" : "#999" } }
        Caps { y: 180; width: parent.width; wrapMode: Text.WordWrap; visible: sh.note !== ""; text: sh.note; color: root.accent; font.pixelSize: root.fs(20) }
        Row { y: 230; spacing: 18
            Btn { width: 420; height: 84; size: 30; label: root.t("Save"); filled: true; dim: !kb.text.trim(); onClicked: sh.addItem() }
            Btn { width: 420; height: 84; size: 30; label: root.t("Cancel"); onClicked: { sh.typing = false; sh.note = ""; kb.text = "" } } }
    }
    Keyboard { id: kb; visible: sh.typing; anchors.bottom: parent.bottom; onEnter: sh.addItem(); onHide: { sh.typing = false; sh.note = "" } }
}
