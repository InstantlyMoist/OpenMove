import QtQuick
// Sensors & tools: spirit level / angle finder, on-screen ruler, and a live device readout
// (accelerometer, temperature, battery health, pen battery). Read-only access via sys.readSys().
Item {
    id: sn
    property int tab: 0                       // 0 level, 1 ruler, 2 device
    // accelerometer, normalised to g (after the chip's mount matrix: x, -y, -z)
    property real gx: 0
    property real gy: 0
    property real gz: 1
    property bool accelOk: true
    // calibration (degrees), saved
    property real offRoll: 0
    property real offPitch: 0
    property real offEdge: 0
    property real pxPerMm: 264 / 25.4         // panel is 264 ppi; user-adjustable
    property bool held: false
    property real heldValue: 0
    property var info: ({})

    readonly property string acc: "/sys/bus/iio/devices/iio:device1/"
    readonly property string bat: "/sys/class/power_supply/max77818_battery/"
    readonly property bool flat: Math.abs(gz) > 0.80        // lying on its back (or face)
    readonly property real roll: Math.atan2(gx, gz) * 180 / Math.PI - offRoll
    readonly property real pitch: Math.atan2(gy, gz) * 180 / Math.PI - offPitch
    // standing on an edge: angle of the long edge from vertical (0 = upright portrait)
    readonly property real edge: Math.atan2(gx, gy) * 180 / Math.PI - offEdge
    readonly property real tilt: Math.acos(Math.max(-1, Math.min(1, gz / Math.max(0.01, Math.sqrt(gx*gx + gy*gy + gz*gz))))) * 180 / Math.PI

    function num(path) { var t = sys.readSys(path); return t === "" ? NaN : Number(t) }
    function readAccel() {
        var x = num(acc + "in_accel_x_raw"), y = num(acc + "in_accel_y_raw"), z = num(acc + "in_accel_z_raw")
        if (isNaN(x) || isNaN(z)) { accelOk = false; return }
        accelOk = true
        var m = Math.sqrt(x*x + y*y + z*z) || 1
        var nx = x / m, ny = -y / m, nz = -z / m
        // light smoothing; skip tiny changes so the e-paper panel doesn't flash constantly
        var a = 0.5
        nx = gx + (nx - gx) * a; ny = gy + (ny - gy) * a; nz = gz + (nz - gz) * a
        if (Math.abs(nx - gx) + Math.abs(ny - gy) + Math.abs(nz - gz) > 0.004) { gx = nx; gy = ny; gz = nz }
    }
    function readInfo() {
        var o = {}
        o.cap = num(bat + "capacity"); o.status = sys.readSys(bat + "status")
        o.cycles = num(bat + "cycle_count"); o.health = sys.readSys(bat + "health")
        o.full = num(bat + "charge_full"); o.design = num(bat + "charge_full_design")
        o.volt = num(bat + "voltage_now") / 1e6; o.cur = num(bat + "current_avg")
        o.btemp = num(bat + "temp") / 10
        o.tte = num(bat + "time_to_empty_now"); o.ttf = num(bat + "time_to_full_now")
        o.pen = num("/sys/class/power_supply/elants-marker-battery/capacity")
        var t = "/sys/bus/iio/devices/iio:device2/"
        o.atemp = (num(t + "in_temp_raw") + num(t + "in_temp_offset")) * num(t + "in_temp_scale") / 1000
        o.cpu = num("/sys/class/thermal/thermal_zone0/temp") / 1000
        info = o
    }
    function save() { sys.writeData("sensors", JSON.stringify({ r: offRoll, p: offPitch, e: offEdge, ppm: pxPerMm })) }
    function zero() {
        if (flat) { offRoll += roll; offPitch += pitch } else offEdge += edge
        save()
    }
    function resetZero() { offRoll = 0; offPitch = 0; offEdge = 0; save() }
    function tmp(c) { return fmt(root.imperial ? c * 9 / 5 + 32 : c, 1) + " " + root.tempUnit() }
    function fmt(v, d) { if (isNaN(v)) return "–"; var t = v.toFixed(d); return /^-0(\.0+)?$/.test(t) ? t.slice(1) : t }
    function mins(m) { return isNaN(m) || m <= 0 ? "–" : root.t("%1 h %2 min", Math.floor(m / 3600), Math.floor(m % 3600 / 60)) }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("sensors") || "null")
              if (o) { offRoll = o.r || 0; offPitch = o.p || 0; offEdge = o.e || 0; pxPerMm = o.ppm || pxPerMm } } catch (e) {}
        var t = String(root.page).split("#")[1]
        if (t === "ruler") tab = 1; else if (t === "device") tab = 2
        readAccel(); readInfo()
    }
    Timer { running: sn.tab === 0 && !sn.held; interval: 450; repeat: true; onTriggered: sn.readAccel() }
    Timer { running: sn.tab === 2; interval: 2000; repeat: true; onTriggered: { sn.readAccel(); sn.readInfo() } }

    AppHeader { id: hd; title: root.t("Sensors"); note: [root.t("SPIRIT LEVEL"), root.t("RULER"), root.t("DEVICE")][sn.tab] }

    Row {
        id: tabs; y: hd.y + hd.height + 8; spacing: 18
        Repeater { model: [root.t("Level"), root.t("Ruler"), root.t("Device")]
            Btn { width: 274; label: modelData; filled: sn.tab === index; onClicked: sn.tab = index } }
    }

    // ───────────── LEVEL ─────────────
    Item {
        visible: sn.tab === 0; y: tabs.y + 120; width: 858; height: 1300
        Serif { visible: !sn.accelOk; width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("Accelerometer not readable"); color: root.accent }

        // flat: bubble
        Item {
            visible: sn.flat && sn.accelOk; width: 858; height: 760
            readonly property real r: 330
            readonly property bool level: Math.abs(sn.roll) < 0.5 && Math.abs(sn.pitch) < 0.5
            Rectangle { x: 429 - parent.r; y: 20; width: parent.r * 2; height: width; radius: width / 2
                color: parent.level ? "#d6eedc" : "white"; border.width: 4; border.color: "black" }
            Rectangle { x: 429 - 110; y: 20 + parent.r - 110; width: 220; height: 220; radius: 110; color: "transparent"; border.width: 2; border.color: "#999" }
            Rectangle { x: 429 - 1; y: 20; width: 2; height: parent.r * 2; color: "#ccc" }
            Rectangle { x: 429 - parent.r; y: 20 + parent.r - 1; width: parent.r * 2; height: 2; color: "#ccc" }
            // bubble floats to the raised side; full scale = 10 degrees
            Rectangle {
                readonly property real k: (parent.r - 60) / 10
                readonly property real dx: Math.max(-10, Math.min(10, -sn.roll)) * k
                readonly property real dy: Math.max(-10, Math.min(10, sn.pitch)) * k
                width: 120; height: 120; radius: 60
                x: 429 - 60 + dx; y: 20 + parent.r - 60 + dy
                color: parent.level ? root.green : "#1c1c1c"
            }
            Serif { y: 20 + parent.r * 2 + 30; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(64); font.weight: Font.DemiBold
                color: parent.level ? root.green : "black"
                text: parent.level ? root.t("Level") : sn.fmt(Math.sqrt(sn.roll*sn.roll + sn.pitch*sn.pitch), 1) + "°" }
            Row { y: 20 + parent.r * 2 + 130; anchors.horizontalCenter: parent.horizontalCenter; spacing: 60
                Caps { text: root.t("LEFT–RIGHT  %1°", sn.fmt(sn.roll, 1)); font.pixelSize: root.fs(22) }
                Caps { text: root.t("FRONT–BACK  %1°", sn.fmt(sn.pitch, 1)); font.pixelSize: root.fs(22) } }
        }

        // on an edge: angle finder
        Item {
            visible: !sn.flat && sn.accelOk; width: 858; height: 760
            readonly property real v: sn.held ? sn.heldValue : sn.edge
            readonly property real off: ((v % 90) + 90) % 90 > 45 ? ((v % 90) + 90) % 90 - 90 : ((v % 90) + 90) % 90
            readonly property bool plumb: Math.abs(off) < 0.5
            Caps { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("STAND THE TABLET ON AN EDGE, OR HOLD IT AGAINST A SURFACE"); color: "#777"; font.pixelSize: root.fs(18) }
            Text { y: 50; width: 858; horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(220); font.weight: Font.DemiBold
                color: parent.plumb ? root.green : "black"; text: sn.fmt(Math.abs(parent.v), 1) + "°" }
            Serif { y: 330; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(36); color: parent.plumb ? root.green : "#555"
                text: parent.plumb ? root.t("Plumb / level") : root.t("Off by %1° from the nearest right angle", sn.fmt(Math.abs(parent.off), 1)) }
            // a line that stays vertical in the world
            Rectangle { x: 429 - 3; y: 420; width: 6; height: 300; color: root.accent; transformOrigin: Item.Center; rotation: -parent.v
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 30; height: 30; radius: 15; color: root.accent } }
            Rectangle { x: 429 - 1; y: 420; width: 2; height: 300; color: "#bbb" }
        }

        Serif { y: 900; x: 30; width: 798; wrapMode: Text.WordWrap; font.pixelSize: root.fs(27); color: "#666"
            text: sn.flat ? root.t("Lay the tablet on its back on the surface. The bubble drifts to the high side. Total tilt from flat: %1°.", sn.fmt(sn.tilt, 1))
                          : root.t("Hold an edge of the tablet against a wall, shelf or picture frame to read its angle. Hold freezes the reading so you can look at it.") }
        Row { y: 1040; spacing: 18
            Btn { width: 274; label: sn.held ? root.t("Release") : root.t("Hold"); filled: sn.held; onClicked: { sn.heldValue = sn.edge; sn.held = !sn.held } }
            Btn { width: 274; label: root.t("Set zero here"); onClicked: sn.zero() }
            Btn { width: 274; label: root.t("Reset zero"); dim: sn.offRoll === 0 && sn.offPitch === 0 && sn.offEdge === 0; onClicked: sn.resetZero() } }
    }

    // ───────────── RULER ─────────────
    Item {
        id: ruler
        visible: sn.tab === 1; y: tabs.y + 116; width: 858; height: 1696 - 48 - y - 120
        readonly property int mm: Math.floor(height / sn.pxPerMm)
        // millimetre scale down the left edge
        Repeater { model: ruler.mm + 1
            Rectangle { y: index * sn.pxPerMm; x: 0; height: 2
                width: index % 10 === 0 ? 120 : index % 5 === 0 ? 80 : 45; color: "black"
                Text { visible: index % 10 === 0; x: parent.width + 10; anchors.verticalCenter: parent.verticalCenter
                       text: index / 10; font.family: root.sans; font.pixelSize: root.fs(32); font.weight: Font.DemiBold } } }
        // inch scale down the right edge (1/8 in ticks)
        Repeater { model: Math.floor(ruler.height / (sn.pxPerMm * 25.4 / 8)) + 1
            Rectangle { y: index * sn.pxPerMm * 25.4 / 8; x: 858 - width; height: 2
                width: index % 8 === 0 ? 120 : index % 4 === 0 ? 85 : index % 2 === 0 ? 60 : 40; color: "black"
                Text { visible: index % 8 === 0; x: -implicitWidth - 10; anchors.verticalCenter: parent.verticalCenter
                       text: index / 8; font.family: root.sans; font.pixelSize: root.fs(32); font.weight: Font.DemiBold; color: root.blue } } }
        Column { anchors.centerIn: parent; spacing: 14; width: 520
            Caps { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.t("CM LEFT · INCHES RIGHT"); color: "#777" }
            Serif { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#666"
                text: root.t("Zero is at the top tick. %1 cm of scale. If a real ruler disagrees, nudge the calibration.", (ruler.mm / 10).toFixed(1)) }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
                Btn { width: 120; label: "−"; onClicked: { sn.pxPerMm = Math.max(9, sn.pxPerMm - 0.02); sn.save() } }
                Caps { width: 200; height: 96; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                       text: root.t("%1 PPI", (sn.pxPerMm * 25.4).toFixed(1)) }
                Btn { width: 120; label: "+"; onClicked: { sn.pxPerMm = Math.min(12, sn.pxPerMm + 0.02); sn.save() } } }
            Btn { anchors.horizontalCenter: parent.horizontalCenter; width: 300; label: root.t("Reset to 264"); size: 26
                  dim: Math.abs(sn.pxPerMm - 264 / 25.4) < 0.001; onClicked: { sn.pxPerMm = 264 / 25.4; sn.save() } }
        }
    }

    // ───────────── DEVICE ─────────────
    Column {
        visible: sn.tab === 2; y: tabs.y + 124; width: 858; spacing: 0
        Repeater {
            model: [
                [root.t("ROOM TEMPERATURE"), sn.tmp(sn.info.atemp), root.t("Motion-chip sensor. Reads a little high while charging or after heavy use.")],
                [root.t("BATTERY TEMPERATURE"), sn.tmp(sn.info.btemp), root.t("CPU %1", sn.tmp(sn.info.cpu))],
                [root.t("BATTERY"), sn.fmt(sn.info.cap, 0) + " %  ·  " + root.t(sn.info.status || "–"),
                    sn.info.status === "Charging" ? (sn.info.ttf > 0 ? root.t("Full in %1", sn.mins(sn.info.ttf)) : root.t("Topping up")) : (sn.info.tte > 0 ? root.t("Empty in about %1", sn.mins(sn.info.tte)) : root.t("Estimating time left"))],
                [root.t("BATTERY HEALTH"), root.t("%1 % of design", sn.fmt(sn.info.full / sn.info.design * 100, 0)),
                    root.t("%1 charge cycles · %2 · %3 V · %4 mAh", sn.fmt(sn.info.cycles, 0), root.t(sn.info.health || "–"), sn.fmt(sn.info.volt, 2), sn.fmt(sn.info.full / 1000, 0))],
                [root.t("PEN"), sn.fmt(sn.info.pen, 0) + " %", root.t("Marker battery, as last reported by the pen")],
                [root.t("MOTION"), sn.flat ? root.t("Lying flat") : Math.abs(sn.gx) > Math.abs(sn.gy) ? root.t("Landscape") : root.t("Portrait"),
                    root.t("x %1 g · y %2 g · z %3 g · tilt %4°", sn.fmt(sn.gx, 2), sn.fmt(sn.gy, 2), sn.fmt(sn.gz, 2), sn.fmt(sn.tilt, 0))]
                // battery status and health as the kernel reports them:
                // t: "Charging"
                // t: "Discharging"
                // t: "Full"
                // t: "Not charging"
                // t: "Unknown"
                // t: "Good"
            ]
            Item { width: 858; height: 186
                Rectangle { width: 858; height: 1; color: "#ccc" }
                Caps { x: 10; y: 24; text: modelData[0]; color: "#777"; font.pixelSize: root.fs(18) }
                Serif { x: 10; y: 52; text: modelData[1]; font.pixelSize: root.fs(56); font.weight: Font.DemiBold }
                Serif { x: 10; y: 130; width: 838; elide: Text.ElideRight; text: modelData[2]; font.pixelSize: root.fs(24); color: "#666" } }
        }
        Caps { topPadding: 20; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#666"; font.pixelSize: root.fs(18)
               text: root.t("UPDATES EVERY 2 SECONDS WHILE OPEN") }
    }
}
