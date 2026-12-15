import QtQuick
import "RemindersLib.js" as RL
Item {
    id: rm
    property var list: []
    property bool editing: false              // Edit mode: tap a reminder to change it, Delete removes it
    property int delId: -1                    // the reminder whose Delete asks "Sure?"
    property bool form: false                 // the add / change form
    property int formId: -1                   // -1 = a new reminder
    property bool kbOn: false
    property real fDay: 0                     // chosen day (local midnight, ms), 0 = no date
    property bool fTime: false
    property int fHour: 9
    property int fMin: 0
    property string note: ""
    readonly property var sorted: RL.sort(list)
    readonly property int openCount: list.filter(function (r) { return !r.done }).length
    readonly property int doneCount: list.length - openCount
    // t: "overdue"
    // t: "today"
    // t: "tomorrow"
    function save(l) { list = l; sys.writeData("reminders", JSON.stringify(l)) }
    function reload() { list = RL.parse(sys.readData("reminders")) }
    Component.onCompleted: reload()
    Connections { target: web; function onDataChanged(n) { if (n === "reminders") rm.reload() } }
    function today() { return RL.dayStart(root.now.getTime()) }
    function shiftDay(n) { var b = fDay > 0 ? fDay : today(); var d = new Date(b); fDay = new Date(d.getFullYear(), d.getMonth(), d.getDate() + n).getTime() }
    function composed() {
        if (fDay <= 0) return 0
        var d = new Date(fDay)
        return fTime ? new Date(d.getFullYear(), d.getMonth(), d.getDate(), fHour, fMin).getTime() : fDay
    }
    function openForm(r) {
        formId = r ? r.id : -1; delId = -1; note = ""; form = true
        kb.text = r ? r.text : ""
        if (r && r.due > 0) { fDay = RL.dayStart(r.due); fTime = r.time; var d = new Date(r.due); fHour = r.time ? d.getHours() : 9; fMin = r.time ? d.getMinutes() : 0 }
        else { fDay = 0; fTime = false; fHour = 9; fMin = 0 }
        kbOn = !r
    }
    function commit() {
        var l = formId < 0 ? RL.add(list, kb.text, composed(), fTime) : RL.update(list, formId, kb.text, composed(), fTime)
        if (!l) { note = root.t("Type what to remember first."); return }
        save(l); form = false; kbOn = false; kb.text = ""; note = ""
    }
    function dayText(ms) {
        var diff = Math.round((ms - today()) / 86400000)
        var f = root.fmtDate(new Date(ms), "ddd d MMM")
        return diff === 0 ? f + " · " + root.t("today") : diff === 1 ? f + " · " + root.t("tomorrow") : f
    }
    function pad2(n) { return (n < 10 ? "0" : "") + n }

    AppHeader { id: hd; title: root.t("Reminders"); note: rm.openCount ? root.t("%1 OPEN", rm.openCount) : root.t("ALL DONE") }

    // ── the list ──
    Flickable {
        visible: !rm.form; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: bar.y - y - 12
        contentWidth: width; contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; width: 858
            Repeater { model: rm.sorted
                Item {
                    width: 858; height: 104
                    readonly property bool late: RL.overdue(modelData, root.now.getTime())
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Rectangle { id: cb; x: 4; anchors.verticalCenter: parent.verticalCenter; width: 60; height: 60; radius: 10; border.width: 3; border.color: "black"
                                color: modelData.done ? "black" : "white"
                                Text { anchors.centerIn: parent; visible: modelData.done; text: "✓"; color: "white"; font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold } }
                    MouseArea { x: 0; width: 90; height: parent.height; enabled: !rm.editing; onClicked: { rm.delId = -1; rm.save(RL.toggle(rm.list, modelData.id)) } }
                    Column { x: 90; anchors.verticalCenter: parent.verticalCenter; width: rm.editing ? 490 : 760; spacing: 2
                        Serif { width: parent.width; elide: Text.ElideRight; text: modelData.text; font.pixelSize: root.fs(36); color: modelData.done ? "#999" : "black"; font.strikeout: modelData.done }
                        Caps { width: parent.width; elide: Text.ElideRight; visible: text !== ""; font.pixelSize: root.fs(20); color: late ? root.accent : "#777"
                               text: root.caps(RL.when(modelData, root.now.getTime(), root.t, root.fmtDate, root.clock24)) } }
                    MouseArea { x: 90; width: 500; height: parent.height; enabled: rm.editing; onClicked: rm.openForm(modelData) }
                    Btn { visible: rm.editing; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 250; height: 76; size: 28
                          label: rm.delId === modelData.id ? root.t("Sure?") : root.t("Delete"); filled: rm.delId === modelData.id
                          onClicked: { if (rm.delId === modelData.id) { rm.delId = -1; rm.save(RL.remove(rm.list, modelData.id)) } else rm.delId = modelData.id } }
                }
            }
            Rectangle { width: 858; height: 1; color: "#ccc"; visible: rm.list.length > 0 }
        }
    }
    Serif { visible: !rm.form && rm.list.length === 0; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#555"
            text: root.t("No reminders. Tap Add to make one.") }
    Row { id: bar; visible: !rm.form; anchors.bottom: parent.bottom; spacing: 12
        Btn { width: 278; label: root.t("Add"); filled: true; dim: rm.list.length >= RL.MAX; onClicked: if (rm.list.length < RL.MAX) rm.openForm(null) }
        Btn { width: 278; label: rm.editing ? root.t("Done") : root.t("Edit"); onClicked: { rm.delId = -1; rm.editing = !rm.editing } }
        Btn { width: 278; label: root.t("Clear done"); dim: rm.doneCount === 0; onClicked: if (rm.doneCount > 0) { rm.delId = -1; rm.save(RL.clearDone(rm.list)) } }
    }

    // ── add / change ──
    Item {
        visible: rm.form; anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: kb.y - y - 8
        Serif { id: ftitle; width: parent.width; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: rm.formId >= 0 ? root.t("Change reminder") : root.t("New reminder") }
        Rectangle { id: fld; y: 56; width: parent.width; height: 96; radius: 14; border.width: rm.kbOn ? 5 : 3; border.color: "black"
            Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; elide: Text.ElideLeft; font.family: root.serif; font.pixelSize: root.fs(38)
                   text: kb.text || root.t("What to remember"); color: kb.text ? "black" : "#999" }
            MouseArea { anchors.fill: parent; onClicked: rm.kbOn = true } }
        Caps { id: dcap; y: 172; text: root.t("DATE"); color: "#777"; font.pixelSize: root.fs(20) }
        Serif { anchors.verticalCenter: dcap.verticalCenter; anchors.right: parent.right; font.pixelSize: root.fs(30); font.weight: Font.DemiBold
                text: rm.fDay > 0 ? rm.dayText(rm.fDay) : root.t("No date") }
        Row { y: 206; spacing: 12
            Btn { width: 162; height: 84; size: 26; label: root.t("−1 day"); dim: rm.fDay <= 0; onClicked: if (rm.fDay > 0) rm.shiftDay(-1) }
            Btn { width: 162; height: 84; size: 26; label: root.t("Today"); filled: rm.fDay === rm.today(); onClicked: rm.fDay = rm.today() }
            Btn { width: 162; height: 84; size: 26; label: root.t("Tomorrow"); onClicked: { rm.fDay = rm.today(); rm.shiftDay(1) } }
            Btn { width: 162; height: 84; size: 26; label: root.t("+1 day"); onClicked: rm.shiftDay(1) }
            Btn { width: 162; height: 84; size: 26; label: root.t("No date"); filled: rm.fDay <= 0; onClicked: { rm.fDay = 0; rm.fTime = false } } }
        Caps { id: tcap; y: 318; text: root.t("TIME"); color: "#777"; font.pixelSize: root.fs(20) }
        Btn { anchors.verticalCenter: tcap.verticalCenter; anchors.right: parent.right; width: 300; height: 76; size: 26
              label: rm.fTime ? root.t("Remove the time") : root.t("Set a time"); filled: rm.fTime
              onClicked: { rm.fTime = !rm.fTime; if (rm.fTime && rm.fDay <= 0) rm.fDay = rm.today() } }
        Row { y: 402; spacing: 12; visible: rm.fTime
            Btn { width: 100; height: 84; size: 34; label: "−"; onClicked: rm.fHour = (rm.fHour + 23) % 24 }
            Serif { width: 110; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(56); font.weight: Font.DemiBold; text: root.clock24 ? rm.pad2(rm.fHour) : String(rm.fHour % 12 || 12) }
            Btn { width: 100; height: 84; size: 34; label: "+"; onClicked: rm.fHour = (rm.fHour + 1) % 24 }
            Serif { width: 40; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(56); text: ":" }
            Btn { width: 100; height: 84; size: 34; label: "−"; onClicked: rm.fMin = (rm.fMin + 55) % 60 }
            Serif { width: 110; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(56); font.weight: Font.DemiBold; text: rm.pad2(rm.fMin) }
            Btn { width: 100; height: 84; size: 34; label: "+"; onClicked: rm.fMin = (rm.fMin + 5) % 60 }
            Btn { visible: !root.clock24; width: 100; height: 84; size: 30; label: rm.fHour < 12 ? "AM" : "PM"; onClicked: rm.fHour = (rm.fHour + 12) % 24 } }
        Caps { y: 502; width: parent.width; wrapMode: Text.WordWrap; visible: rm.note !== ""; text: rm.note; color: root.accent; font.pixelSize: root.fs(20) }
        Row { y: 530; spacing: 18
            Btn { width: 420; height: 84; size: 30; label: root.t("Save"); filled: true; dim: !kb.text.trim(); onClicked: rm.commit() }
            Btn { width: 420; height: 84; size: 30; label: root.t("Cancel"); onClicked: { rm.form = false; rm.kbOn = false; rm.note = ""; kb.text = "" } } }
    }
    Keyboard { id: kb; visible: rm.form && rm.kbOn; anchors.bottom: parent.bottom; onEnter: rm.kbOn = false; onHide: rm.kbOn = false }
}
