import QtQuick
import "CountdownsLib.js" as CL
Item {
    id: cd
    function nextDate(m, d) { var y = root.now.getFullYear(), t = new Date(y, m, d); if (t < new Date(y, root.now.getMonth(), root.now.getDate())) t = new Date(y + 1, m, d); return t }
    function nextHoliday(name) {
        var y = root.now.getFullYear(), today = new Date(y, root.now.getMonth(), root.now.getDate())
        for (var yy = y; yy <= y + 1; yy++) { var h = root.holidays(yy); for (var i = 0; i < h.length; i++) if (h[i][1] === name && h[i][0] >= today) return h[i][0] }
        return null
    }
    function weekend() { var d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()); while (d.getDay() !== 6) d.setDate(d.getDate() + 1); return d }
    property var events: []
    property var store: ({ custom: [], hidden: [] })   // data/countdowns.json: own countdowns + hidden built-in ones
    property bool editing: false                       // Edit mode: tap an own countdown to change it, Delete / Hide remove it
    property string delKey: ""                         // the countdown whose Delete asks "Sure?"
    property bool form: false                          // the add / change form
    property int formId: -1                            // -1 = a new countdown
    property bool kbOn: false
    property int fDay: 1
    property int fMonth: 0
    property int fYear: 2026
    property bool fYearly: true
    property string note: ""
    function save(d) { store = d; sys.writeData("countdowns", JSON.stringify(d)); refreshEvents() }
    function reload() { store = CL.parse(sys.readData("countdowns")); refreshEvents() }
    Connections { target: web; function onDataChanged(n) { if (n === "countdowns") cd.reload() } }
    property string evKey: ""
    function refreshEvents() { evKey = root.fmtDate(root.now, "yyyyMMdd"); events = computeEvents() }
    Component.onCompleted: reload()
    Connections { target: root; function onNowChanged() { if (root.fmtDate(root.now, "yyyyMMdd") !== cd.evKey) cd.refreshEvents() } }
    // t: "Weekend"
    // t: "Sinterklaas"
    // t: "Christmas"
    // t: "New Year"
    // t: "Valentine's Day"
    // t: "Easter"
    // t: "King's Day"
    // t: "Liberation Day"
    // t: "Summer"
    // t: "Halloween"
    // t: "Winter"
    function computeEvents() {
        var l = [["Weekend", weekend()], ["Sinterklaas", nextHoliday("Sinterklaas")], ["Christmas", nextHoliday("Christmas Day")],
                 ["New Year", nextDate(0, 1)], ["Valentine's Day", nextDate(1, 14)], ["Easter", nextHoliday("Easter Sunday")],
                 ["King's Day", nextHoliday("King's Day")], ["Liberation Day", nextHoliday("Liberation Day")], ["Summer", nextDate(5, 21)],
                 ["Halloween", nextDate(9, 31)], ["Winter", nextDate(11, 21)]]
        return CL.build(l, store, new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()))
    }
    function pad2(n) { return (n < 10 ? "0" : "") + n }
    function dateText(d) { var f = root.setting("region.dateFormat", "dmy"); return root.fmtDate(d, f === "mdy" ? "ddd MMM d yyyy" : f === "ymd" ? "ddd yyyy-MM-dd" : "ddd d MMM yyyy").toUpperCase() }
    function maxDay() { return CL.daysInMonth(fYearly ? 2024 : fYear, fMonth) }
    function clampDay() { if (fDay > maxDay()) fDay = maxDay() }
    function stepDay(n) { var m = maxDay(); fDay = (fDay - 1 + n + m) % m + 1; keepFuture() }
    function keepFuture() { if (!fYearly && fYear <= root.now.getFullYear() && CL.daysBetween(root.now, new Date(fYear, fMonth, fDay)) < 0) { fYear = root.now.getFullYear() + 1; clampDay() } }
    function stepMonth(n) { fMonth = (fMonth + n + 12) % 12; clampDay(); keepFuture() }
    function stepYear(n) { fYear = Math.max(root.now.getFullYear(), Math.min(root.now.getFullYear() + 50, fYear + n)); clampDay() }
    function openForm(e) {
        formId = e ? e.id : -1; delKey = ""; note = ""; form = true
        kb.text = e ? e.name : ""
        var d = e ? e.date : root.now
        fDay = d.getDate(); fMonth = d.getMonth(); fYear = Math.max(root.now.getFullYear(), d.getFullYear())
        fYearly = e ? e.yearly : true
        if (!e) fYear = root.now.getFullYear()
        kbOn = !e
    }
    function closeForm() { form = false; kbOn = false; note = ""; kb.text = "" }
    function commit() {
        if (!kb.text.trim()) { note = root.t("Type a name first."); return }
        if (!fYearly && CL.daysBetween(root.now, new Date(fYear, fMonth, fDay)) < 0) { note = root.t("Pick a date that hasn't passed yet."); return }
        var d = formId < 0 ? CL.add(store, kb.text, fMonth, fDay, fYear, fYearly) : CL.update(store, formId, kb.text, fMonth, fDay, fYear, fYearly)
        if (!d) { note = root.t("Type a name first."); return }
        save(d); closeForm()
    }
    AppHeader { id: hd; title: root.t("Countdowns") }

    // ── the list ──
    Flickable {
        visible: !cd.form; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: bar.y - y - 12
        contentWidth: width; contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; width: 858
            Repeater {
                model: cd.events
                Item {
                    readonly property bool hero: index === 0 && !modelData.done
                    width: 858; height: hero ? 220 : 116
                    Rectangle { width: parent.width; height: hero ? 3 : 1; color: hero ? "black" : "#ccc" }
                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2; width: cd.editing ? 500 : 560
                        Serif { width: parent.width; elide: Text.ElideRight; text: modelData.builtin ? root.t(modelData.name) : modelData.name
                                font.pixelSize: root.fs(hero ? 60 : 40); font.weight: hero ? Font.DemiBold : Font.Normal; color: modelData.done ? "#999" : "black" }
                        Caps { width: parent.width; elide: Text.ElideRight; text: cd.dateText(modelData.date); color: "#777"; font.pixelSize: root.fs(20) } }
                    MouseArea { x: 0; width: 520; height: parent.height; enabled: cd.editing && !modelData.builtin; onClicked: cd.openForm(modelData) }
                    Row { visible: !cd.editing; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                        Text { text: modelData.done ? root.t("Done") : modelData.days === 0 ? root.t("Today") : modelData.days; font.family: root.serif; font.weight: Font.DemiBold
                               font.pixelSize: root.fs(modelData.done ? 44 : hero ? 150 : 70); color: modelData.done ? "#999" : modelData.days === 0 ? root.accent : "black" }
                        Caps { anchors.baseline: parent.children[0].baseline; text: modelData.done || modelData.days === 0 ? "" : (modelData.days === 1 ? root.t("DAY") : root.t("DAYS")); color: "#777" } }
                    Btn { visible: cd.editing; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 250; height: 76; size: 28
                          label: modelData.builtin ? root.t("Hide") : cd.delKey === modelData.key ? root.t("Sure?") : root.t("Delete"); filled: cd.delKey === modelData.key
                          onClicked: { if (modelData.builtin) { cd.delKey = ""; cd.save(CL.hide(cd.store, modelData.key)) }
                                       else if (cd.delKey === modelData.key) { cd.delKey = ""; cd.save(CL.remove(cd.store, modelData.id)) } else cd.delKey = modelData.key } }
                }
            }
            Rectangle { width: 858; height: 1; color: "#ccc"; visible: cd.events.length > 0 }
        }
    }
    Serif { visible: !cd.form && cd.events.length === 0; anchors.top: hd.bottom; anchors.topMargin: 40; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#555"
            text: root.t("No countdowns. Tap Add to make one.") }
    Row { id: bar; visible: !cd.form; anchors.bottom: parent.bottom; spacing: 12
        Btn { width: 278; label: root.t("Add"); filled: true; dim: cd.store.custom.length >= CL.MAX; onClicked: if (cd.store.custom.length < CL.MAX) cd.openForm(null) }
        Btn { width: 278; label: cd.editing ? root.t("Done") : root.t("Edit"); onClicked: { cd.delKey = ""; cd.editing = !cd.editing } }
        Btn { width: 278; label: root.t("Restore"); dim: cd.store.hidden.length === 0; onClicked: if (cd.store.hidden.length > 0) { cd.delKey = ""; cd.save(CL.restoreAll(cd.store)) } }
    }

    // ── add / change ──
    Item {
        visible: cd.form; anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: kb.y - y - 8
        Serif { id: ftitle; width: parent.width; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: cd.formId >= 0 ? root.t("Change countdown") : root.t("New countdown") }
        Rectangle { id: fld; y: 56; width: parent.width; height: 96; radius: 14; border.width: cd.kbOn ? 5 : 3; border.color: "black"
            Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; elide: Text.ElideLeft; font.family: root.serif; font.pixelSize: root.fs(38)
                   text: kb.text || root.t("Name"); color: kb.text ? "black" : "#999" }
            MouseArea { anchors.fill: parent; onClicked: cd.kbOn = true } }
        Caps { id: rcap; y: 186; text: root.t("REPEATS"); color: "#777"; font.pixelSize: root.fs(20) }
        Row { y: 222; spacing: 12
            Btn { width: 423; height: 84; size: 28; label: root.t("Every year"); filled: cd.fYearly; onClicked: { cd.fYearly = true; cd.clampDay() } }
            Btn { width: 423; height: 84; size: 28; label: root.t("Just once"); filled: !cd.fYearly
                  onClicked: { if (cd.fYearly) { cd.fYearly = false; var n = new Date(root.now.getFullYear(), cd.fMonth, cd.fDay); cd.fYear = root.now.getFullYear() + (CL.daysBetween(root.now, n) < 0 ? 1 : 0); cd.clampDay() } } } }
        Caps { y: 336; text: root.t("DAY"); color: "#777"; font.pixelSize: root.fs(20) }
        Row { y: 370; spacing: 12
            Btn { width: 120; height: 84; size: 34; label: "−"; onClicked: cd.stepDay(-1) }
            Serif { width: 330; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(56); font.weight: Font.DemiBold; text: cd.fDay }
            Btn { width: 120; height: 84; size: 34; label: "+"; onClicked: cd.stepDay(1) } }
        Caps { y: 478; text: root.t("MONTH"); color: "#777"; font.pixelSize: root.fs(20) }
        Row { y: 512; spacing: 12
            Btn { width: 120; height: 84; size: 34; label: "−"; onClicked: cd.stepMonth(-1) }
            Serif { width: 330; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(46); font.weight: Font.DemiBold
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.fs(26); text: root.fmtDate(new Date(2000, cd.fMonth, 1), "MMMM") }
            Btn { width: 120; height: 84; size: 34; label: "+"; onClicked: cd.stepMonth(1) } }
        Item { visible: !cd.fYearly; y: 620; width: parent.width; height: 130
            Caps { text: root.t("YEAR"); color: "#777"; font.pixelSize: root.fs(20) }
            Row { y: 34; spacing: 12
                Btn { width: 120; height: 84; size: 34; label: "−"; dim: cd.fYear <= root.now.getFullYear(); onClicked: cd.stepYear(-1) }
                Serif { width: 330; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: root.fs(56); font.weight: Font.DemiBold; text: cd.fYear }
                Btn { width: 120; height: 84; size: 34; label: "+"; onClicked: cd.stepYear(1) } } }
        Caps { y: 760; width: parent.width; wrapMode: Text.WordWrap; visible: cd.note !== ""; text: cd.note; color: root.accent; font.pixelSize: root.fs(20) }
        Row { y: 800; spacing: 18
            Btn { width: 420; height: 84; size: 30; label: root.t("Save"); filled: true; dim: !kb.text.trim(); onClicked: cd.commit() }
            Btn { width: 420; height: 84; size: 30; label: root.t("Cancel"); onClicked: cd.closeForm() } }
    }
    Keyboard { id: kb; visible: cd.form && cd.kbOn; anchors.bottom: parent.bottom; onEnter: cd.kbOn = false; onHide: cd.kbOn = false }
}
