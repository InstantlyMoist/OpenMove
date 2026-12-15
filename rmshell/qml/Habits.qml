import QtQuick
import "HabitsLib.js" as HL
Item {
    id: hb
    // the list is yours to change (Edit): data/habits_list.json; until then these defaults
    property var habits: HL.DEFAULTS
    property bool editing: false
    property int delIdx: -1                // the habit whose Delete asks "Sure?"
    property int renIdx: -1                // the habit being renamed, -1 = adding a new one
    property bool typing: false
    readonly property real rowH: Math.min(128, Math.floor(1060 / Math.max(1, habits.length)))
    function saveList(l) { habits = l; sys.writeData("habits_list", JSON.stringify(l)) }
    function commitName() {
        var t = kb.text
        if (renIdx < 0) { var l = HL.add(habits, t); if (!l) { note = root.t("That name is empty, taken or the list is full."); return } saveList(l) }
        else {
            var r = HL.rename(habits, done, renIdx, t)
            if (!r) { note = root.t("That name is empty or already used."); return }
            saveList(r.list)
            if (r.done !== done) { done = r.done; sys.writeData("habits", JSON.stringify(r.done)) }
        }
        note = ""; typing = false; kb.text = ""
    }
    property string note: ""
    function openName(i) { renIdx = i; kb.text = i >= 0 ? habits[i] : ""; note = ""; delIdx = -1; typing = true }
    // t: "Water"
    // t: "Move"
    // t: "Read"
    // t: "Outside"
    // t: "No phone in bed"
    // t: "Sleep by 23:30"
    // t: "Journal"
    property var done: ({})             // "YYYY-MM-DD|habit" -> true
    property int weekOffset: 0
    readonly property date monday: { var d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate() - ((root.now.getDay() - root.weekStart + 7) % 7) + 7 * weekOffset); return d }
    function key(d, h) { return root.fmtDate(d, "yyyy-MM-dd") + "|" + h }
    function day(i) { return new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + i) }
    function toggle(d, h) { var o = JSON.parse(JSON.stringify(done)); var k = key(d, h); if (o[k]) delete o[k]; else o[k] = true; done = o; sys.writeData("habits", JSON.stringify(o)) }
    function streak(h) { var n = 0, d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()); if (!done[key(d, h)]) d.setDate(d.getDate() - 1)
                         while (done[key(d, h)]) { n++; d.setDate(d.getDate() - 1) } return n }
    Component.onCompleted: { habits = HL.parseList(sys.readData("habits_list")); try { done = JSON.parse(sys.readData("habits") || "{}") } catch (e) { done = {} } }
    AppHeader { id: hd; title: root.t("Habits"); note: root.t("WEEK %1", root.isoWeek(hb.day((4 - root.weekStart + 7) % 7))) }
    Row {
        id: head; visible: !hb.typing && !hb.editing; anchors.top: hd.bottom; anchors.topMargin: 20; x: 300
        Repeater { model: 7
            Column { width: 70
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: root.fmtDate(hb.day(index), "ddd").charAt(0).toUpperCase(); color: root.sameDay(hb.day(index), root.now) ? root.accent : "#777" }
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: hb.day(index).getDate(); font.pixelSize: root.fs(18); color: "#666" } } }
    }
    Column {
        id: grid; anchors.top: head.bottom; anchors.topMargin: 14; visible: !hb.typing
        Repeater {
            model: hb.habits
            Item {
                width: 858; height: hb.rowH
                readonly property string h: modelData
                Rectangle { width: parent.width; height: 1; color: "#ccc" }
                Column { anchors.verticalCenter: parent.verticalCenter; width: 290; spacing: 2
                    Serif { text: root.t(h); font.pixelSize: root.fs(36); width: 290; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26 }
                    Caps { text: root.t("%1 DAY STREAK", hb.streak(h)); font.pixelSize: root.fs(18); color: hb.streak(h) >= 3 ? root.accent : "#666" } }
                Row { x: 300; anchors.verticalCenter: parent.verticalCenter; visible: !hb.editing
                    Repeater { model: 7
                        Item { width: 70; height: 70
                            readonly property date d: hb.day(index)
                            readonly property bool on: hb.done[hb.key(d, h)] === true
                            readonly property bool future: d > root.now
                            Rectangle { anchors.centerIn: parent; width: 56; height: 56; radius: 28
                                        color: parent.on ? root.green : "white"; border.width: 3; border.color: parent.future ? "#ddd" : parent.on ? root.green : "black" }
                            MouseArea { anchors.fill: parent; onClicked: if (!parent.future) hb.toggle(parent.d, h) } } } }
                Row { x: 334; anchors.verticalCenter: parent.verticalCenter; spacing: 8; visible: hb.editing
                    Btn { width: 64; height: 72; size: 30; label: "\u25b2"; dim: index === 0; onClicked: { if (index > 0) { hb.delIdx = -1; hb.saveList(HL.move(hb.habits, index, -1)) } } }
                    Btn { width: 64; height: 72; size: 30; label: "\u25bc"; dim: index === hb.habits.length - 1; onClicked: { if (index < hb.habits.length - 1) { hb.delIdx = -1; hb.saveList(HL.move(hb.habits, index, 1)) } } }
                    Btn { width: 190; height: 72; size: 26; label: root.t("Rename"); onClicked: hb.openName(index) }
                    Btn { width: 178; height: 72; size: 26; label: hb.delIdx === index ? root.t("Sure?") : root.t("Delete"); filled: hb.delIdx === index
                          onClicked: { if (hb.delIdx === index) { hb.delIdx = -1; hb.saveList(HL.remove(hb.habits, index)) } else hb.delIdx = index } } }
            }
        }
    }
    Serif { visible: hb.editing && !hb.typing && hb.habits.length === 0; anchors.top: head.bottom; anchors.topMargin: 40; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#555"
            text: root.t("No habits yet. Tap Add habit.") }
    Row {
        visible: !hb.typing; anchors.bottom: parent.bottom; spacing: 12
        Btn { visible: !hb.editing; width: 205; label: root.t("‹ Week"); onClicked: hb.weekOffset-- }
        Btn { visible: !hb.editing; width: 205; label: root.t("This week"); onClicked: hb.weekOffset = 0 }
        Btn { visible: !hb.editing; width: 205; label: root.t("Week ›"); dim: hb.weekOffset >= 0; onClicked: if (hb.weekOffset < 0) hb.weekOffset++ }
        Btn { visible: !hb.editing; width: 205; label: root.t("Edit"); onClicked: { hb.delIdx = -1; hb.editing = true } }
        Btn { visible: hb.editing; width: 423; label: root.t("Add habit"); dim: hb.habits.length >= HL.MAX; onClicked: if (hb.habits.length < HL.MAX) hb.openName(-1) }
        Btn { visible: hb.editing; width: 423; label: root.t("Done"); filled: true; onClicked: { hb.delIdx = -1; hb.editing = false } }
    }
    // name form: rename a habit or add one
    Item {
        visible: hb.typing; anchors.top: hd.bottom; anchors.topMargin: 20; width: 858; height: kb.y - y - 8
        Serif { id: ftitle; width: parent.width; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: hb.renIdx >= 0 ? root.t("Rename habit") : root.t("New habit") }
        Rectangle { id: fld; y: 70; width: parent.width; height: 96; radius: 14; border.width: 3; border.color: "black"
            Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(40)
                   text: kb.text || root.t("Habit name"); color: kb.text ? "black" : "#999" } }
        Caps { y: 180; width: parent.width; wrapMode: Text.WordWrap; visible: hb.note !== ""; text: hb.note; color: root.accent; font.pixelSize: root.fs(20) }
        Row { y: 230; spacing: 18
            Btn { width: 420; height: 84; size: 30; label: root.t("Save"); filled: true; dim: !kb.text.trim(); onClicked: hb.commitName() }
            Btn { width: 420; height: 84; size: 30; label: root.t("Cancel"); onClicked: { hb.typing = false; hb.note = ""; kb.text = "" } } }
    }
    Keyboard { id: kb; visible: hb.typing; anchors.bottom: parent.bottom; onEnter: hb.commitName(); onHide: { hb.typing = false; hb.note = "" } }
}
