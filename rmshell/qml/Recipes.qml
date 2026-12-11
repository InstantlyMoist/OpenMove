import QtQuick
import "RecipesLib.js" as RL
import "RecipesData.js" as RD
// Recipes: a library with search and categories, a recipe page with a servings scaler,
// a cooking mode (one big step per screen, built-in timers, ingredient ticks), your own recipes,
// and import from a web page that carries schema.org Recipe data.
Item {
    id: fc
    property string mode: "list"              // list | view | cook | add | import
    property var userList: []                 // recipes you added or imported (stored in recipes_user)
    readonly property var allRecipes: RD.RECIPES.concat(userList)
    readonly property var cats: ["All"].concat(RL.CATEGORIES)
    // t: "All"
    property string q: ""
    property string cat: "All"
    property int lpage: 0
    readonly property var found: RL.filterRecipes(allRecipes, q, cat)
    readonly property int lpages: Math.max(1, Math.ceil(found.length / 6))
    readonly property var pageRecipes: found.slice(lpage * 6, lpage * 6 + 6)

    // ── recipe page ──
    property var cur: null
    property int serves: 4
    property string tab: "ing"                // ing | method
    property int ipage: 0
    property int mpage: 0
    property bool confirmDel: false
    property string status: ""
    readonly property real factor: cur ? RL.scaleFactor(cur.serves, serves) : 1
    readonly property var steps: cur ? cur.steps : []

    // ── cooking ──
    property int stepIx: 0
    property var checks: ({})
    property bool ingsOpen: false
    property int opage: 0
    property real nowMs: Date.now()
    property real timerEnd: 0
    property int timerLen: 0
    readonly property string stepText: mode === "cook" && stepIx < steps.length ? steps[stepIx] : ""
    readonly property var stepTimers: RL.parseTimers(stepText)
    readonly property real remain: timerEnd > nowMs ? (timerEnd - nowMs) / 1000 : 0
    readonly property bool timeUp: timerEnd > 0 && nowMs >= timerEnd

    // ── typing (one keyboard for search, names, the add form and the web address) ──
    property string target: ""                // "" | search | name | ing | step | url
    property bool kbOn: false
    property string draft: ""                 // what is typed for an ingredient or step, shown in its box

    // ── add form ──
    property string nName: ""
    property int nServes: 4
    property int nMins: 30
    property var nIngs: []
    property var nSteps: []

    // ── import from a web page ──
    property string impUrl: "https://"
    property string impState: ""              // "" | loading | badurl | neterr | nore | found
    property var impRecipe: null
    property int impTicket: 0

    readonly property string headTitle: mode === "list" ? root.t("Recipes") : mode === "view" ? (cur ? cur.name : "")
        : mode === "cook" ? (stepIx < steps.length ? root.t("Step %1 of %2", stepIx + 1, steps.length) : root.t("Finished"))
        : mode === "add" ? root.t("New recipe") : root.t("From a web page")

    function persist() { sys.writeData("recipes_user", JSON.stringify(userList)) }
    Component.onCompleted: { try { userList = JSON.parse(sys.readData("recipes_user") || "[]") } catch (e) { userList = [] } }
    onModeChanged: root.appKeepAwake = (mode === "cook")
    Component.onDestruction: root.appKeepAwake = false

    function pick(t) {
        target = t
        kb.shift = t === "name" || t === "step" || t === "ing" || t === "search"
        kb.text = t === "name" ? nName : t === "url" ? impUrl : t === "search" ? q : ""
        draft = ""
        kbOn = true
    }
    function closeKb() { kbOn = false; target = "" }
    function enterKey() {
        var t = kb.text.trim()
        if (target === "ing" || target === "step") {
            if (t) {
                if (target === "ing") nIngs = nIngs.concat([t]); else nSteps = nSteps.concat([t])
                kb.text = ""; draft = ""
            }
        } else if (target === "url") fetchUrl()
        else closeKb()
    }

    function goList() { impTicket++; mode = "list"; closeKb(); confirmDel = false; ingsOpen = false }
    function back() {
        if (mode === "list") root.go(root.backTo("apps"))
        else if (mode === "cook") { mode = "view"; ingsOpen = false; timerEnd = 0; closeKb() }
        else goList()
    }
    function isUser(r) { return r !== null && userList.some(function (u) { return u.id === r.id }) }
    function openRecipe(r) {
        cur = r; serves = r.serves; tab = "ing"; ipage = 0; mpage = 0; confirmDel = false; status = ""
        mode = "view"
    }
    function delRecipe() {
        userList = userList.filter(function (u) { return u.id !== cur.id })
        persist(); goList()
        lpage = Math.min(lpage, lpages - 1)
    }

    // shopping list: ingredient names into the same store the Shopping app uses (key -> true)
    function addToShopping() {
        var o = {}
        try { o = JSON.parse(sys.readData("shopping") || "{}") } catch (e) { o = {} }
        var n = 0
        for (var i = 0; i < cur.ingredients.length; i++) {
            var k = RL.shoppingName(cur.ingredients[i])
            if (k && !o[k]) { o[k] = true; n++ }
        }
        sys.writeData("shopping", JSON.stringify(o))
        status = n ? (n === 1 ? root.t("1 item added to Shopping") : root.t("%1 items added to Shopping", n)) : root.t("All of these are on your Shopping list already")
    }

    // cooking
    function startCook() { stepIx = 0; checks = ({}); ingsOpen = false; timerEnd = 0; mode = "cook" }
    function goStep(n) { stepIx = Math.max(0, Math.min(steps.length, n)); ingsOpen = false }
    function turn(d) {
        if (mode === "cook" && !ingsOpen) goStep(stepIx + d)
        else if (mode === "list") lpage = Math.max(0, Math.min(lpages - 1, lpage + d))
        else if (mode === "view" && tab === "ing") ipage = Math.max(0, Math.min(Math.ceil(cur.ingredients.length / 9) - 1, ipage + d))
        else if (mode === "view") mpage = Math.max(0, Math.min(Math.ceil(steps.length / 3) - 1, mpage + d))
    }
    function startTimer(sec) { timerLen = sec; nowMs = Date.now(); timerEnd = nowMs + sec * 1000 }
    function toggleCheck(i) { var c = JSON.parse(JSON.stringify(checks)); c[i] = !c[i]; checks = c }

    // adding your own
    function openAdd() { nName = ""; nServes = 4; nMins = 30; nIngs = []; nSteps = []; closeKb(); mode = "add" }
    function saveNew() {
        var rec = { id: "u" + Date.now(), name: nName.trim(), cat: "My recipes", serves: nServes, mins: nMins,
                    ingredients: nIngs, steps: nSteps }
        userList = userList.concat([rec]); persist(); openRecipe(rec)
    }
    function openImport() { impState = ""; impRecipe = null; closeKb(); mode = "import" }

    function fetchUrl() {
        var u = impUrl.trim()
        closeKb()
        if (!/^https?:\/\/[^\s\/]+\.[^\s]+/i.test(u)) { impState = "badurl"; return }
        var my = ++impTicket
        impState = "loading"; impRecipe = null
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE || my !== impTicket) return
            if (x.status !== 200) { impState = "neterr"; return }
            var r = RL.parseRecipeHtml(x.responseText)
            if (!r) { impState = "nore"; return }
            r.source = u
            impRecipe = r; impState = "found"
        }
        x.timeout = 20000
        x.ontimeout = function () { if (my === impTicket) impState = "neterr" }
        x.open("GET", u); x.send()
    }
    function saveImported() {
        if (!impRecipe) return
        var rec = JSON.parse(JSON.stringify(impRecipe)); rec.id = "u" + Date.now(); rec.cat = "My recipes"
        userList = userList.concat([rec]); persist(); openRecipe(rec)
    }

    Connections { target: root; function onPageTurn(d) { fc.turn(d) } }

    // one timer clock for cooking; it stops ticking once the time is up
    Timer { interval: 1000; repeat: true; running: fc.timerEnd > 0 && fc.nowMs < fc.timerEnd
            onTriggered: fc.nowMs = Date.now() }

    // ── header ──
    Item {
        id: hdr; x: 0; y: 0; width: 858; height: 120
        Btn { x: 0; y: 12; width: 240; height: 96; size: 30
              label: fc.mode === "list" ? root.backLabel("apps") : fc.mode === "cook" ? root.t("‹ Stop") : root.t("‹ Back")
              onClicked: fc.back() }
        Serif { x: 264; y: 0; width: fc.mode === "cook" ? 320 : 594; height: 120; elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter; text: fc.headTitle; font.pixelSize: root.fs(50); font.weight: Font.DemiBold }
        Btn { visible: fc.mode === "cook"; x: 598; y: 12; width: 260; height: 96; size: 30; label: root.t("Ingredients")
              onClicked: { fc.opage = 0; fc.ingsOpen = true } }
    }

    // ══════════ library ══════════
    Item {
        id: lib; visible: fc.mode === "list"; x: 0; y: 130; width: 858; height: 1470
        Rectangle { x: 0; y: 0; width: 420; height: 96; border.width: 3; border.color: "black"; radius: 12
                    Serif { anchors.fill: parent; anchors.leftMargin: 20; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                            text: fc.q ? fc.q : root.t("Search by name or ingredient"); font.pixelSize: root.fs(32); color: fc.q ? "black" : "#777" }
                    MouseArea { anchors.fill: parent; onClicked: fc.pick("search") } }
        Btn { x: 434; y: 0; width: 200; height: 96; size: 30; label: root.t("+ Add"); onClicked: fc.openAdd() }
        Btn { x: 648; y: 0; width: 210; height: 96; size: 28; label: root.t("From web"); onClicked: fc.openImport() }

        Caps { x: 4; y: 124; text: fc.cat !== "All" ? (fc.found.length === 1 ? root.t("1 RECIPE IN %1", root.t(fc.cat).toUpperCase()) : root.t("%1 RECIPES IN %2", fc.found.length, root.t(fc.cat).toUpperCase()))
                                    : (fc.found.length === 1 ? root.t("1 RECIPE") : root.t("%1 RECIPES", fc.found.length)) }
        Btn { visible: fc.q !== "" || fc.cat !== "All"; x: 638; y: 110; width: 220; height: 56; size: 24; label: root.t("Show all")
              onClicked: { fc.q = ""; fc.cat = "All"; fc.lpage = 0 } }

        Flow {
            x: 0; y: 180; width: 858; spacing: 12
            Repeater {
                model: fc.cats
                Rectangle {
                    readonly property bool on: fc.cat === modelData
                    width: chipT.implicitWidth + 40; height: 76; radius: 38; border.width: 3
                    color: on ? "black" : "white"
                    Text { id: chipT; anchors.centerIn: parent; text: root.t(modelData); font.family: root.sans; font.pixelSize: root.fs(26)
                           font.weight: Font.DemiBold; color: parent.on ? "white" : "black" }
                    MouseArea { anchors.fill: parent; onClicked: { fc.cat = modelData; fc.lpage = 0 } }
                }
            }
        }

        Column {
            x: 0; y: 540; width: 858; spacing: 8
            Repeater {
                model: fc.pageRecipes
                Rectangle {
                    width: 858; height: 116; radius: 14; border.width: 3; border.color: "black"; color: "white"
                    Serif { x: 24; y: 10; width: 810; elide: Text.ElideRight; text: modelData.name; font.pixelSize: root.fs(44); font.weight: Font.DemiBold }
                    Caps { x: 24; y: 74; width: 810; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(17)
                           text: (modelData.serves === 1 ? root.t("1 SERVING") : root.t("%1 SERVINGS", modelData.serves)) + "  ·  " + root.t(RL.formatDuration(modelData.mins * 60)).toUpperCase() + "  ·  " + root.t(modelData.cat).toUpperCase() }
                    MouseArea { anchors.fill: parent; onClicked: fc.openRecipe(modelData) }
                }
            }
        }
        Text { visible: fc.found.length === 0; x: 0; y: 380; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
               font.family: root.sans; font.pixelSize: root.fs(30); color: "#555"
               text: root.t("No recipes match that search.\nTry another word, or tap ‹ Show all.") }

        Row {
            x: 0; y: 1300; spacing: 16
            Btn { width: 260; height: 96; label: root.t("‹ Prev"); dim: fc.lpage === 0; onClicked: fc.lpage = Math.max(0, fc.lpage - 1) }
            Text { width: 300; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(30); text: (fc.lpage + 1) + " / " + fc.lpages }
            Btn { width: 260; height: 96; label: root.t("Next ›"); dim: fc.lpage >= fc.lpages - 1; onClicked: fc.lpage = Math.min(fc.lpages - 1, fc.lpage + 1) }
        }
        Text { x: 0; y: 1420; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
               font.family: root.sans; font.pixelSize: root.fs(24); color: "#666"
               text: root.t("Tap a recipe to open it. Tap + Add to write your own, or From web to copy one from a recipe page.") }
    }

    // ══════════ recipe page ══════════
    Item {
        id: view; visible: fc.mode === "view" && fc.cur !== null; x: 0; y: 130; width: 858; height: 1470
        Btn { x: 0; y: 0; width: 96; height: 84; size: 40; label: "−"; dim: fc.serves <= 1
              onClicked: fc.serves = Math.max(1, fc.serves - 1) }
        Serif { x: 110; y: 0; width: 150; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: fc.serves; font.pixelSize: root.fs(50); font.weight: Font.DemiBold }
        Btn { x: 274; y: 0; width: 96; height: 84; size: 40; label: "+"; onClicked: fc.serves = Math.min(50, fc.serves + 1) }
        Caps { x: 392; y: 0; width: 220; text: root.t("Servings"); color: "#555"; font.pixelSize: root.fs(20) }
        Btn { visible: fc.isUser(fc.cur)
              x: 658; y: 0; width: 200; height: 84; size: 26; label: fc.confirmDel ? root.t("Tap again") : root.t("Delete")
              onClicked: { if (fc.confirmDel) fc.delRecipe(); else fc.confirmDel = true } }
        Caps { x: 4; y: 92; text: fc.cur && fc.factor !== 1 ? root.t("Total %1  ·  amounts scaled", root.t(RL.formatDuration(fc.cur.mins * 60))) : root.t("Total %1", fc.cur ? root.t(RL.formatDuration(fc.cur.mins * 60)) : "")
               color: "#666"; font.pixelSize: root.fs(18) }

        Btn { x: 0; y: 130; width: 420; height: 90; size: 32; label: root.t("Ingredients"); filled: fc.tab === "ing"
              onClicked: fc.tab = "ing" }
        Btn { x: 438; y: 130; width: 420; height: 90; size: 32; label: root.t("Method"); filled: fc.tab === "method"
              onClicked: { fc.tab = "method" } }

        // ingredients
        Column {
            visible: fc.tab === "ing"; x: 0; y: 236; width: 858; spacing: 0
            Repeater {
                model: fc.cur ? fc.cur.ingredients.slice(fc.ipage * 9, fc.ipage * 9 + 9) : []
                Item {
                    width: 858; height: 88
                    Serif { x: 8; y: 0; width: 842; height: 84; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
                            text: RL.scaleLine(modelData, fc.factor); font.pixelSize: root.fs(34) }
                    Rectangle { x: 0; y: 87; width: 858; height: 1; color: "#cccccc" }
                }
            }
        }
        // method
        Column {
            visible: fc.tab === "method"; x: 0; y: 236; width: 858; spacing: 16
            Repeater {
                model: fc.cur ? fc.cur.steps.slice(fc.mpage * 3, fc.mpage * 3 + 3) : []
                Item {
                    width: 858; height: 260
                    Serif { x: 0; y: 0; width: 60; text: (fc.mpage * 3 + index + 1) + "."; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                    Serif { x: 70; y: 0; width: 788; height: 260; wrapMode: Text.WordWrap; text: modelData; font.pixelSize: root.fs(33); lineHeight: 1.15; lineHeightMode: Text.ProportionalHeight
                            fontSizeMode: Text.Fit; minimumPixelSize: 22; elide: Text.ElideRight }
                }
            }
        }
        Row {
            x: 0; y: 1110; spacing: 16
            Btn { width: 260; height: 84; label: root.t("‹ Prev"); dim: fc.tab === "ing" ? fc.ipage === 0 : fc.mpage === 0
                  onClicked: { if (fc.tab === "ing") fc.ipage = Math.max(0, fc.ipage - 1); else fc.mpage = Math.max(0, fc.mpage - 1) } }
            Text { width: 300; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(28)
                   text: fc.cur ? (fc.tab === "ing" ? root.t("Ingredients %1 / %2", fc.ipage + 1, Math.max(1, Math.ceil(fc.cur.ingredients.length / 9)))
                                                    : root.t("Steps %1 to %2 of %3", fc.mpage * 3 + 1, Math.min(fc.steps.length, fc.mpage * 3 + 3), fc.steps.length)) : "" }
            Btn { width: 260; height: 84; label: root.t("Next ›")
                  dim: fc.tab === "ing" ? (fc.cur ? (fc.ipage + 1) * 9 >= fc.cur.ingredients.length : true) : (fc.cur ? (fc.mpage + 1) * 3 >= fc.steps.length : true)
                  onClicked: { if (fc.tab === "ing") fc.ipage += 1; else fc.mpage += 1 } }
        }
        Btn { visible: fc.tab === "ing"; x: 0; y: 1210; width: 858; height: 84; size: 30; label: root.t("Add these ingredients to my Shopping list")
              onClicked: fc.addToShopping() }
        Caps { visible: fc.tab === "ing" && fc.status !== ""; x: 4; y: 1300; width: 850; text: fc.status; color: root.green; font.pixelSize: root.fs(18) }
        Btn { x: 0; y: 1346; width: 858; height: 100; size: 40; filled: true; label: root.t("Start cooking")
              onClicked: fc.startCook() }
    }

    // ══════════ cooking ══════════
    Item {
        id: cook; visible: fc.mode === "cook"; x: 0; y: 130; width: 858; height: 1470
        Text {
            visible: fc.stepIx < fc.steps.length
            x: 0; y: 0; width: 858; height: 880; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter
            text: fc.stepText; font.family: root.serif; font.pixelSize: root.fs(66); lineHeight: 1.15; lineHeightMode: Text.ProportionalHeight
            fontSizeMode: Text.Fit; minimumPixelSize: 34
        }
        Item {
            visible: fc.stepIx >= fc.steps.length
            x: 0; y: 0; width: 858; height: 880
            Serif { anchors.centerIn: parent; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(96); font.weight: Font.DemiBold
                    text: root.t("All done!\nEnjoy your meal.") }
        }
        // timer strip
        Item {
            x: 0; y: 900; width: 858; height: 220
            Row {
                visible: fc.stepIx < fc.steps.length && fc.timerEnd === 0 && fc.stepTimers.length > 0; spacing: 14; anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: fc.stepTimers.slice(0, 2)
                    Btn { width: fc.stepTimers.length > 1 ? 422 : 858; height: 120; size: 38; filled: true
                          label: root.t("Start %1 timer", root.t(RL.formatDuration(modelData))); onClicked: fc.startTimer(modelData) }
                }
            }
            Column {
                visible: fc.timerEnd > 0; width: 858; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                Text { width: 858; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.weight: Font.DemiBold
                       font.pixelSize: root.fs(fc.timeUp ? 84 : 120); color: fc.timeUp ? root.accent : "black"
                       text: fc.timeUp ? root.t("Time's up!") : RL.clockText(fc.remain) }
                Btn { width: 400; height: 90; anchors.horizontalCenter: parent.horizontalCenter; size: 30
                      label: fc.timeUp ? root.t("Dismiss") : root.t("Stop timer"); onClicked: fc.timerEnd = 0 }
            }
        }
        Btn { x: 0; y: 1190; width: 410; height: 150; size: 40; label: root.t("‹ Back"); dim: fc.stepIx === 0
              onClicked: fc.goStep(fc.stepIx - 1) }
        Btn { x: 448; y: 1190; width: 410; height: 150; size: 40; filled: true
              label: fc.stepIx >= fc.steps.length ? root.t("Start again") : fc.stepIx === fc.steps.length - 1 ? root.t("Finish") : root.t("Next ›")
              onClicked: { if (fc.stepIx >= fc.steps.length) fc.startCook(); else fc.goStep(fc.stepIx + 1) } }
        Caps { x: 0; y: 1370; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#666"; font.pixelSize: root.fs(18)
               text: root.t("The screen stays on while you cook. Tap the ticks in Ingredients as you go.") }
        Btn { x: 0; y: 1400; width: 858; height: 70; size: 26; label: root.t("Stop cooking"); onClicked: fc.back() }

        // ingredient ticks, over the step
        Rectangle {
            visible: fc.ingsOpen; x: 0; y: 0; width: 858; height: 1470; color: "white"; z: 5
            Caps { x: 4; y: 4; text: root.t("Tap to tick what is ready"); color: "#555" }
            Column {
                x: 0; y: 40; width: 858; spacing: 0
                Repeater {
                    model: fc.cur ? fc.cur.ingredients.slice(fc.opage * 9, fc.opage * 9 + 9) : []
                    Rectangle {
                        readonly property int gi: fc.opage * 9 + index
                        readonly property bool on: fc.checks[gi] === true
                        width: 858; height: 96; color: "white"
                        Rectangle { x: 14; y: 20; width: 56; height: 56; border.width: 3; border.color: "black"; color: parent.on ? "black" : "white"
                                    Text { anchors.centerIn: parent; text: "✓"; visible: parent.parent.on; color: "white"; font.pixelSize: 40; font.family: "DejaVu Sans" } }
                        Serif { x: 92; y: 0; width: 750; height: 96; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
                                text: RL.scaleLine(modelData, fc.factor); font.pixelSize: root.fs(34); font.strikeout: parent.on; color: parent.on ? "#888" : "black" }
                        Rectangle { x: 0; y: 95; width: 858; height: 1; color: "#cccccc" }
                        MouseArea { anchors.fill: parent; onClicked: fc.toggleCheck(gi) }
                    }
                }
            }
            Btn { x: 0; y: 1196; width: 260; height: 90; label: root.t("‹ Prev"); dim: fc.opage === 0; onClicked: fc.opage = Math.max(0, fc.opage - 1) }
            Btn { x: 598; y: 1196; width: 260; height: 90; label: root.t("Next ›")
                  dim: fc.cur ? (fc.opage + 1) * 9 >= fc.cur.ingredients.length : true; onClicked: fc.opage += 1 }
            Btn { x: 0; y: 1310; width: 858; height: 110; size: 36; filled: true; label: root.t("Back to the step"); onClicked: fc.ingsOpen = false }
        }
    }

    // ══════════ add your own ══════════
    Item {
        id: addPage; visible: fc.mode === "add"; x: 0; y: 130; width: 858; height: 1470
        Caps { x: 4; y: 0; text: root.t("Name"); color: "#555" }
        Rectangle { x: 0; y: 26; width: 858; height: 90; border.width: 3; border.color: "black"; radius: 12
                    Serif { anchors.fill: parent; anchors.leftMargin: 20; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                            text: fc.nName ? fc.nName : root.t("Tap to type the name"); color: fc.nName ? "black" : "#777"; font.pixelSize: root.fs(36) }
                    MouseArea { anchors.fill: parent; onClicked: fc.pick("name") } }
        Row {
            x: 0; y: 134; spacing: 14
            Caps { y: 30; width: 150; text: root.t("Serves"); color: "#555" }
            Btn { width: 90; height: 84; size: 40; label: "−"; onClicked: fc.nServes = Math.max(1, fc.nServes - 1) }
            Serif { width: 90; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: fc.nServes; font.pixelSize: root.fs(44) }
            Btn { width: 90; height: 84; size: 40; label: "+"; onClicked: fc.nServes = Math.min(50, fc.nServes + 1) }
            Caps { y: 30; width: 150; text: root.t("Minutes"); color: "#555" }
            Btn { width: 90; height: 84; size: 40; label: "−"; onClicked: fc.nMins = Math.max(5, fc.nMins - 5) }
            Serif { width: 110; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: fc.nMins; font.pixelSize: root.fs(44) }
            Btn { width: 90; height: 84; size: 40; label: "+"; onClicked: fc.nMins = fc.nMins + 5 }
        }
        Caps { x: 4; y: 240; text: root.t("Ingredients (%1)  ·  one per line", fc.nIngs.length) ; color: "#555" }
        Rectangle { x: 0; y: 268; width: 858; height: 84; border.width: 3; border.color: "black"; radius: 12
                    Serif { anchors.fill: parent; anchors.leftMargin: 20; verticalAlignment: Text.AlignVCenter
                            readonly property bool typing: fc.target === "ing" && fc.draft !== ""
                            elide: Text.ElideLeft
                            text: typing ? fc.draft + "|" : root.t("Tap to type an ingredient"); color: typing ? "black" : "#777"; font.pixelSize: root.fs(32) }
                    MouseArea { anchors.fill: parent; onClicked: fc.pick("ing") } }
        Column {
            x: 0; y: 366; width: 858; spacing: 4
            Repeater { model: fc.nIngs.slice(-4); Serif { width: 858; elide: Text.ElideRight; text: "•  " + modelData; font.pixelSize: root.fs(30) } }
        }
        Btn { x: 0; y: 560; width: 300; height: 76; size: 26; label: root.t("Remove last"); dim: fc.nIngs.length === 0
              onClicked: fc.nIngs = fc.nIngs.slice(0, -1) }

        Caps { x: 4; y: 660; text: root.t("Steps (%1)  ·  one step per line", fc.nSteps.length); color: "#555" }
        Rectangle { x: 0; y: 688; width: 858; height: 84; border.width: 3; border.color: "black"; radius: 12
                    Serif { anchors.fill: parent; anchors.leftMargin: 20; verticalAlignment: Text.AlignVCenter
                            readonly property bool typing: fc.target === "step" && fc.draft !== ""
                            elide: Text.ElideLeft
                            text: typing ? fc.draft + "|" : root.t("Tap to type a step"); color: typing ? "black" : "#777"; font.pixelSize: root.fs(32) }
                    MouseArea { anchors.fill: parent; onClicked: fc.pick("step") } }
        Column {
            x: 0; y: 786; width: 858; spacing: 6
            Repeater { model: fc.nSteps.slice(-3)
                       Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28)
                               text: (Math.max(0, fc.nSteps.length - 3) + index + 1) + ". " + modelData } }
        }
        Btn { x: 0; y: 1000; width: 300; height: 76; size: 26; label: root.t("Remove last"); dim: fc.nSteps.length === 0
              onClicked: fc.nSteps = fc.nSteps.slice(0, -1) }

        Btn { x: 0; y: 1376; width: 420; height: 96; size: 32; filled: fc.nName.trim() !== "" && fc.nIngs.length > 0 && fc.nSteps.length > 0
              dim: !(fc.nName.trim() !== "" && fc.nIngs.length > 0 && fc.nSteps.length > 0)
              label: root.t("Save recipe")
              onClicked: { if (fc.nName.trim() !== "" && fc.nIngs.length > 0 && fc.nSteps.length > 0) fc.saveNew() } }
        Btn { x: 438; y: 1376; width: 420; height: 96; size: 32; label: root.t("Cancel"); onClicked: fc.goList() }
        Text { x: 0; y: 1300; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#666"
               text: fc.nName.trim() === "" ? root.t("Give it a name, then at least one ingredient and one step.") : root.t("Ready when there is at least one ingredient and one step.") }
    }

    // ══════════ import from a web page ══════════
    Item {
        id: imp; visible: fc.mode === "import"; x: 0; y: 130; width: 858; height: 1470
        Serif { x: 0; y: 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); lineHeight: 1.15; lineHeightMode: Text.ProportionalHeight
                text: root.t("Paste the address of a recipe page from a food website. The recipe is copied here, so you can cook from it without the internet.") }
        Caps { x: 4; y: 170; text: root.t("Address"); color: "#555" }
        Rectangle { x: 0; y: 200; width: 858; height: 90; border.width: 3; border.color: "black"; radius: 12
                    Text { anchors.fill: parent; anchors.leftMargin: 20; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                           text: fc.impUrl; font.family: root.sans; font.pixelSize: root.fs(30) }
                    MouseArea { anchors.fill: parent; onClicked: fc.pick("url") } }
        Btn { x: 0; y: 312; width: 858; height: 96; size: 34; filled: true; dim: fc.impState === "loading"
              label: fc.impState === "loading" ? root.t("Fetching…") : root.t("Fetch recipe")
              onClicked: { if (fc.impState !== "loading") fc.fetchUrl() } }

        Text { visible: fc.impState === "badurl"; x: 0; y: 440; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(30); color: root.accent
               text: root.t("That does not look like a web address. It should start with https:// and name a site.") }
        Text { visible: fc.impState === "neterr"; x: 0; y: 440; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(30); color: root.accent
               text: root.t("Could not reach that page. Check the Wi-Fi and try again.") }
        Text { visible: fc.impState === "nore"; x: 0; y: 440; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(30)
               text: root.t("No recipe was found on that page. Try another recipe page, or add the recipe by hand with + Add.") }
        Text { visible: fc.impState === "loading"; x: 0; y: 440; width: 858; font.family: root.sans; font.pixelSize: root.fs(30); color: "#555"
               text: root.t("Fetching the page. This can take a little while.") }

        Rectangle {
            visible: fc.impState === "found" && fc.impRecipe !== null
            x: 0; y: 440; width: 858; height: 760; border.width: 3; border.color: "black"; radius: 16
            Serif { x: 24; y: 18; width: 810; elide: Text.ElideRight; font.pixelSize: root.fs(48); font.weight: Font.DemiBold; text: fc.impRecipe ? fc.impRecipe.name : "" }
            Caps { x: 24; y: 90; width: 810; color: "#666"; font.pixelSize: root.fs(17)
                   text: fc.impRecipe ? root.t("%1 SERVINGS  ·  %2  ·  %3 INGREDIENTS, %4 STEPS", fc.impRecipe.serves, root.t(RL.formatDuration(fc.impRecipe.mins * 60)).toUpperCase(), fc.impRecipe.ingredients.length, fc.impRecipe.steps.length) : "" }
            Column {
                x: 24; y: 150; width: 810; spacing: 6
                Repeater { model: fc.impRecipe ? fc.impRecipe.ingredients.slice(0, 6) : []; Serif { width: 810; elide: Text.ElideRight; text: "•  " + modelData; font.pixelSize: root.fs(30) } }
                Serif { visible: fc.impRecipe && fc.impRecipe.ingredients.length > 6; text: root.t("…and more"); color: "#666"; font.pixelSize: root.fs(28) }
            }
            Btn { x: 24; y: 620; width: 400; height: 110; size: 30; filled: true; label: root.t("Save to my recipes"); onClicked: fc.saveImported() }
            Btn { x: 434; y: 620; width: 400; height: 110; size: 30; label: root.t("Discard"); onClicked: fc.goList() }
        }
        Btn { visible: fc.impState === "loading"; x: 0; y: 520; width: 858; height: 96; size: 30
              label: root.t("Cancel"); onClicked: { fc.impTicket++; fc.impState = "" } }
        Btn { visible: fc.impState === "nore" || fc.impState === "neterr" || fc.impState === "badurl"; x: 0; y: 1300; width: 858; height: 96; size: 30
              label: root.t("‹ Back to recipes"); onClicked: fc.goList() }
    }

    // ── typing ──
    Keyboard {
        id: kb
        visible: fc.kbOn && fc.target !== "" && (fc.mode === "list" || fc.mode === "add" || fc.mode === "import")
        anchors.bottom: parent.bottom
        onTextChanged: {
            if (fc.target === "name") fc.nName = text
            else if (fc.target === "url") fc.impUrl = text
            else if (fc.target === "search") { fc.q = text; fc.lpage = 0 }
            else if (fc.target === "ing" || fc.target === "step") fc.draft = text
        }
        onEnter: fc.enterKey()
        onHide: fc.kbOn = false
    }
}
