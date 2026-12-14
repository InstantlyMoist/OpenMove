import QtQuick
import "CalendarLib.js" as CL
Item {
    id: cal
    property int offset: 0
    readonly property int monthKey: root.now.getFullYear() * 12 + root.now.getMonth()     // changes once a month, not every minute
    readonly property date first: new Date(Math.floor(monthKey / 12), monthKey % 12 + offset, 1)
    readonly property var hol: root.holidays(first.getFullYear())
    readonly property date gridStart: new Date(first.getFullYear(), first.getMonth(), 1 - ((first.getDay() - root.weekStart + 7) % 7))
    function holidayOf(d) { for (var i = 0; i < hol.length; i++) if (root.sameDay(hol[i][0], d)) return hol[i][1]; return "" }
    // events: data/calendar.json; one scribble per month: data/calendar_notes.json
    property var events: CL.parse(sys.readData("calendar"))
    readonly property var marks: CL.marks(events)
    property date sel: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
    readonly property string selKey: CL.key(sel)
    readonly property var dayEvents: CL.on(events, selKey)
    readonly property string noteKey: CL.key(first).slice(0, 7)
    property bool adding: false
    property bool kbOn: true
    property int nMin: 540                    // new event time in minutes, -1 = all day
    property bool nYearly: false
    property bool erasing: false
    function saveEvents(a) { events = a; sys.writeData("calendar", JSON.stringify(a)) }
    function addEvent() {
        var s = kb.text.trim(); if (!s) return
        saveEvents(events.concat([{ d: selKey, t: nMin < 0 ? "" : CL.p2(Math.floor(nMin / 60)) + ":" + CL.p2(nMin % 60), s: s, y: nYearly }]))
        adding = false; kb.text = ""
    }
    function delEvent(e) { saveEvents(events.filter(function (x) { return x !== e })) }
    function openAdd() { kb.text = ""; nMin = 540; nYearly = false; kbOn = true; adding = true }
    onOffsetChanged: { flushNotes(); sel = offset === 0 ? new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()) : first; loadNotes() }
    function readNotes() { try { return JSON.parse(sys.readData("calendar_notes") || "{}") } catch (e) { return {} } }
    function loadNotes() { pad.strokes = CL.unpack(readNotes()[noteKey]) }
    // saving waits for a quiet moment after the last stroke (and runs when the month or the page changes),
    // so writing never stops to read and rewrite the file
    property var pendingNote: null
    function saveNotes() { pendingNote = { key: noteKey, packed: CL.pack(pad.strokes) }; noteSaveT.restart() }
    function flushNotes() {
        noteSaveT.stop()
        if (!pendingNote) return
        var o = readNotes(); o[pendingNote.key] = pendingNote.packed
        if (!o[pendingNote.key].length) delete o[pendingNote.key]
        pendingNote = null
        sys.writeData("calendar_notes", JSON.stringify(o))
    }
    Timer { id: noteSaveT; interval: 1500; onTriggered: cal.flushNotes() }
    Component.onDestruction: flushNotes()
    function eraseAt(x, y) {                  // removes strokes with a point near (x, y) of the pad
        var w = pad.width, h = pad.height, keep = pad.strokes.filter(function (s) {
            for (var i = 0; i < s.pts.length; i++) if (Math.abs(s.pts[i][0] * w - x) + Math.abs(s.pts[i][1] * h - y) < 30) return false
            return true })
        if (keep.length !== pad.strokes.length) { pad.strokes = keep; saveNotes() }
    }
    Component.onCompleted: loadNotes()

    Header { id: chh; title: root.t("Calendar") }
    Item {
        id: monthBar
        anchors.top: chh.bottom; width: 858; height: 80
        Text { anchors.verticalCenter: parent.verticalCenter; text: root.fmtDate(cal.first, "MMMM"); font.family: root.serif; font.pixelSize: root.fs(60); font.weight: Font.DemiBold }
        Caps { anchors.right: navRow.left; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; text: cal.first.getFullYear(); color: "#777"; font.pixelSize: root.fs(22) }
        Row {
            id: navRow; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Button { width: 90; height: 72; label: "‹"; size: 44; onClicked: cal.offset-- }
            Button { width: 120; height: 72; label: root.t("Today"); size: 26; onClicked: cal.offset = 0 }
            Button { width: 90; height: 72; label: "›"; size: 44; onClicked: cal.offset++ }
        }
    }
    Grid {
        id: monthGrid
        anchors.top: monthBar.bottom; anchors.topMargin: 6
        columns: 8
        Repeater {
            model: { var n = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"], r = ["WK"]; for (var i = 0; i < 7; i++) r.push(n[(root.weekStart + i) % 7]); return r }
            Item { width: index === 0 ? 74 : 112; height: 36
                   Caps { anchors.centerIn: parent; text: index === 0 ? root.t("WK") : root.loc.dayName((root.weekStart + index - 1) % 7, Locale.ShortFormat).toUpperCase(); font.pixelSize: root.fs(18); color: index === 0 ? "#777" : (modelData === "SAT" || modelData === "SUN" ? "#777" : "black") } }
        }
        Repeater {
            model: 6 * 8
            Item {
                readonly property int row: Math.floor(index / 8)
                readonly property int col: index % 8
                readonly property date d: new Date(cal.gridStart.getFullYear(), cal.gridStart.getMonth(), cal.gridStart.getDate() + row * 7 + Math.max(0, col - 1))
                readonly property bool inMonth: d.getMonth() === cal.first.getMonth()
                readonly property bool today: root.sameDay(d, root.now)
                readonly property bool picked: col > 0 && root.sameDay(d, cal.sel)
                readonly property string hname: col > 0 ? cal.holidayOf(d) : ""
                readonly property bool hasEv: col > 0 && CL.marked(cal.marks, CL.key(d))
                width: col === 0 ? 74 : 112; height: 78
                Rectangle { visible: col > 0; width: parent.width; height: 1; color: "#ccc" }
                Rectangle { visible: picked; anchors.fill: parent; anchors.margins: 4; radius: 12; color: "transparent"; border.width: 3; border.color: "black" }
                Caps { visible: col === 0; anchors.centerIn: parent; text: root.isoWeek(new Date(d.getFullYear(), d.getMonth(), d.getDate() + (8 - root.weekStart) % 7)); color: "#777"; font.pixelSize: root.fs(18) }
                Rectangle {
                    visible: col > 0 && today
                    anchors.centerIn: parent; anchors.verticalCenterOffset: -4; width: 56; height: 56; radius: 28; color: "black"
                }
                Text {
                    visible: col > 0
                    anchors.centerIn: parent; anchors.verticalCenterOffset: -4
                    text: d.getDate()
                    font.family: root.serif; font.pixelSize: root.fs(38); font.weight: today || hname ? Font.DemiBold : Font.Normal
                    color: today ? "white" : !inMonth ? "#777" : hname ? root.accent : (d.getDay() === 0 || d.getDay() === 6 ? "#666" : "black")
                }
                Rectangle { visible: hname !== "" && inMonth && !today; width: 8; height: 8; radius: 4; color: root.accent
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: hasEv ? -10 : 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 3 }
                Rectangle { visible: hasEv; width: 10; height: 10; color: "black"; rotation: 45     // a small diamond: an event
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: hname !== "" && inMonth && !today ? 10 : 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 3 }
                MouseArea { anchors.fill: parent; enabled: col > 0 && !cal.adding; onClicked: cal.sel = d }
            }
        }
    }

    // the selected day: its events and the Add button
    Item {
        id: dayPanel
        visible: !cal.adding
        anchors.top: monthGrid.bottom; anchors.topMargin: 8; width: 858; height: 250
        Rectangle { width: parent.width; height: 3; color: "black" }
        Text { id: dpt; y: 12; width: 640; elide: Text.ElideRight; text: root.fmtDate(cal.sel, "dddd d MMMM"); font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
        Btn { anchors.right: parent.right; y: 6; width: 170; height: 64; size: 28; label: root.t("+ Add"); onClicked: cal.openAdd() }
        Text { id: dph; anchors.top: dpt.bottom; width: 640; elide: Text.ElideRight; color: root.accent; font.family: root.serif; font.pixelSize: root.fs(26)
               text: cal.holidayOf(cal.sel); visible: text !== ""; height: visible ? implicitHeight : 0 }
        Flickable {
            anchors.top: dph.bottom; anchors.topMargin: 6; anchors.bottom: parent.bottom; width: parent.width
            contentWidth: width; contentHeight: evCol.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: evCol; width: parent.width
                Serif { visible: cal.dayEvents.length === 0; text: root.t("No events"); color: "#777"; font.pixelSize: root.fs(28) }
                Repeater {
                    model: cal.dayEvents
                    Item {
                        width: 858; height: 56
                        Text { id: evt; width: 110; anchors.verticalCenter: parent.verticalCenter; text: modelData.t || root.t("All day"); font.family: root.sans; font.pixelSize: root.fs(modelData.t ? 26 : 20); font.weight: Font.Bold; color: "#555" }
                        Text { anchors.left: evt.right; anchors.right: del.left; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                               text: modelData.s + (modelData.y ? "  ↻" : ""); font.family: root.serif; font.pixelSize: root.fs(32) }
                        Rectangle { id: del; anchors.right: parent.right; width: 64; height: 48; anchors.verticalCenter: parent.verticalCenter; radius: 10; border.width: 2; color: "white"
                                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: root.fs(34); font.family: root.sans }
                                    MouseArea { anchors.fill: parent; onClicked: cal.delEvent(modelData) } }
                    }
                }
            }
        }
    }

    // scribble area: one note per month, written with the pen
    Item {
        id: noteArea
        visible: !cal.adding
        anchors.top: dayPanel.bottom; anchors.topMargin: 6; anchors.bottom: parent.bottom; width: 858
        Row {
            id: noteBar; height: 64; spacing: 10
            Caps { anchors.verticalCenter: parent.verticalCenter; width: 250; elide: Text.ElideRight; text: root.t("NOTES · %1", root.fmtDate(cal.first, "MMMM").toUpperCase()); color: "#777"; font.pixelSize: root.fs(18) }
            Btn { width: 180; height: 56; size: 24; label: cal.erasing ? root.t("Pen") : root.t("Erase"); filled: cal.erasing; onClicked: cal.erasing = !cal.erasing }
            Btn { width: 180; height: 56; size: 24; label: root.t("Undo"); dim: pad.strokes.length === 0
                  onClicked: if (pad.strokes.length) { pad.strokes = pad.strokes.slice(0, -1); cal.saveNotes() } }
            Btn { width: 180; height: 56; size: 24; label: root.t("Clear"); dim: pad.strokes.length === 0
                  onClicked: if (pad.strokes.length) { pad.strokes = []; cal.saveNotes() } }
        }
        ScribblePad {
            id: pad
            anchors.top: noteBar.bottom; anchors.bottom: parent.bottom; width: 858
            live: !cal.erasing; active: !cal.adding; visible: !cal.adding
            onFinished: (pts) => { if (pts.length) { pad.strokes = pad.strokes.concat([{ id: pad.strokes.length, by: "", col: "#000000", pts: pts }]); cal.saveNotes() } }
            MouseArea {
                anchors.fill: parent; enabled: cal.erasing; preventStealing: true
                onPressed: (m) => cal.eraseAt(m.x, m.y)
                onPositionChanged: (m) => cal.eraseAt(m.x, m.y)
            }
        }
    }

    // add an event: title (on-screen keyboard), all day or a time, optional yearly repeat
    Item {
        id: form
        visible: cal.adding
        anchors.top: monthGrid.bottom; anchors.topMargin: 8; width: 858; height: kb.y - y - 8
        Rectangle { width: parent.width; height: 3; color: "black" }
        Text { id: ft; y: 12; width: parent.width; elide: Text.ElideRight; text: root.t("New event · %1", root.fmtDate(cal.sel, "ddd d MMM")); font.family: root.serif; font.pixelSize: root.fs(32); font.weight: Font.DemiBold }
        Rectangle {
            id: fbox; anchors.top: ft.bottom; anchors.topMargin: 10; width: parent.width; height: 76; radius: 12; border.width: 3
            Serif { x: 16; width: parent.width - 32; height: parent.height; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; font.pixelSize: root.fs(36)
                    text: kb.text || root.t("Event title"); color: kb.text ? "black" : "#999" }
            MouseArea { anchors.fill: parent; onClicked: cal.kbOn = true }
        }
        Row {
            id: frow; anchors.top: fbox.bottom; anchors.topMargin: 10; spacing: 10; height: 72
            Btn { width: 150; height: 72; size: 26; label: cal.nMin < 0 ? root.t("All day") : root.t("At time"); filled: cal.nMin >= 0
                  onClicked: cal.nMin = cal.nMin < 0 ? 540 : -1 }
            Btn { width: 70; height: 72; size: 36; label: "−"; dim: cal.nMin < 0; onClicked: if (cal.nMin >= 0) cal.nMin = (cal.nMin - 60 + 1440) % 1440 }
            Text { width: 70; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: cal.nMin < 0 ? "--" : CL.p2(Math.floor(cal.nMin / 60)); font.family: root.serif; font.pixelSize: root.fs(44) }
            Btn { width: 70; height: 72; size: 36; label: "+"; dim: cal.nMin < 0; onClicked: if (cal.nMin >= 0) cal.nMin = (cal.nMin + 60) % 1440 }
            Text { width: 20; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: ":"; font.family: root.serif; font.pixelSize: root.fs(44) }
            Btn { width: 70; height: 72; size: 36; label: "−"; dim: cal.nMin < 0; onClicked: if (cal.nMin >= 0) cal.nMin = cal.nMin - cal.nMin % 60 + (cal.nMin % 60 + 55) % 60 }
            Text { width: 70; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: cal.nMin < 0 ? "--" : CL.p2(cal.nMin % 60); font.family: root.serif; font.pixelSize: root.fs(44) }
            Btn { width: 70; height: 72; size: 36; label: "+"; dim: cal.nMin < 0; onClicked: if (cal.nMin >= 0) cal.nMin = cal.nMin - cal.nMin % 60 + (cal.nMin % 60 + 5) % 60 }
        }
        Row {
            anchors.top: frow.bottom; anchors.topMargin: 10; spacing: 10
            Btn { width: 260; height: 72; size: 26; label: root.t("Every year"); filled: cal.nYearly; onClicked: cal.nYearly = !cal.nYearly }
            Btn { width: 270; height: 72; size: 28; label: root.t("Save"); filled: true; dim: !kb.text.trim(); onClicked: cal.addEvent() }
            Btn { width: 270; height: 72; size: 28; label: root.t("Cancel"); onClicked: { cal.adding = false; kb.text = "" } }
        }
    }
    Keyboard { id: kb; visible: cal.adding && cal.kbOn; anchors.bottom: parent.bottom; onEnter: cal.addEvent(); onHide: cal.kbOn = false }
}
