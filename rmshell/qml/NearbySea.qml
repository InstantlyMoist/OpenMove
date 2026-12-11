import QtQuick
// Sea Battle between two tablets. Place the fleet in private, then take turns to fire.
Item {
    id: sea
    property var v: null                    // view from NearbyLib.js (sea)
    signal act(var a)
    width: 858; height: 1330
    property var ships: []                  // placement in progress: [[row, col, len, vertical]]
    property int dir: 0                     // 0 across, 1 down
    property string tab: "fire"             // fire | mine (after placement)
    readonly property var fleet: [5, 4, 3, 3, 2]
    readonly property int nextLen: ships.length < 5 ? fleet[ships.length] : 0
    readonly property bool placing: v ? v.phase === "place" && !v.placed[v.you] : false
    property string tip: ""

    // occupied squares of a placement list (ship index + 1), used to draw it
    function gridOf(list) {
        var g = []
        for (var i = 0; i < 100; i++) g.push(0)
        for (var k = 0; k < list.length; k++)
            for (var t = 0; t < list[k][2]; t++) g[(list[k][0] + (list[k][3] ? t : 0)) * 10 + list[k][1] + (list[k][3] ? 0 : t)] = k + 1
        return g
    }
    readonly property var placedGrid: gridOf(ships)
    // same rule as the host: on the grid, inside it, and not touching another ship
    function canPlace(list, r, c, len, vert) {
        var g = gridOf(list)
        for (var t = 0; t < len; t++) {
            var rr = r + (vert ? t : 0), cc = c + (vert ? 0 : t)
            if (rr < 0 || rr > 9 || cc < 0 || cc > 9) return false
            for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) {
                var nr = rr + dr, nc = cc + dc
                if (nr >= 0 && nr <= 9 && nc >= 0 && nc <= 9 && g[nr * 10 + nc]) return false
            }
        }
        return true
    }
    function tapSquare(i) {
        var r = Math.floor(i / 10), c = i % 10
        if (placing) {
            if (canPlace(ships, r, c, nextLen, dir)) { ships = ships.concat([[r, c, nextLen, dir]]); tip = "" }
            else tip = root.t("A %1-square ship doesn't fit there. Try the other direction or another square.", nextLen)
        } else if (v && v.yourTurn && tab === "fire") sea.act({ type: "fire", cell: i })
    }

    Serif {
        id: head; x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.pixelSize: root.fs(40); font.weight: Font.DemiBold
        text: !v ? "" : placing ? (ships.length < 5 ? root.t("Place your %1-square ship", nextLen) : root.t("Fleet ready. Confirm it or undo.")) : root.t(v.msg)
        // v.msg / v.notice come from NearbyLib.js (sea view):
        // t: "Victory! The enemy fleet is at the bottom."  // t: "%1 sank your fleet."  // t: "Fleet placed. Waiting for %1 to place theirs…"
        // t: "Place your fleet: tap a start square, then a direction."  // t: "Your turn. Fire at the enemy grid."  // t: "Waiting for %1 to fire…"
        // t: "%1 sank a ship of %2!"  // t: "%1 hit!"  // t: "%1 missed."  // t: "%1 left the battle. %2 wins."
    }
    Serif { id: sub; anchors.top: head.bottom; anchors.topMargin: 10; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(28); color: sea.tip ? root.accent : "#555"
            text: sea.tip !== "" ? sea.tip : (placing ? root.t("Tap a square for the start of the ship. Hidden from the other captain.") : (v ? root.t(v.notice) : "")) }

    Row {
        id: tabs; anchors.top: sub.bottom; anchors.topMargin: 16; spacing: 18; visible: !sea.placing && !!sea.v
        Btn { width: 420; height: 96; filled: sea.tab === "fire"; label: root.t("Fire at enemy"); onClicked: sea.tab = "fire" }
        Btn { width: 420; height: 96; filled: sea.tab === "mine"; label: root.t("My fleet"); onClicked: sea.tab = "mine" }
    }

    Grid {
        id: grid; anchors.top: sea.placing ? sub.bottom : tabs.bottom; anchors.topMargin: 16; x: 9
        columns: 10; spacing: 2
        Repeater {
            model: 100
            Rectangle {
                width: 82; height: 82; radius: 6
                border.width: 1; border.color: "#888"
                readonly property int mineVal: sea.v ? sea.v.mine[index] : 0
                readonly property int theirVal: sea.v ? sea.v.theirs[index] : 0
                readonly property bool showMine: sea.placing || sea.tab === "mine"
                color: {
                    if (showMine) {
                        if (sea.placing) return sea.placedGrid[index] ? "#1f4f99" : "#e8eef8"
                        return mineVal === 2 ? root.accent : mineVal === 1 ? "#1f4f99" : mineVal === 3 ? "#bbb" : "#e8eef8"
                    }
                    return theirVal === 2 ? root.accent : "#e8eef8"
                }
                Text {
                    anchors.centerIn: parent; font.family: "DejaVu Sans"; font.pixelSize: 40
                    color: (parent.showMine ? parent.mineVal === 3 : parent.theirVal === 1) ? "#333" : "white"
                    text: parent.showMine ? (parent.mineVal === 3 ? "•" : "") : (parent.theirVal === 1 ? "•" : parent.theirVal === 2 ? "×" : "")
                    visible: text !== ""
                }
                MouseArea { anchors.fill: parent; onClicked: sea.tapSquare(index) }
            }
        }
    }

    Column {
        anchors.top: grid.bottom; anchors.topMargin: 18; x: 0; width: 858; spacing: 14
        visible: !!sea.v
        Serif { width: 858; font.pixelSize: root.fs(30); color: "#444"; visible: !sea.placing
            text: root.t("Enemy ships sunk: %1", sea.v && sea.v.theirSunk.length ? sea.v.theirSunk.join(", ") : root.t("none")) + "     " + root.t("Your ships sunk: %1", sea.v && sea.v.mySunk.length ? sea.v.mySunk.join(", ") : root.t("none")) }
        Row {
            spacing: 18; visible: sea.placing
            Btn { width: 260; height: 96; label: sea.dir === 0 ? root.t("Across") : root.t("Down"); onClicked: sea.dir = 1 - sea.dir }
            Btn { width: 260; height: 96; label: root.t("Undo"); dim: sea.ships.length === 0; onClicked: if (sea.ships.length) sea.ships = sea.ships.slice(0, -1) }
            Btn { width: 260; height: 96; label: root.t("Random"); onClicked: { sea.ships = []; sea.act({ type: "auto" }) } }
        }
        Btn {
            width: 858; height: 110; filled: true; size: 38; visible: sea.placing
            dim: sea.ships.length < 5; label: root.t("Confirm fleet")
            onClicked: if (sea.ships.length === 5) sea.act({ type: "place", ships: sea.ships })
        }
    }
}
