import QtQuick
import "FlashcardsData.js" as FD
import "FlashcardsImport.js" as FI
import "FlashcardsSets.js" as FS
Item {
    id: fc
    property string mode: "home"                 // home | study | done | add | manage | sets | setname | quiz | quizdone
    property var prog: ({})                      // card key -> [box, due day]
    property var custom: []                      // [{k, f, b}]
    property int nextId: 1
    property var flip: ({})                      // deck id -> true when reversed
    property var rev: ({ day: 0, n: 0 })
    property var cnt: [null, null, null]
    property int deckIx: 0
    property var q: []
    property int qi: 0
    property bool shown: false
    property int nRight: 0
    property int nWrong: 0
    property var retried: ({})
    property string tf: ""
    property string tb: ""
    property int field: 0
    property bool kbOn: true
    property int mpage: 0
    property string pendDel: ""
    property var sets: []                        // [{id, name}]; cards without a set are in the default set ""
    property int setSeq: 1
    property string defName: ""
    property string curSet: ""                   // the set "My cards" shows: "*" = all, "" = default, or a set id
    property var userCards: []                   // custom cards in curSet (one set, all, or several chosen sets: curSet "+s1,~,s3")
    property bool pickMode: false                // the sets list shows checkboxes to choose several sets
    property var picked: []                      // set ids ticked in pickMode ("" = the default set)
    property var vals: ["", "", "", "", "", ""]  // add/edit: front, back, wrong 1-3, explanation
    property bool mcType: false                  // add/edit: a multiple-choice question
    property string editKey: ""                  // the card being edited ("" = adding)
    property string cardSet: ""                  // set of the card being added/edited
    property string sname: ""                    // set name being typed
    property string sedit: ""                    // set id being renamed ("" with newSet = new)
    property bool newSet: false
    property string smsg: ""
    property int spage: 0
    property var qz: []                          // quiz questions {k, q, opts, ans, x}
    property int qzi: 0
    property int qzPicked: -1
    property int qzScore: 0
    property var qzMissed: []
    property int qzBox: 0                        // the box the last answered quiz card moved to (0: boxes not used)
    property bool padOn: false                   // scratch pad open over the answers
    readonly property bool quizBoxes: root.setting("games.flashcards.quizBoxes", true) !== false
    property bool quizOk: false
    readonly property int today: FD.dayNumber(root.now)
    readonly property var decks: [
        { id: "e", name: root.t("English – Dutch"), a: "EN → NL", b: "NL → EN" },
        { id: "c", name: root.t("World capitals"), a: "Country → Capital", b: "Capital → Country" },
        { id: "u", name: root.t("My cards"), a: "Front → Back", b: "Back → Front" }]
    // a/b are split on " → " so they are translated where shown:
    // t: "EN → NL"  // t: "NL → EN"  // t: "Country → Capital"  // t: "Capital → Country"  // t: "Front → Back"  // t: "Back → Front"
    // t: "EN"  // t: "NL"  // t: "Country"  // t: "Capital"  // t: "Front"  // t: "Back"
    function cardsOf(i) { return i === 0 ? FD.ENNL : i === 1 ? FD.CAPITALS : userCards }
    function poolOf(i) { return i === 2 ? custom : cardsOf(i) }
    function refresh() {
        userCards = FS.cardsIn(custom, curSet)
        var c = []; for (var i = 0; i < 3; i++) c.push(FD.counts(cardsOf(i), prog, today)); cnt = c
    }
    function save() { sys.writeData("flashcards", JSON.stringify({ p: prog, u: custom, n: nextId, d: flip, r: rev, s: sets, sn: setSeq, dn: defName, cs: FS.isMulti(curSet) ? "" : curSet }))
        sys.writeData("flashcards_sel", FS.saveSel(curSet))
    }
    function setLabel(id) {
        if (id === "*") return root.t("All cards")
        if (FS.isMulti(id)) return root.t("%1 sets", FS.decode(id).length)
        if (!id) return defName || root.t("My cards")
        for (var i = 0; i < sets.length; i++) if (sets[i].id === id) return sets[i].name
        return defName || root.t("My cards")
    }
    function setCount(id) { var n = 0; for (var i = 0; i < custom.length; i++) if (id === "*" || FI.inSet(custom[i], id)) n++; return n }
    function setIds() { return [""].concat(sets.map(function (s) { return s.id })) }
    function nextSet(id, withAll) {
        var l = (withAll ? ["*"] : []).concat(setIds()), k = l.indexOf(id)
        return l[(k + 1) % l.length]
    }
    function load() {
        var o = FI.normalize(sys.readData("flashcards"))     // older files without sets: every card is in the default set
        prog = o.p; custom = o.u; nextId = o.n; flip = o.d; rev = o.r; sets = o.s; setSeq = o.sn; defName = o.dn; curSet = o.cs
        var sel = FS.loadSel(sys.readData("flashcards_sel"), setIds())     // several sets chosen last time
        if (sel) curSet = sel
        refresh()
    }
    Component.onCompleted: load()
    Connections { target: web; function onDataChanged(n) { if (n === "flashcards") fc.load() } }   // imported from the phone page
    readonly property int doneToday: rev.day === today ? rev.n : 0
    readonly property var cur: mode === "study" && qi < q.length ? q[qi] : null
    readonly property bool flipped: flip[decks[deckIx].id] === true
    function start(i) {
        deckIx = i
        var qq = FD.queue(cardsOf(i), prog, today, 10, 30)
        if (!qq.length) return
        q = qq; qi = 0; shown = false; nRight = 0; nWrong = 0; retried = ({}); mode = "study"
    }
    function answer(ok) {
        var c = q[qi], p = JSON.parse(JSON.stringify(prog))
        p[c.k] = FD.grade(FD.entry(prog, c.k), ok, today); prog = p
        if (ok) nRight++; else { nWrong++; if (!retried[c.k]) { retried[c.k] = true; q = q.concat([c]) } }
        rev = { day: today, n: doneToday + 1 }
        qi++; shown = false
        save(); refresh()
        if (qi >= q.length) mode = "done"
    }
    function toggleFlip(i) { var f = JSON.parse(JSON.stringify(flip)); f[decks[i].id] = !f[decks[i].id]; flip = f; save() }
    // ----- add / edit -----
    function setVal(i, t) { if (vals[i] === t) return; var v = vals.slice(); v[i] = t; vals = v }
    function resetFields() { vals = ["", "", "", "", "", ""]; kb.text = ""; kb.shift = true; field = 0; kbOn = true }
    function openAdd() { editKey = ""; extraWrong = []; mcType = false; cardSet = curSet === "*" ? "" : FS.isMulti(curSet) ? (FS.decode(curSet)[0] || "") : curSet; resetFields(); mode = "add" }
    function openEdit(c) {
        editKey = c.k; mcType = FI.isMc(c); cardSet = c.s || ""; extraWrong = (c.w || []).slice(3)
        var w = c.w || []
        vals = [c.f, c.b, w[0] || "", w[1] || "", w[2] || "", c.x || ""]
        field = 0; kb.text = vals[0]; kb.shift = false; kbOn = true; mode = "add"
    }
    function pickField(i) { field = i; kb.text = vals[i]; kb.shift = kb.text.length === 0; kbOn = true }
    property var extraWrong: []          // wrong answers 4 and 5 of an imported card: kept, not shown in the editor
    function wrongs() {                  // the wrong answers, without empty ones, repeats or the right answer
        var seen = {}, out = [], all = [vals[2], vals[3], vals[4]].concat(extraWrong)
        seen[vals[1].trim().toLowerCase()] = true
        all.forEach(function (x) { x = x.trim(); if (x && !seen[x.toLowerCase()]) { seen[x.toLowerCase()] = true; out.push(x) } })
        return out
    }
    readonly property bool canSave: vals[0].trim().length > 0 && vals[1].trim().length > 0 && (!mcType || wrongs().length > 0)
    function saveCard() {
        if (!canSave) return
        var c = { k: editKey || "u" + nextId, f: vals[0].trim(), b: vals[1].trim() }
        if (cardSet) c.s = cardSet
        if (mcType) { c.w = wrongs(); if (vals[5].trim()) c.x = vals[5].trim() }
        if (editKey) {
            custom = custom.map(function (o) { return o.k === editKey ? c : o })
            save(); refresh(); mode = "manage"; return
        }
        nextId++; custom = custom.concat([c])
        save(); refresh(); resetFields()
    }
    function swapFields() { var v = vals.slice(); var t = v[0]; v[0] = v[1]; v[1] = t; vals = v; kb.text = vals[field] }
    function delCard(k) {
        custom = custom.filter(function (c) { return c.k !== k })
        var p = JSON.parse(JSON.stringify(prog)); delete p[k]; prog = p
        pendDel = ""; save(); refresh()
        if (mpage * perPage >= userCards.length && mpage > 0) mpage--
    }
    readonly property int perPage: Math.max(5, Math.floor((fc.height - 290) / 100))
    // ----- sets -----
    function openSets() { smsg = ""; spage = 0; pendDel = ""; pickMode = false; mode = "sets" }
    function openChoose() {
        picked = FS.isMulti(curSet) ? FS.decode(curSet) : curSet === "*" ? [] : [curSet]
        spage = 0; pendDel = ""; pickMode = true
    }
    function closeChoose() { pickMode = false; spage = 0 }
    function togglePick(id) { picked = FS.toggle(picked, id) }
    function useChosen() {                                   // study and quiz now use the cards of all ticked sets
        var ids = FS.clean(picked, setIds())
        if (!ids.length) return
        curSet = FS.normalizeChoice(ids); mpage = 0; pickMode = false; refresh(); save(); mode = "home"
    }
    function pickSet(id) { curSet = id; pickMode = false; mpage = 0; refresh(); save(); mode = "home" }
    function askName(id, isNew) {
        newSet = isNew; sedit = id; sname = isNew ? "" : (id ? setLabel(id) : (defName || ""))
        kb.text = sname; kb.shift = sname.length === 0; smsg = ""; mode = "setname"
    }
    function saveName() {
        var n = sname.trim()
        if (!n) return
        var taken = FI.findSet({ s: sets, dn: defName }, n)
        if (taken !== null && !(taken === sedit && !newSet)) { smsg = root.t("There is already a set with that name."); return }
        if (newSet) { var id = "s" + setSeq; setSeq++; sets = sets.concat([{ id: id, name: n }]); curSet = id }
        else if (!sedit) defName = n === root.t("My cards") ? "" : n
        else sets = sets.map(function (s) { return s.id === sedit ? { id: s.id, name: n } : s })
        refresh(); save(); mode = "sets"
    }
    function delSet(id) {                                    // its cards move to the default set, nothing is lost
        if (id === "") {                                     // the default set itself: its cards and progress are deleted
            var r = FI.dropDefault(custom, prog)
            custom = r.u; prog = r.p; defName = ""
            pendDel = ""; refresh(); save(); return
        }
        custom = custom.map(function (c) { if (c.s !== id) return c; var o = { k: c.k, f: c.f, b: c.b }; if (c.w) o.w = c.w; if (c.x) o.x = c.x; return o })
        sets = sets.filter(function (s) { return s.id !== id })
        if (curSet === id) curSet = ""
        if (FS.isMulti(curSet)) curSet = FS.normalizeChoice(FS.decode(curSet).filter(function (x) { return x !== id }))
        picked = picked.filter(function (x) { return x !== id })
        pendDel = ""; refresh(); save()
    }
    // ----- quiz -----
    function startQuiz(i, keys) {
        deckIx = i
        var pool = cardsOf(i), src = pool
        if (keys) src = pool.filter(function (c) { return keys.indexOf(c.k) >= 0 })
        var q = FD.quizSet(src, pool, poolOf(i), keys ? 999 : 10, flip[decks[i].id] === true, Math.random)
        if (!q.length) return
        qz = q; qzi = 0; qzPicked = -1; qzScore = 0; qzMissed = []; mode = "quiz"
    }
    function pickAnswer(i) {
        if (qzPicked >= 0 || !qz[qzi]) return
        qzPicked = i
        var ok = i === qz[qzi].ans
        if (ok) qzScore++; else qzMissed = qzMissed.concat([qz[qzi].k])
        qzBox = 0
        if (quizBoxes) {                         // the quiz is a review too: right = up a box, wrong = back to box 1
            var k = qz[qzi].k, p = JSON.parse(JSON.stringify(prog))
            p[k] = FD.grade(FD.entry(prog, k), ok, today); prog = p
            qzBox = p[k][0]
            rev = { day: today, n: doneToday + 1 }
            save()
        }
    }
    function nextQ() { padOn = false; pad.strokes = []; if (qzi >= qz.length - 1) { mode = "quizdone"; refresh() } else { qzi++; qzPicked = -1 } }
    function when(box) { var d = FD.INTERVALS[box]; return d === 1 ? root.t("tomorrow") : root.t("in %1 days", d) }

    AppHeader { id: hd; title: root.t("Flashcards"); note: fc.mode === "quiz" ? root.t("Q %1/%2 · SCORE %3", fc.qzi + 1, fc.qz.length, fc.qzScore) : root.t("%1 REVIEWED TODAY", fc.doneToday); back: "apps"
                innerBack: fc.mode !== "home" ? root.t("‹ Decks") : ""; onInnerBackClicked: { fc.padOn = false; pad.strokes = []; fc.mode = "home"; fc.refresh() } }

    // ---------- home ----------
    Column {
        visible: fc.mode === "home"
        anchors.top: hd.bottom; anchors.topMargin: 14; spacing: 20
        Repeater { model: 3
            Rectangle {
                readonly property int di: index
                readonly property var c: fc.cnt[di]
                readonly property int total: c ? c.fresh + c.boxes[0] + c.boxes[1] + c.boxes[2] + c.boxes[3] + c.boxes[4] : 0
                readonly property int ready: c ? Math.min(30, c.due) + Math.min(10, c.fresh) : 0
                // a quiz needs at least one card with a different answer to offer (other sets count too)
                readonly property bool canQuiz: { var u = fc.userCards; return FD.quizSet(fc.cardsOf(di), fc.cardsOf(di), fc.poolOf(di), 1, false, Math.random).length > 0 }
                width: 858; height: di === 2 ? 490 : 376; radius: 18; border.width: 3; color: "white"
                Serif { x: 24; y: 12; text: fc.decks[di].name; font.pixelSize: root.fs(52); font.weight: Font.DemiBold }
                Caps { x: 24; y: 82; text: c ? root.t("%1 DUE  ·  %2 NEW  ·  %3 CARDS", c.due, c.fresh, total) : ""; color: c && c.due > 0 ? root.accent : "#777" }
                Row { x: 24; y: 122; spacing: 10
                    Repeater { model: 5
                        Rectangle { width: 150; height: 100; radius: 10; border.width: 2; border.color: "#888"
                            color: ["#f7d0d2", "#fbe8bf", "#fff6d6", "#e1f1d7", "#d6eedc"][index]
                            Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 10; text: root.t("BOX %1", index + 1); font.pixelSize: root.fs(18); font.letterSpacing: 2; color: "#555" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 36; text: c ? c.boxes[index] : 0; font.family: root.serif; font.pixelSize: root.fs(52); font.weight: Font.DemiBold } } } }
                Row { x: 24; y: 242; spacing: 14
                    Btn { width: 262; height: 96; label: ready > 0 ? root.t("Study %1", ready) : root.t("All done"); filled: ready > 0; dim: ready === 0; size: 32
                          onClicked: fc.start(di) }
                    Btn { width: 262; height: 96; size: 24; label: root.t(fc.flip[fc.decks[di].id] ? fc.decks[di].b : fc.decks[di].a); onClicked: fc.toggleFlip(di) }
                    Btn { width: 262; height: 96; size: 32; label: root.t("Quiz"); dim: !canQuiz; onClicked: if (canQuiz) fc.startQuiz(di) }
                }
                Row { visible: di === 2; x: 24; y: 352; spacing: 14
                    Btn { width: 320; height: 96; size: 26; wrap: true; label: root.t("Set: %1 ›", fc.setLabel(fc.curSet)); onClicked: fc.openSets() }
                    Btn { width: 220; height: 96; size: 30; label: root.t("Add"); onClicked: fc.openAdd() }
                    Btn { width: 220; height: 96; size: 30; label: root.t("Manage"); dim: fc.userCards.length === 0; onClicked: if (fc.userCards.length) { fc.mpage = 0; fc.pendDel = ""; fc.mode = "manage" } }
                }
                Caps { visible: di === 2 && fc.userCards.length === 0; x: 24; y: 456; text: fc.custom.length ? root.t("NO CARDS IN THIS SET. TAP ADD, OR PICK ANOTHER SET.") : root.t("NO CARDS YET. TAP ADD TO MAKE YOUR OWN."); font.pixelSize: root.fs(18); font.letterSpacing: 1; color: "#777" }
            }
        }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"; lineHeight: 1.2
               text: root.t("A right answer moves a card up a box; a miss sends it back to box 1.") }
    }

    // ---------- study ----------
    Item {
        visible: fc.mode === "study"
        anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 1400
        readonly property int box: fc.cur ? FD.entry(fc.prog, fc.cur.k)[0] : 0
        Caps { id: sl; x: 4; y: 10; text: parent.box === 0 ? root.t("NEW CARD") : root.t("BOX %1", parent.box); color: parent.box === 0 ? root.blue : "#555" }
        Caps { anchors.right: parent.right; anchors.rightMargin: 4; y: 10; text: (fc.qi + 1) + " / " + fc.q.length; color: "#777" }
        Rectangle {
            id: face; y: 52; width: 858; height: 760; radius: 18; border.width: 3; color: "white"
            Caps { x: 24; y: 20; text: root.t(fc.flipped ? fc.decks[fc.deckIx].b.split(" → ")[0] : fc.decks[fc.deckIx].a.split(" → ")[0]).toUpperCase(); color: "#999" }
            Serif { x: 30; width: 798; y: 60; height: 300; text: fc.cur ? (fc.flipped ? fc.cur.b : fc.cur.f) : ""
                    font.pixelSize: root.fs(text.length > 40 ? 52 : text.length > 18 ? 70 : 96); horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 30 }
            Rectangle { visible: fc.shown; x: 80; y: 392; width: 698; height: 3; color: "#bbb" }
            Caps { visible: fc.shown; x: 24; y: 412; text: root.t(fc.flipped ? fc.decks[fc.deckIx].a.split(" → ")[0] : fc.decks[fc.deckIx].b.split(" → ")[0]).toUpperCase(); color: "#999" }
            Serif { visible: fc.shown; x: 30; width: 798; y: 450; height: 280; text: fc.cur ? (fc.flipped ? fc.cur.f : fc.cur.b) : ""; color: root.blue
                    font.pixelSize: root.fs(text.length > 40 ? 52 : text.length > 18 ? 70 : 96); horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 30 }
            MouseArea { anchors.fill: parent; onClicked: fc.shown = true }
        }
        Btn { visible: !fc.shown; y: 840; width: 858; height: 130; size: 40; filled: true; label: root.t("Show answer"); onClicked: fc.shown = true }
        Row { visible: fc.shown; y: 840; spacing: 18
            Rectangle { width: 420; height: 130; radius: 14; color: "#f7d0d2"; border.width: 4; border.color: root.accent
                Text { anchors.centerIn: parent; text: root.t("Missed"); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 88; text: root.t("back to box 1"); font.family: root.sans; font.pixelSize: root.fs(20); color: "#555" }
                MouseArea { anchors.fill: parent; onClicked: fc.answer(false) } }
            Rectangle { id: gotBtn; readonly property int nb: Math.min(5, parent.parent.box + 1)
                width: 420; height: 130; radius: 14; color: "#d6eedc"; border.width: 4; border.color: root.green
                Text { anchors.centerIn: parent; text: root.t("Got it"); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 88; text: root.t("box %1, %2", gotBtn.nb, fc.when(gotBtn.nb)); font.family: root.sans; font.pixelSize: root.fs(20); color: "#555" }
                MouseArea { anchors.fill: parent; onClicked: fc.answer(true) } }
        }
        Btn { y: 1000; width: 274; label: root.t("End session"); onClicked: { fc.mode = "home"; fc.refresh() } }
    }

    // ---------- done ----------
    Column {
        visible: fc.mode === "done"
        anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; spacing: 30
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("Session complete"); font.pixelSize: root.fs(72); font.weight: Font.DemiBold }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 40
            Column { Text { text: fc.nRight; font.family: root.serif; font.pixelSize: root.fs(120); color: root.green; anchors.horizontalCenter: parent.horizontalCenter }
                     Caps { text: root.t("GOT IT"); anchors.horizontalCenter: parent.horizontalCenter } }
            Column { Text { text: fc.nWrong; font.family: root.serif; font.pixelSize: root.fs(120); color: root.accent; anchors.horizontalCenter: parent.horizontalCenter }
                     Caps { text: root.t("MISSED"); anchors.horizontalCenter: parent.horizontalCenter } } }
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: fc.cnt[fc.deckIx] ? root.t("%1 due again today, %2 new cards left in this deck.", fc.cnt[fc.deckIx].due, fc.cnt[fc.deckIx].fresh) : "" }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 300; height: 110; label: root.t("Decks"); onClicked: fc.mode = "home" }
            Btn { width: 300; height: 110; label: root.t("Study more"); filled: true; onClicked: { fc.start(fc.deckIx); if (fc.mode === "done") fc.mode = "home" } } }
    }

    // ---------- add / edit ----------
    // The fields grow with their text (up to a limit, then the text shrinks); the whole form scrolls above the keyboard.
    Flickable {
        id: ed
        visible: fc.mode === "add"
        anchors.top: hd.bottom; width: 858; clip: true
        height: (kb.visible ? kb.y - 100 : fc.height) - ed.y
        contentWidth: 858; contentHeight: edcol.height + 20; boundsBehavior: Flickable.StopAtBounds; flickDeceleration: 100000; maximumFlickVelocity: 4000
        function show() {                                    // scroll so the field being typed in is fully in view
            var it = edrep.itemAt(fc.field)
            if (!it) return
            if (it.y + it.height > contentY + height) contentY = Math.min(it.y + it.height - height + 8, Math.max(0, contentHeight - height))
            if (it.y < contentY) contentY = it.y
        }
        Connections { target: fc; function onFieldChanged() { ed.show() } function onValsChanged() { ed.show() } function onModeChanged() { if (fc.mode === "add") ed.contentY = 0 } }
        onHeightChanged: show()
        Column { id: edcol; spacing: 4
            Repeater { id: edrep; model: fc.mcType ? 6 : 2
                Item { readonly property bool on: fc.field === index
                    width: 858; height: lab.height + box.height + 8
                    Caps { id: lab; x: 4; y: 2; height: 30; text: fc.mcType ? [root.t("QUESTION"), root.t("RIGHT ANSWER"), root.t("WRONG ANSWER 1"), root.t("WRONG ANSWER 2"), root.t("WRONG ANSWER 3"), root.t("EXPLANATION (OPTIONAL)")][index] : [root.t("FRONT"), root.t("BACK")][index]; color: parent.on ? root.blue : "#777"
                           font.pixelSize: root.fs(20) }
                    Rectangle { id: box; y: 32; width: 858; radius: 14; border.width: parent.on ? 5 : 2; border.color: parent.on ? root.blue : "#999"
                        readonly property int minH: fc.mcType ? 76 : 150
                        readonly property int maxH: fc.mcType ? (index === 5 ? 900 : 600) : 700
                        height: Math.min(maxH, Math.max(minH, meas.implicitHeight + 28))
                        Serif { id: meas; visible: false; width: 818; text: fc.vals[index] + " "; font.pixelSize: root.fs(fc.mcType ? 36 : 52); wrapMode: Text.Wrap }
                        Serif { id: ftx; x: 20; y: 8; width: 818; height: parent.height - 16; text: fc.vals[index]; font.pixelSize: root.fs(fc.mcType ? 36 : 52); verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; fontSizeMode: Text.Fit; minimumPixelSize: 22; clip: true }
                        MouseArea { anchors.fill: parent; onClicked: fc.pickField(index) } } } }
            Row { spacing: 14
                Btn { width: 274; label: fc.editKey ? root.t("Save changes") : root.t("Save card"); filled: fc.canSave; dim: !fc.canSave; onClicked: fc.saveCard() }
                Btn { width: 274; label: fc.editKey ? root.t("Cancel") : root.t("Done"); onClicked: { if (fc.editKey) fc.mode = "manage"; else { fc.mode = "home"; fc.refresh() } } }
                Btn { width: 274; label: root.t("Swap"); dim: fc.mcType; onClicked: if (!fc.mcType) fc.swapFields() } }
            Row { spacing: 14
                Btn { width: 418; size: 26; label: fc.mcType ? root.t("Type: multiple choice") : root.t("Type: front and back"); dim: !!fc.editKey
                      onClicked: if (!fc.editKey) { fc.mcType = !fc.mcType; fc.pickField(0) } }
                Btn { width: 418; size: 26; wrap: true; label: root.t("Set: %1 ›", fc.setLabel(fc.cardSet)); onClicked: fc.cardSet = fc.nextSet(fc.cardSet, false) } }
            Caps { x: 4; width: 850; wrapMode: Text.WordWrap; text: fc.editKey ? root.t("EDITING A CARD. TAP A FIELD TO CHANGE IT.") : (fc.mcType ? root.t("%1 CARDS. A QUESTION, THE RIGHT ANSWER AND 1 TO 3 WRONG ONES.", fc.custom.length) : root.t("%1 CARDS IN MY DECK. TYPE THE FRONT, TAP BACK, THEN SAVE.", fc.custom.length)); color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1 }
        }
    }
    Keyboard { id: kb; visible: (fc.mode === "add" && fc.kbOn) || fc.mode === "setname"; anchors.bottom: parent.bottom
        onTextChanged: { if (fc.mode === "setname") fc.sname = text; else if (fc.mode === "add") fc.setVal(fc.field, text) }
        onEnter: { if (fc.mode === "setname") fc.saveName(); else if (fc.field === 0 && !fc.mcType) fc.pickField(1); else if (fc.mcType && fc.field < 5) fc.pickField(fc.field + 1); else fc.saveCard() }
        onHide: fc.kbOn = false }

    // ---------- manage ----------
    Column {
        visible: fc.mode === "manage"
        anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 6
        Caps { text: root.t("%1 · %2 CARDS · PAGE %3 OF %4", fc.setLabel(fc.curSet).toUpperCase(), fc.userCards.length, fc.mpage + 1, Math.max(1, Math.ceil(fc.userCards.length / fc.perPage))); color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1 }
        Repeater { model: fc.perPage
            Rectangle {
                readonly property var cd: fc.userCards[fc.mpage * fc.perPage + index]
                width: 858; height: 94; radius: 12; border.width: 2; border.color: "#999"; visible: cd !== undefined
                Serif { x: 16; y: 6; width: 560; text: parent.cd ? (FI.isMc(parent.cd) ? "? " : "") + parent.cd.f : ""; font.pixelSize: root.fs(34); elide: Text.ElideRight }
                Serif { x: 16; y: 50; width: 560; text: parent.cd ? parent.cd.b : ""; font.pixelSize: root.fs(30); color: root.blue; elide: Text.ElideRight }
                MouseArea { anchors.fill: parent; onClicked: if (parent.cd) fc.openEdit(parent.cd) }
                Btn { anchors.right: delb.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 120; height: 70; size: 26; label: root.t("Edit"); onClicked: if (parent.cd) fc.openEdit(parent.cd) }
                Btn { id: delb; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 140; height: 70; size: 26
                      label: parent.cd && fc.pendDel === parent.cd.k ? root.t("Sure?") : root.t("Delete"); filled: !!parent.cd && fc.pendDel === parent.cd.k
                      onClicked: { if (!parent.cd) return; if (fc.pendDel === parent.cd.k) fc.delCard(parent.cd.k); else fc.pendDel = parent.cd.k } }
            }
        }
        Row { spacing: 10
            Btn { width: 170; height: 90; size: 26; label: root.t("‹ Prev"); dim: fc.mpage === 0; onClicked: if (fc.mpage > 0) { fc.mpage--; fc.pendDel = "" } }
            Btn { width: 290; height: 90; size: 24; wrap: true; label: root.t("Set: %1 ›", fc.setLabel(fc.curSet)); onClicked: { fc.curSet = fc.nextSet(fc.curSet, true); fc.mpage = 0; fc.pendDel = ""; fc.refresh(); fc.save() } }
            Btn { width: 170; height: 90; size: 26; label: root.t("Next ›"); dim: (fc.mpage + 1) * fc.perPage >= fc.userCards.length; onClicked: if ((fc.mpage + 1) * fc.perPage < fc.userCards.length) { fc.mpage++; fc.pendDel = "" } }
            Btn { width: 190; height: 90; size: 26; label: root.t("Decks"); filled: true; onClicked: { fc.mode = "home"; fc.refresh() } } }
    }

    // ---------- sets ----------
    Column {
        visible: fc.mode === "sets"
        anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 8
        readonly property var ids: fc.pickMode ? fc.setIds() : ["*"].concat(fc.setIds())
        readonly property int per: Math.max(4, Math.floor((fc.height - 540) / 108))
        Caps { text: fc.pickMode ? root.t("TICK THE SETS TO STUDY AND QUIZ TOGETHER, THEN TAP USE") : root.t("TAP A SET TO USE IT FOR STUDY, QUIZ AND CARDS"); color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1 }
        Repeater { model: parent.per
            Rectangle {
                readonly property var sid: parent.ids[fc.spage * parent.per + index]
                readonly property bool has: sid !== undefined
                width: 858; height: 100; radius: 12; visible: has
                readonly property bool active: has && (fc.pickMode ? fc.picked.indexOf(sid) >= 0 : FS.isMulti(fc.curSet) ? FS.decode(fc.curSet).indexOf(sid) >= 0 : sid === fc.curSet)
                border.width: active ? 5 : 2; border.color: active ? "black" : "#999"; color: active ? "#eee" : "white"
                Rectangle { visible: fc.pickMode && parent.has; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 8; border.width: 4; color: "white"
                    Text { anchors.centerIn: parent; text: "✓"; visible: parent.parent.active; font.family: "DejaVu Sans"; font.pixelSize: 44; font.weight: Font.Bold } }
                Serif { x: fc.pickMode ? 94 : 18; y: 8; width: fc.pickMode ? 740 : 470; text: parent.has ? fc.setLabel(parent.sid) : ""; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; elide: Text.ElideRight }
                Caps { x: fc.pickMode ? 94 : 18; y: 62; text: parent.has ? root.t("%1 CARDS", fc.setCount(parent.sid)) : ""; color: "#777"; font.pixelSize: root.fs(18) }
                MouseArea { anchors.fill: parent; onClicked: if (parent.has) { if (fc.pickMode) fc.togglePick(parent.sid); else fc.pickSet(parent.sid) } }
                Btn { visible: !fc.pickMode && parent.has && parent.sid !== "*"; anchors.right: sdel.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 150; height: 76; size: 26; label: root.t("Rename"); onClicked: fc.askName(parent.sid, false) }
                Btn { id: sdel; visible: !fc.pickMode && parent.has && parent.sid !== "*"; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 150; height: 76; size: 26
                      label: fc.pendDel === "#" + parent.sid ? root.t("Sure?") : root.t("Delete"); filled: fc.pendDel === "#" + parent.sid     // "#" so the default set "" differs from nothing pending
                      onClicked: { if (fc.pendDel === "#" + parent.sid) fc.delSet(parent.sid); else fc.pendDel = "#" + parent.sid } }
            }
        }
        Row { spacing: 10
            Btn { width: 170; height: 90; size: 26; label: root.t("‹ Prev"); dim: fc.spage === 0; onClicked: if (fc.spage > 0) fc.spage-- }
            Btn { width: 288; height: 90; size: 28; label: root.t("New set"); filled: true; onClicked: fc.askName("", true) }
            Btn { width: 170; height: 90; size: 26; label: root.t("Next ›"); dim: (fc.spage + 1) * parent.parent.per >= parent.parent.ids.length; onClicked: if ((fc.spage + 1) * parent.parent.per < parent.parent.ids.length) fc.spage++ }
            Btn { width: 190; height: 90; size: 26; label: root.t("Decks"); onClicked: { fc.pickMode = false; fc.mode = "home"; fc.refresh() } } }
        Row { spacing: 10
            Btn { width: 400; height: 90; size: 28; label: fc.pickMode ? root.t("Cancel") : root.t("Choose sets…"); onClicked: { if (fc.pickMode) fc.closeChoose(); else fc.openChoose() } }
            Btn { visible: fc.pickMode; width: 448; height: 90; size: 28; label: root.t("Use selected (%1)", fc.picked.length); filled: fc.picked.length > 0; dim: fc.picked.length === 0; onClicked: fc.useChosen() } }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"; lineHeight: 1.2
               text: root.t("Deleting a set moves its cards to the default set. Deleting the default set deletes its cards. Import and export are on the phone page.") }
    }

    // ---------- set name ----------
    Item {
        visible: fc.mode === "setname"
        anchors.top: hd.bottom; width: 858; height: 600
        Caps { x: 4; y: 14; text: fc.newSet ? root.t("NEW SET") : root.t("RENAME SET"); color: root.blue }
        Rectangle { y: 44; width: 858; height: 130; radius: 14; border.width: 5; border.color: root.blue
            Serif { x: 20; width: 818; height: parent.height; text: fc.sname; font.pixelSize: root.fs(52); verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight } }
        Row { y: 200; spacing: 14
            Btn { width: 274; label: root.t("Save"); filled: fc.sname.trim().length > 0; dim: fc.sname.trim().length === 0; onClicked: fc.saveName() }
            Btn { width: 274; label: root.t("Cancel"); onClicked: fc.mode = "sets" } }
        Caps { x: 4; y: 320; text: fc.smsg; color: root.accent; font.pixelSize: root.fs(20) }
    }

    // ---------- quiz ----------
    Item {
        visible: fc.mode === "quiz"
        anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: fc.height - y - 120
        id: qv
        readonly property var q: fc.qz[fc.qzi] || null
        readonly property bool answered: fc.qzPicked >= 0
        // question, answers, note and explanation scroll together when they do not fit; drag with the pen or a finger
        Flickable {
            id: qfl; anchors.fill: parent; clip: true; interactive: !fc.padOn
            contentWidth: 858; contentHeight: qcol.height + 10; boundsBehavior: Flickable.StopAtBounds; flickDeceleration: 100000; maximumFlickVelocity: 4000
            Connections { target: fc; function onQziChanged() { qfl.contentY = 0 }
                function onPadOnChanged() { if (fc.padOn) qfl.contentY = 0 } }
            Column {
                id: qcol; width: 858; spacing: 12
                Serif { id: qq; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(text.length > 160 ? 36 : text.length > 90 ? 42 : 46); font.weight: Font.DemiBold; lineHeight: 1.1
                        height: Math.max(190, implicitHeight + 10); verticalAlignment: Text.AlignVCenter; text: qv.q ? qv.q.q : "" }
                Repeater { model: qv.q ? qv.q.opts : []
                    Rectangle {
                        readonly property bool isAns: qv.answered && index === qv.q.ans
                        readonly property bool isBad: qv.answered && index === fc.qzPicked && index !== qv.q.ans
                        width: 858; height: Math.max(118, otx.implicitHeight + 28); radius: 14
                        color: isAns ? "#d6eedc" : isBad ? "#f7d0d2" : "white"
                        border.width: isAns || isBad ? 5 : 3; border.color: isAns ? root.green : isBad ? root.accent : "black"
                        Text { x: 24; anchors.verticalCenter: parent.verticalCenter; text: String.fromCharCode(65 + index); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold; color: "#777" }
                        Text { id: otx; x: 100; width: parent.width - 170; anchors.verticalCenter: parent.verticalCenter; text: modelData; wrapMode: Text.WordWrap
                               font.family: root.serif; font.pixelSize: root.fs(modelData.length > 150 ? 30 : modelData.length > 70 ? 34 : 38); font.weight: Font.DemiBold }
                        Text { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; font.family: "DejaVu Sans"; font.pixelSize: 44; font.weight: Font.Bold
                               text: parent.isAns ? "✓" : parent.isBad ? "✗" : ""; color: parent.isAns ? root.green : root.accent }
                        MouseArea { anchors.fill: parent; onClicked: fc.pickAnswer(index) } } }
                Caps { id: boxNote; visible: qv.answered && fc.qzBox > 0; width: 858; horizontalAlignment: Text.AlignHCenter
                       color: fc.qzPicked === (qv.q ? qv.q.ans : -1) ? root.green : root.accent; font.pixelSize: root.fs(20)
                       text: fc.qzPicked === (qv.q ? qv.q.ans : -1) ? root.t("box %1, %2", fc.qzBox, fc.when(fc.qzBox)).toUpperCase() : root.t("back to box 1").toUpperCase() }
                Serif { visible: qv.answered && !!qv.q && qv.q.x !== ""; width: 858; wrapMode: Text.WordWrap
                        font.pixelSize: root.fs(32); color: "#333"; lineHeight: 1.15; text: qv.q ? qv.q.x : "" }
            }
        }
        Rectangle { visible: qfl.contentHeight > qfl.height + 1; x: 858 + 8; width: 6; radius: 3; color: "#555"
                    y: qfl.height * qfl.visibleArea.yPosition; height: Math.max(40, qfl.height * qfl.visibleArea.heightRatio) }
        // scratch pad: covers the answers, the question stays in view; wiped for each question
        Rectangle {
            visible: fc.padOn; y: Math.min(qq.height, 300) + 10; width: 858; height: qv.height - y; color: "white"
            MouseArea { anchors.fill: parent }
            Row { id: padBar; spacing: 14
                Caps { width: 290; height: 76; verticalAlignment: Text.AlignVCenter; text: root.t("SCRATCH PAD"); color: "#777" }
                Btn { width: 170; height: 76; size: 26; label: root.t("Undo"); dim: pad.strokes.length === 0; onClicked: if (pad.strokes.length) pad.strokes = pad.strokes.slice(0, -1) }
                Btn { width: 170; height: 76; size: 26; label: root.t("Clear"); dim: pad.strokes.length === 0; onClicked: pad.strokes = [] }
                Btn { width: 170; height: 76; size: 26; label: root.t("Done"); filled: true; onClicked: fc.padOn = false } }
            ScribblePad {
                id: pad; anchors.top: padBar.bottom; anchors.topMargin: 12; anchors.bottom: parent.bottom; width: 858
                active: fc.padOn && fc.mode === "quiz"
                onFinished: (pts) => { if (pts.length) pad.strokes = pad.strokes.concat([{ id: pad.strokes.length, by: "", col: "#000000", pts: pts }]) }
            }
        }
    }
    Row { visible: fc.mode === "quiz"; anchors.bottom: parent.bottom; spacing: 14
        Btn { width: 200; height: 100; size: 26; label: root.t("Quit quiz"); onClicked: { fc.padOn = false; pad.strokes = []; fc.mode = "home"; fc.refresh() } }
        Btn { width: 230; height: 100; size: 26; label: fc.padOn ? root.t("Hide pad") : root.t("Scratch pad"); filled: fc.padOn; onClicked: fc.padOn = !fc.padOn }
        Btn { width: 400; height: 100; size: 32; label: fc.qzi >= fc.qz.length - 1 ? root.t("Finish ›") : root.t("Next question ›"); filled: fc.qzPicked >= 0; dim: fc.qzPicked < 0; onClicked: if (fc.qzPicked >= 0) fc.nextQ() } }

    // ---------- quiz result ----------
    Column {
        visible: fc.mode === "quizdone"
        anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; spacing: 30
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("Quiz finished"); font.pixelSize: root.fs(64); font.weight: Font.DemiBold }
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: fc.qzScore + " / " + fc.qz.length; font.family: root.serif; font.pixelSize: root.fs(140)
               color: fc.qzScore === fc.qz.length ? root.green : fc.qzMissed.length > fc.qz.length / 2 ? root.accent : "black" }
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); color: "#555"
               text: fc.qzMissed.length ? root.t("%1 missed. Practise them again, with the answers in a new order.", fc.qzMissed.length) : root.t("Perfect round!") }
        Btn { visible: fc.qzMissed.length > 0; width: 858; height: 110; size: 36; label: root.t("Practise missed (%1)", fc.qzMissed.length); filled: true; onClicked: fc.startQuiz(fc.deckIx, fc.qzMissed) }
        Row { spacing: 18
            Btn { width: 420; height: 110; size: 32; label: root.t("Decks"); onClicked: { fc.mode = "home"; fc.refresh() } }
            Btn { width: 420; height: 110; size: 32; label: root.t("New quiz"); filled: fc.qzMissed.length === 0; onClicked: fc.startQuiz(fc.deckIx) } }
    }
}
