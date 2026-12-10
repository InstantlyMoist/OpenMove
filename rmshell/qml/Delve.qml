import QtQuick
import "Delve.js" as D
// Delve: a turn-based dungeon crawler. All rules live in Delve.js. The run is saved after every
// action, so leaving the app at any time and coming back resumes the same run.
Item {
    id: dv
    property var st: null                 // the run (see Delve.js)
    property string scr: "title"          // title, play, pack, over
    property int invSel: -1               // pack entry shown in the detail panel
    readonly property int cs: 50          // cell size on the map
    readonly property var vw: st ? D.view(st) : null

    Component.onCompleted: st = D.restore(sys.readData("delve") || "")

    function save() { sys.writeData("delve", st && !st.over ? D.dump(st) : "") }
    function apply(a) {
        if (!st) return
        st = D.act(st, a)
        if (a.type === "use" && !st.over) scr = "play"
        invSel = -1
        save()
        if (st.over) scr = "over"
    }
    function newRun(daily) {
        var seed = daily ? D.dailySeed(todayText()) : Math.floor(Math.random() * 2147483646) + 1
        st = D.newGame(seed, daily)
        save()
        scr = "play"
    }
    function todayText() { var d = new Date(); return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate() }
    function tapCell(cx, cy) {
        if (!st || !vw) return
        var tx = vw.ox + cx, ty = vw.oy + cy
        var dx = tx - st.px, dy = ty - st.py
        if (dx === 0 && dy === 0) return
        if (Math.max(Math.abs(dx), Math.abs(dy)) === 1) apply({ type: "move", dx: dx, dy: dy })
        else apply({ type: "walk", x: tx, y: ty })
    }
    function cellFill(c) {
        if (c.k === "unknown") return "white"
        if (c.k === "player") return "black"
        if (c.k === "wall") return c.vis ? "#1d1d1d" : "#8c8c8c"
        if (c.vis) return "white"
        return "#e8e8e8"
    }
    function glyphColour(c) {
        if (c.k === "player") return "white"
        if (c.k === "mon") return root.accent
        if (c.k === "item" && !c.vis) return "#888"
        return "black"
    }
    function glyphSize(c) { return c.k === "item" ? 36 : 40 }

    // ---- title ----
    Column {
        visible: dv.scr === "title"
        anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
        width: 760; spacing: 28
        Serif { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); lineHeight: 1.2
                text: "Go down ten depths and take the Heartstone from the bottom of the Delve.\n\nEach move is a turn. Monsters act between your turns. Death is permanent: when your run ends, it is gone." }
        Btn { visible: dv.st !== null; width: 760; filled: true; size: 36; label: "Continue run"; onClicked: dv.scr = "play" }
        Btn { width: 760; size: 36; label: "New run"; onClicked: dv.newRun(false) }
        Btn { width: 760; size: 36; label: "Daily dungeon"; onClicked: dv.newRun(true) }
        Caps { width: parent.width; wrapMode: Text.WordWrap; color: "#666"
               text: "THE DAILY DUNGEON IS THE SAME FOR EVERYONE ON THE SAME DAY. TODAY: " + dv.todayText() }
    }

    AppHeader { id: hd; title: "Delve"; note: dv.st && dv.scr === "play" ? "DEPTH " + dv.st.depth + " OF " + D.MAX_DEPTH : "" }

    // ---- dungeon ----
    Item {
        visible: dv.scr === "play" && dv.st !== null
        anchors.top: hd.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom

        Text { id: stat; anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
               font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold
               text: dv.st ? D.status(dv.st) : "" }

        Item {
            id: map; x: 4; y: 56; width: 17 * dv.cs; height: 17 * dv.cs
            Rectangle { anchors.fill: parent; color: "white"; border.width: 3; border.color: "black" }
            Repeater {
                model: 17 * 17
                Rectangle {
                    id: cellR
                    readonly property var c: dv.vw ? dv.vw.cells[index] : ({ k: "unknown", g: "", vis: false })
                    x: (index % 17) * dv.cs; y: Math.floor(index / 17) * dv.cs; width: dv.cs; height: dv.cs
                    color: dv.cellFill(c)
                    border.width: c.k === "floor" || c.k === "down" || c.k === "item" || c.k === "mon" ? 1 : 0
                    border.color: "#dcdcdc"
                    Text {
                        anchors.centerIn: parent; text: c.g
                        font.family: "DejaVu Sans"; font.pixelSize: dv.glyphSize(c); font.bold: true
                        color: dv.glyphColour(c)
                    }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: (mouse) => dv.tapCell(Math.floor(mouse.x / dv.cs), Math.floor(mouse.y / dv.cs)) }
        }

        Rectangle {
            id: logBox
            x: 4; y: map.y + map.height + 14; width: 850; height: 150; border.width: 3; border.color: "black"; color: "white"
            Column {
                anchors.fill: parent; anchors.margins: 14; spacing: 6
                Repeater {
                    model: dv.st ? D.recent(dv.st, 3) : []
                    Text { width: logBox.width - 28; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(28); text: modelData }
                }
            }
        }

        Btn { x: 14; y: logBox.y + logBox.height + 16; width: 200; size: 30; label: "Wait"; onClicked: dv.apply({ type: "wait" }) }
        Btn { x: 224; y: logBox.y + logBox.height + 16; width: 200; size: 30; label: "Pick up"; onClicked: dv.apply({ type: "pickup" }) }
        Btn { x: 434; y: logBox.y + logBox.height + 16; width: 200; size: 30; label: "Pack"; onClicked: { dv.invSel = -1; dv.scr = "pack" } }
        Btn { x: 644; y: logBox.y + logBox.height + 16; width: 200; size: 30; label: "Stairs"; filled: true; onClicked: dv.apply({ type: "stairs" }) }
        Btn { x: 14; y: logBox.y + logBox.height + 132; width: 420; size: 30; label: "Walk to stairs"
              onClicked: {
                  if (!dv.st) return
                  var at = -1
                  for (var i = 0; i < dv.st.map.length; i++) if (dv.st.map[i] === D.DOWN && dv.st.seen[i]) { at = i; break }
                  if (at < 0) dv.apply({ type: "walk", x: -1, y: -1 })
                  else dv.apply({ type: "walk", x: at % D.W, y: Math.floor(at / D.W) })
              } }
        Btn { x: 452; y: logBox.y + logBox.height + 132; width: 392; size: 30; label: "Main menu"; onClicked: dv.scr = "title" }
        Caps { x: 14; y: logBox.y + logBox.height + 260; width: 830; wrapMode: Text.WordWrap; color: "#666"
               text: "TAP NEXT TO YOU TO FIGHT OR STEP. TAP FURTHER AWAY TO WALK THERE." }
    }

    // ---- pack ----
    Item {
        visible: dv.scr === "pack" && dv.st !== null
        anchors.top: hd.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom

        Caps { id: worn; x: 14; y: 8; width: 830; wrapMode: Text.WordWrap
               text: dv.st ? "WIELDING: " + D.itemName(dv.st, dv.st.weapon).toUpperCase() + "\nWEARING: " + (dv.st.armour ? D.itemName(dv.st, dv.st.armour).toUpperCase() : "NOTHING") : "" }
        Text { id: packHead; anchors.top: worn.bottom; anchors.topMargin: 14; x: 14; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold
               text: dv.st ? "Pack: " + dv.st.pack.length + " of " + D.PACK_MAX + ". Tap an item to see it." : "" }
        Column {
            id: packList
            anchors.top: packHead.bottom; anchors.topMargin: 14; x: 14; spacing: 6
            Repeater {
                model: dv.st ? D.inventoryLines(dv.st) : []
                Btn { width: 830; height: 80; size: 30; label: modelData; filled: dv.invSel === index; onClicked: dv.invSel = index }
            }
        }
        Text { id: none; visible: dv.st !== null && dv.st.pack.length === 0; anchors.top: packHead.bottom; anchors.topMargin: 30; x: 14
               font.family: root.serif; font.pixelSize: root.fs(40); text: "Your pack is empty." }

        Rectangle {
            visible: dv.invSel >= 0 && dv.st !== null && dv.invSel < (dv.st ? dv.st.pack.length : 0)
            x: 0; y: 1096; width: 858; height: 260; color: "white"; border.width: 3; border.color: "black"
            Text { x: 20; y: 20; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(38)
                   text: dv.st && dv.invSel >= 0 && dv.invSel < dv.st.pack.length ? D.describe(dv.st, dv.st.pack[dv.invSel]) : "" }
            Btn { x: 20; y: 150; width: 400; size: 34; filled: true
                  label: dv.st && dv.invSel >= 0 && dv.invSel < dv.st.pack.length ? D.useWord(dv.st.pack[dv.invSel]) : ""
                  onClicked: dv.apply({ type: "use", i: dv.invSel }) }
            Btn { x: 438; y: 150; width: 400; size: 34; label: "Close"; onClicked: dv.invSel = -1 }
        }
        Btn { x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; width: 830; height: 96; size: 34; label: "‹ Back to the Delve"; onClicked: dv.scr = "play" }
    }

    // ---- run over ----
    Item {
        visible: dv.scr === "over" && dv.st !== null
        anchors.top: hd.bottom; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        Serif { id: overHead; x: 40; y: 40; width: 778; wrapMode: Text.WordWrap; font.pixelSize: root.fs(56); font.weight: Font.DemiBold
                text: dv.st && dv.st.won ? "You climbed out with the Heartstone" : "The Delve has claimed you" }
        Text { anchors.top: overHead.bottom; anchors.topMargin: 36; x: 40; width: 778; wrapMode: Text.WordWrap
               font.family: root.sans; font.pixelSize: root.fs(34); lineHeight: 1.35
               text: dv.st ? D.summary(dv.st).join("\n") : "" }
        Btn { x: 14; y: 1100; width: 830; size: 36; filled: true; label: "New run"; onClicked: dv.newRun(false) }
        Btn { x: 14; y: 1220; width: 830; size: 36; label: "Daily dungeon"; onClicked: dv.newRun(true) }
        Btn { x: 14; y: 1340; width: 830; size: 36; label: "Main menu"; onClicked: dv.scr = "title" }
    }
}
