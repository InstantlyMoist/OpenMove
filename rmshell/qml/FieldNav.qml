import QtQuick
import "NavLib.js" as NL
Item {
    id: fn
    property string tab: "learn"               // learn | tools
    property int sel: -1                       // topic index in learn
    property int pageNo: 0
    property string tool: "pace"               // pace | bearing | map
    property int paces: 0
    property real paceLen: 0.75                // metres
    property int brg: 0                        // magnetic bearing, degrees
    property int decl: 0                       // declination, + is east
    property int scaleIx: 0                    // index into scales
    property real mapCm: 0
    readonly property var scales: [25000, 50000, 100000]
    readonly property var topics: [
        { name: root.t("Compass"), sub: root.t("Holding it, taking and walking bearings"), text: root.t("<b>Parts.</b> A baseplate with a direction-of-travel arrow, a rotating dial with degree markings, a magnetic needle (the red end points to magnetic north), and orienting arrow and lines inside the housing.\n\n<b>Hold it level</b> at chest height, away from metal, phones, cars and power lines, which throw bearings off.\n\n<b>Take a bearing</b>\n• Point the direction-of-travel arrow at the object.\n• Turn the housing until the orienting arrow sits over the red end of the needle, with the north lines inside the housing parallel to the needle.\n• Read the degrees at the index line.\n\n<b>Walk a bearing</b>\n• Set the bearing on the dial, then turn your body until the red needle sits in the orienting arrow.\n• Walk in the direction of the travel arrow. Pick a landmark on the line and aim at it, checking every few steps.\n\n<b>Declination.</b> Magnetic north is not true north. The difference, declination, varies by place and changes slowly over the years. Check the map margin. To convert magnetic to true, add east declination and subtract west declination.\n\n<b>Keep it away from iron.</b> Knives, belt buckles and vehicles can deflect the needle.") },
        { name: root.t("Finding north"), sub: root.t("Sun, watch, shadow stick and stars"), text: root.t("<b>Watch method, Northern Hemisphere.</b> Point the hour hand at the sun. South lies halfway between the hour hand and the 12. If the watch is on daylight saving time, use the 1 o’clock mark instead of the hour hand.\n\n<b>Watch method, Southern Hemisphere.</b> Point the 12 at the sun. North lies halfway between the 12 and the hour hand.\n\n<b>Shadow stick.</b> Push a straight stick vertically into flat ground. Mark the tip of its shadow, wait 10 to 15 minutes, and mark it again. The line between the marks runs roughly west to east, with the first mark to the west. Standing with the first mark on your left, you face north in the Northern Hemisphere.\n\n<b>Stars.</b> Polaris, the North Star, sits at the end of the Little Dipper’s handle and is within about one degree of north. Find the Big Dipper and follow the line through its two outer pointer stars about five times their separation. In the Southern Hemisphere there is no bright pole star. Extend the long axis of the Southern Cross about four and a half times to reach the point near the south celestial pole.\n\n<b>Sun rule of thumb.</b> The sun rises close to east and sets close to west, exactly so only at the equinoxes. Use it as a rough check, never as the only method.") },
        { name: root.t("Pacing"), sub: root.t("Counting steps and estimating distance"), text: root.t("<b>A pace</b> is counted each time the same foot touches the ground, so one pace is two steps. Pace length varies with terrain, slope and fatigue. A typical adult pace on flat ground is 0.7 to 0.8 m.\n\n<b>Calibrate.</b> Walk a measured 100 m on flat ground at your normal speed and count your paces. Pace length = 100 divided by the number of paces. The Tools tab does this for you.\n\n<b>Count.</b> Keep count with pebbles moved from one pocket to another, knots tied in cord, or the counter in the Tools tab. Recount at each turn and each known feature.\n\n<b>Slope.</b> Your pace shortens uphill. Count in metres of progress, not just paces, and allow extra time for climbs.\n\n<b>Time estimate.</b> Naismith’s rule: about 5 km per hour on flat ground, plus 30 minutes for every 300 m of ascent. It is a planning guide, not a guarantee.") },
        { name: root.t("Map reading"), sub: root.t("Scale, contours, orientation and grid"), text: root.t("<b>Scale.</b> On 1:25 000, 1 cm on the map is 250 m on the ground. On 1:50 000, 1 cm is 500 m. On 1:100 000, 1 cm is 1 km.\n\n<b>Contour lines</b> join points of equal height. Lines close together mean steep ground; widely spaced lines mean gentle slopes. Check the contour interval in the map key.\n\n<b>Reading shape.</b> A V-shaped contour points uphill, so a V pointing downhill marks a stream valley. Closed rings mark hills or depressions, and small tick marks inside a ring usually mean a depression.\n\n<b>Orienting the map.</b> Lay the map flat, set the compass on it, turn the map until the north lines on the compass match the grid north on the map. Then turn both until the needle sits in the orienting arrow. Features on the ground now match the map.\n\n<b>Grid references.</b> Read the easting first (the vertical lines, left to right), then the northing (horizontal lines, bottom to top). Six figures give 100 m precision; eight figures give 10 m.\n\n<b>Handrails and checkpoints.</b> Use strong linear features to follow and easy-to-find points to confirm where you are.") }
    ]
    readonly property var topic: sel >= 0 ? topics[sel] : null
    readonly property int lineH: 44
    readonly property int pageH: 25 * 44
    readonly property int pages: Math.max(1, Math.ceil(txt.contentHeight / fn.pageH))
    readonly property real groundM: NL.groundMetres(mapCm, scales[scaleIx])

    function save() { sys.writeData("fieldnav", JSON.stringify({ pl: paceLen, si: scaleIx, de: decl })) }
    function openTopic(i) { pageNo = 0; sel = i }
    function setPaceLen(v) { paceLen = Math.round(Math.max(0.3, Math.min(1.5, v)) * 100) / 100; save() }
    function step(v) { brg = NL.norm(brg + v) }
    function shiftDecl(v) { decl = Math.max(-40, Math.min(40, decl + v)); save() }
    function declText() { return (decl >= 0 ? "E " : "W ") + Math.abs(decl) + "°" }

    Component.onCompleted: {
        try {
            var o = JSON.parse(sys.readData("fieldnav") || "{}")
            if (o.pl) paceLen = o.pl
            if (o.si !== undefined) scaleIx = o.si
            if (o.de !== undefined) decl = o.de
        } catch (e) { }
    }

    AppHeader { id: hd; title: root.t("Field Navigation"); note: fn.tab === "tools" ? root.t("TOOLS") : (fn.topic ? root.t("TOPIC %1 OF %2", fn.sel + 1, fn.topics.length) : root.t("%1 TOPICS", fn.topics.length)) }

    Row {
        id: tabs
        anchors.top: hd.bottom; anchors.topMargin: 14; spacing: 12
        Btn { width: 420; height: 96; size: 30; label: root.t("Learn"); filled: fn.tab === "learn"; onClicked: { fn.tab = "learn" } }
        Btn { width: 420; height: 96; size: 30; label: root.t("Tools"); filled: fn.tab === "tools"; onClicked: { fn.tab = "tools"; fn.sel = -1 } }
    }

    // ---------- learn: topic list ----------
    Column {
        visible: fn.tab === "learn" && fn.sel < 0
        anchors.top: tabs.bottom; anchors.topMargin: 16; spacing: 12
        Repeater {
            model: fn.topics
            Rectangle {
                width: 858; height: 150; radius: 16; border.width: 3; border.color: "black"; color: "white"
                Serif { x: 28; y: 16; text: modelData.name; font.pixelSize: root.fs(50); font.weight: Font.DemiBold }
                Caps { x: 28; y: 90; text: modelData.sub; color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5 }
                Text { anchors.right: parent.right; anchors.rightMargin: 28; anchors.verticalCenter: parent.verticalCenter
                       text: "›"; font.family: root.sans; font.pixelSize: root.fs(64) }
                MouseArea { anchors.fill: parent; onClicked: fn.openTopic(index) }
            }
        }
    }

    // ---------- learn: reading view ----------
    Item {
        visible: fn.tab === "learn" && fn.sel >= 0
        anchors.top: tabs.bottom; anchors.topMargin: 16; width: 858; height: 1300
        Serif { x: 0; y: 0; width: 858; text: fn.topic ? fn.topic.name : ""; font.pixelSize: root.fs(60); font.weight: Font.DemiBold }
        Caps { x: 2; y: 72; width: 858; elide: Text.ElideRight; text: fn.topic ? fn.topic.sub.toUpperCase() : ""; color: root.blue; font.pixelSize: root.fs(18); font.letterSpacing: 1.5 }
        Rectangle { y: 110; width: 858; height: 3; color: "black" }
        Item {
            id: body
            y: 128; width: 858; height: fn.pageH; clip: true
            Text {
                id: txt
                width: 858; y: -fn.pageNo * fn.pageH
                wrapMode: Text.WordWrap; textFormat: Text.StyledText
                text: fn.topic ? fn.topic.text.replace(/\n/g, "<br>") : ""
                font.family: root.serif; font.pixelSize: root.fs(31)
                lineHeightMode: Text.FixedHeight; lineHeight: fn.lineH
            }
        }
        Row {
            y: 128 + fn.pageH + 20; spacing: 12
            Btn { width: 200; height: 96; size: 28; label: root.t("‹ Topics"); onClicked: fn.sel = -1 }
            Btn { width: 170; height: 96; size: 30; label: root.t("‹ Prev"); dim: fn.pageNo === 0; onClicked: fn.pageNo = Math.max(0, fn.pageNo - 1) }
            Text { width: 140; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   text: (fn.pageNo + 1) + " / " + fn.pages; font.family: root.sans; font.pixelSize: root.fs(28) }
            Btn { width: 170; height: 96; size: 30; label: root.t("Next ›"); dim: fn.pageNo >= fn.pages - 1; onClicked: fn.pageNo = Math.min(fn.pages - 1, fn.pageNo + 1) }
        }
    }

    // ---------- tools ----------
    Item {
        visible: fn.tab === "tools"
        anchors.top: tabs.bottom; anchors.topMargin: 16; width: 858; height: 1300
        Row {
            id: toolRow; spacing: 12
            Btn { width: 274; height: 96; size: 28; label: root.t("Pacing"); filled: fn.tool === "pace"; onClicked: fn.tool = "pace" }
            Btn { width: 274; height: 96; size: 28; label: root.t("Bearing"); filled: fn.tool === "bearing"; onClicked: fn.tool = "bearing" }
            Btn { width: 274; height: 96; size: 28; label: root.t("Map scale"); filled: fn.tool === "map"; onClicked: fn.tool = "map" }
        }

        // pacing counter
        Item {
            visible: fn.tool === "pace"
            y: 124; width: 858; height: 1150
            Caps { x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("PACES COUNTED"); color: "#777" }
            Text { x: 0; y: 30; width: 858; horizontalAlignment: Text.AlignHCenter; text: fn.paces
                   font.family: root.serif; font.pixelSize: root.fs(170); font.weight: Font.DemiBold }
            Text { x: 0; y: 270; width: 858; horizontalAlignment: Text.AlignHCenter
                   text: root.t("about %1 m walked", Math.round(NL.paceDistance(fn.paces, fn.paceLen)))
                   font.family: root.sans; font.pixelSize: root.fs(34); color: "#333" }
            Btn { x: 0; y: 350; width: 858; height: 170; size: 48; filled: true; label: root.t("+1 pace"); onClicked: fn.paces = fn.paces + 1 }
            Row { x: 0; y: 550; spacing: 16
                Btn { width: 421; height: 96; size: 30; label: root.t("Undo"); dim: fn.paces === 0; onClicked: fn.paces = Math.max(0, fn.paces - 1) }
                Btn { width: 421; height: 96; size: 30; label: root.t("Reset"); dim: fn.paces === 0; onClicked: fn.paces = 0 } }
            Caps { x: 0; y: 690; width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("PACE LENGTH"); color: "#777" }
            Row { x: 0; y: 720; spacing: 16
                Btn { width: 200; height: 96; size: 30; label: "−1 cm"; onClicked: fn.setPaceLen(fn.paceLen - 0.01) }
                Text { width: 250; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                       text: fn.paceLen.toFixed(2) + " m"; font.family: root.serif; font.pixelSize: root.fs(48); font.weight: Font.DemiBold }
                Btn { width: 200; height: 96; size: 30; label: "+1 cm"; onClicked: fn.setPaceLen(fn.paceLen + 0.01) } }
            Btn { x: 0; y: 860; width: 858; height: 110; size: 30; dim: fn.paces === 0
                  label: root.t("Calibrate: this walk was 100 m")
                  onClicked: if (fn.paces > 0) fn.setPaceLen(NL.paceFromCalibration(100, fn.paces)) }
            Caps { x: 4; y: 1000; width: 850; wrapMode: Text.WordWrap; color: "#777"
                   text: root.t("To calibrate, walk exactly 100 m on flat ground, count your paces, then tap Calibrate. Each pace is counted on one foot touching down.") }
        }

        // bearing calculator
        Item {
            visible: fn.tool === "bearing"
            y: 124; width: 858; height: 1150
            Caps { x: 0; y: 0; width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("MAGNETIC BEARING"); color: "#777" }
            Text { x: 0; y: 30; width: 858; horizontalAlignment: Text.AlignHCenter; text: fn.brg + "°"
                   font.family: root.serif; font.pixelSize: root.fs(150); font.weight: Font.DemiBold }
            Text { x: 0; y: 240; width: 858; horizontalAlignment: Text.AlignHCenter; text: NL.compassPoint(fn.brg)
                   font.family: root.sans; font.pixelSize: root.fs(36); color: "#333" }
            Row { x: 0; y: 330; spacing: 12
                Btn { width: 200; height: 96; size: 32; label: "−10°"; onClicked: fn.step(-10) }
                Btn { width: 200; height: 96; size: 32; label: "−1°"; onClicked: fn.step(-1) }
                Btn { width: 200; height: 96; size: 32; label: "+1°"; onClicked: fn.step(1) }
                Btn { width: 200; height: 96; size: 32; label: "+10°"; onClicked: fn.step(10) } }
            Text { x: 0; y: 470; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(34)
                   text: root.t("Back bearing: %1° (%2)", NL.backBearing(fn.brg), NL.compassPoint(NL.backBearing(fn.brg))) }
            Caps { x: 0; y: 560; width: 858; text: root.t("DECLINATION %1", fn.declText()); color: "#777" }
            Row { x: 0; y: 596; spacing: 16
                Btn { width: 200; height: 96; size: 30; label: "−1°"; onClicked: fn.shiftDecl(-1) }
                Btn { width: 200; height: 96; size: 30; label: "+1°"; onClicked: fn.shiftDecl(1) }
                Btn { width: 200; height: 96; size: 30; label: root.t("Zero"); dim: fn.decl === 0; onClicked: { fn.decl = 0; fn.save() } } }
            Text { x: 0; y: 730; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(34)
                   text: root.t("True bearing (for the map): %1°", NL.magToTrue(fn.brg, fn.decl)) }
            Caps { x: 4; y: 830; width: 850; wrapMode: Text.WordWrap; color: "#777"
                   text: root.t("Declination is east (E, positive) or west (W, negative). The value printed on the map margin is the one to use.") }
        }

        // map scale calculator
        Item {
            visible: fn.tool === "map"
            y: 124; width: 858; height: 1150
            Caps { x: 0; y: 0; width: 858; text: root.t("MAP SCALE"); color: "#777" }
            Row { x: 0; y: 30; spacing: 12
                Repeater {
                    model: ["1:25 000", "1:50 000", "1:100 000"]
                    Btn { width: 274; height: 96; size: 28; label: modelData; filled: fn.scaleIx === index
                          onClicked: { fn.scaleIx = index; fn.save() } }
                }
            }
            Caps { x: 0; y: 170; width: 858; text: root.t("DISTANCE ON THE MAP"); color: "#777" }
            Text { x: 0; y: 200; width: 858; horizontalAlignment: Text.AlignHCenter; text: fn.mapCm.toFixed(1) + " cm"
                   font.family: root.serif; font.pixelSize: root.fs(130); font.weight: Font.DemiBold }
            Row { x: 0; y: 380; spacing: 16
                Btn { width: 274; height: 110; size: 32; label: "−0.5 cm"; dim: fn.mapCm <= 0; onClicked: fn.mapCm = Math.max(0, fn.mapCm - 0.5) }
                Btn { width: 274; height: 110; size: 32; label: "+0.5 cm"; onClicked: fn.mapCm = fn.mapCm + 0.5 }
                Btn { width: 274; height: 110; size: 32; label: root.t("Reset"); dim: fn.mapCm === 0; onClicked: fn.mapCm = 0 } }
            Caps { x: 0; y: 560; width: 858; text: root.t("GROUND DISTANCE"); color: "#777" }
            Text { x: 0; y: 590; width: 858; horizontalAlignment: Text.AlignHCenter
                   text: Math.round(fn.groundM) + " m" + (fn.groundM >= 1000 ? "  (" + (fn.groundM / 1000).toFixed(2) + " km)" : "")
                   font.family: root.serif; font.pixelSize: root.fs(84); font.weight: Font.DemiBold; color: root.blue }
            Caps { x: 4; y: 720; width: 850; wrapMode: Text.WordWrap; color: "#777"
                   text: root.t("Measure with a ruler or the edge of a card along the route, in cm, then read the ground distance. Use the scale printed on your map.") }
        }
    }
}
