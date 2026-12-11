import QtQuick
import "AdventureLogic.js" as A
Item {
    id: ad
    // game state is kept by code, the AI only narrates
    property int hp: 10
    property int depth: 0
    property var inv: []
    property string story: ""
    property var choices: []
    property string phase: "title"          // title | thinking | play | won | dead
    property string live: ""
    property string err: ""
    property string lastChoice: ""
    property string pendingNote: ""
    property bool asking: false
    property int wins: 0
    readonly property string world: "You narrate a short text adventure set in Brasswick, a clockwork city, and the lamp-lit tunnels beneath it. The player is an apprentice lamplighter hunting for the stolen Moon Lantern. Write in second person, present tense, vivid and calm. Never decide the outcome yourself: follow the EVENT you are given exactly. Reply in this exact format: one short paragraph of at most 60 words, then a blank line, then three numbered choices like\n1. Climb the ladder\n2. Open the door\n3. Wait and listen\nEach choice is under 7 words."
    function save() { sys.writeData("adventure", JSON.stringify({ hp: hp, depth: depth, inv: inv, story: story, choices: choices, phase: (phase === "thinking" || phase === "title") && choices.length ? "play" : phase, wins: wins })) }
    function load() { try { var o = JSON.parse(sys.readData("adventure") || "{}"); wins = o.wins || 0
        if (o.story && (o.phase === "play" || o.phase === "won" || o.phase === "dead")) { hp = o.hp; depth = o.depth; inv = o.inv || []; story = o.story; choices = o.choices || []; phase = o.phase } } catch (e) {} }
    function begin() {
        hp = 10; depth = 0; inv = []; story = ""; choices = []; err = ""; lastChoice = ""; pendingNote = ""; snap = null
        narrate("The adventure begins at dusk at the lamplighters' guild; the apprentice descends a spiral stair into the tunnels.", { kind: "none", text: "The adventure begins." })
    }
    // Offline AI settings (Settings > Offline AI); defaults give the original behaviour
    function aiTokens(base) { var l = root.setting("ai.length", "normal"); return Math.round(base * (l === "short" ? 0.5 : l === "long" ? 2 : 1)) }
    function aiTemp(base) { var c = root.setting("ai.creativity", "balanced"); return Math.max(0.1, Math.min(1.2, base + (c === "precise" ? -0.3 : c === "creative" ? 0.3 : 0))) }
    function aiStyle() { var s = root.setting("ai.style", "plain"); return s === "friendly" ? " Be warm and friendly." : s === "concise" ? " Be very concise: one or two short sentences." : "" }
    function aiLang() { var l = root.setting("ai.language", "auto"); return l === "auto" ? "" : " Write in " + l + "." }
    function narrate(prompt, ev) {
        phase = "thinking"; live = ""; err = ""; asking = true; lastKind = ev.kind
        var status = "HP " + hp + "/10. Depth " + depth + " of 10. Pack: " + (inv.length ? inv.join(", ") : "empty") + "."
        var fin = ev.kind === "goal" ? " This is the last scene: give only the paragraph, no choices." : ev.kind === "dead" ? " The player collapses; this is the last scene: give only the paragraph, no choices." : ""
        llm.ask([{ role: "system", content: world + aiStyle() + aiLang() }, { role: "user", content: status + "\n" + prompt + "\nEVENT: " + ev.text + (pendingNote ? " " + pendingNote : "") + fin }], aiTokens(190), aiTemp(0.8))
    }
    function choose(i) {
        if (phase !== "play") return
        lastChoice = choices[i]
        var ev = A.rollEvent(Math.random(), Math.random(), depth)
        snap = { hp: hp, depth: depth, inv: inv, note: pendingNote, kind: lastKind }
        var n = A.applyEvent({ hp: hp, depth: depth, inv: inv }, ev)
        hp = n.hp; depth = n.depth; inv = n.inv; pendingNote = n.note
        if (hp <= 0) ev = { kind: "dead", text: "The player is badly hurt and collapses.", dmg: 0, item: "" }
        narrate("The player chose: " + lastChoice + ".", ev)
    }
    property string lastKind: ""
    property var snap: null
    function rollback() { if (snap) { hp = snap.hp; depth = snap.depth; inv = snap.inv; pendingNote = snap.note; lastKind = snap.kind; snap = null } }
    function use(name) {
        if (phase !== "play") return
        var n = A.useItem({ hp: hp, depth: depth, inv: inv }, name); if (!n) return
        hp = n.hp; depth = n.depth; inv = n.inv; save()
    }
    function finish(text) {
        asking = false
        var t = A.parseTurn(text)
        story = t.story
        if (lastKind === "goal") { phase = "won"; wins++; choices = [] }
        else if (lastKind === "dead") { phase = "dead"; choices = [] }
        else { phase = "play"; choices = t.choices }
        lastKind = ""; snap = null; live = ""; save()
    }
    Connections { target: llm
        function onToken(t) { if (ad.asking) ad.live += t }
        function onFinished(t) { if (ad.asking) ad.finish(t) }
        function onFailed(e) { if (!ad.asking) return; ad.asking = false; ad.rollback(); ad.err = root.t("The AI could not answer (%1).", e); ad.phase = ad.story ? "play" : "title"; if (ad.story && !ad.choices.length) ad.choices = A.parseTurn("").choices; ad.live = "" } }
    Component.onCompleted: { load(); llm.warm() }

    AppHeader { id: hd; title: root.t("Adventure"); note: phase === "title" ? root.t("THE MOON LANTERN") : root.t("DEPTH %1 / 10", depth) }

    // title
    Column { visible: ad.phase === "title"; anchors.top: hd.bottom; anchors.topMargin: 50; spacing: 28; width: 858
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(54); font.weight: Font.DemiBold; text: root.t("The Moon Lantern") }
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(36); color: "#333"; lineHeight: 1.15
                text: root.t("Brasswick's Moon Lantern has been stolen, and the streetlamps are failing. You are an apprentice lamplighter. Climb down into the tunnels beneath the clockwork city and bring it home.\n\nThe local AI tells the story and offers three choices each turn. Your health, depth and pack are tracked for real: ten steps down, ten health.") }
        Caps { color: "#666"; text: root.t("VICTORIES: %1", ad.wins) }
        Serif { visible: ad.err !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.accent; text: ad.err }
        Btn { visible: ad.story !== "" && ad.choices.length > 0 && ad.hp > 0; width: 420; height: 110; label: root.t("Continue"); size: 38; onClicked: ad.phase = "play" }
        Btn { width: 420; height: 110; label: llm.status === "loading" ? root.t("Waking the AI…") : root.t("Begin"); filled: true; size: 38; onClicked: ad.begin() } }

    // play
    Item { visible: ad.phase !== "title"; anchors.top: hd.bottom; anchors.topMargin: 6; anchors.bottom: parent.bottom; width: 858
        // status bar
        Item { id: bar; width: 858; height: 150
            Rectangle { width: 858; height: 3; color: "black" }
            Caps { x: 0; y: 16; text: root.t("HEALTH"); color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 2 }
            Row { x: 0; y: 44; spacing: 6
                Repeater { model: 10
                    Rectangle { width: 40; height: 30; radius: 6; border.width: 3; color: index < ad.hp ? (ad.hp <= 3 ? root.accent : root.green) : "white" } } }
            Caps { x: 560; y: 16; text: root.t("DEPTH"); color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 2 }
            Row { x: 560; y: 44; spacing: 4
                Repeater { model: 10
                    Rectangle { width: 26; height: 30; border.width: 3; color: index < ad.depth ? root.blue : "white" } } }
            Flow { y: 90; width: 858; spacing: 8
                Repeater { model: ad.inv
                    Rectangle { height: 48; width: it.implicitWidth + 28; radius: 24; border.width: 3
                        readonly property bool usable: modelData === "Healing herb" || modelData === "Brass compass"
                        color: usable ? "#d6eedc" : "white"
                        Text { id: it; anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(22); text: parent.usable ? root.t("%1 · use", root.t(modelData)) : root.t(modelData) }
                        MouseArea { anchors.fill: parent; onClicked: ad.use(modelData) } } }
                Text { visible: ad.inv.length === 0; font.family: root.sans; font.pixelSize: root.fs(22); color: "#666"; text: root.t("Pack empty") } } }
        // narration
        Serif { id: nar; anchors.top: bar.bottom; anchors.topMargin: 16; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(38); lineHeight: 1.15
                color: ad.phase === "thinking" ? "#777" : "black"
                text: ad.phase === "thinking" ? root.t("The lamps flicker…") : ad.story }
        Caps { visible: ad.phase === "thinking"; anchors.top: nar.bottom; anchors.topMargin: 10; color: root.blue
               text: llm.status === "loading" ? root.t("WAKING THE AI…") : ad.live ? root.t("WRITING…") : root.t("THINKING…") }
        Serif { visible: ad.err !== ""; anchors.top: nar.bottom; anchors.topMargin: 10; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.accent; text: ad.err }
        Serif { visible: ad.pendingNote !== "" && ad.phase !== "thinking" && ad.phase !== "title"; anchors.bottom: opts.top; anchors.bottomMargin: 12; width: 858; font.pixelSize: root.fs(28); color: root.amber; text: root.t(ad.pendingNote) }
        // choices / end
        Column { id: opts; anchors.bottom: parent.bottom; spacing: 14; width: 858
            Repeater { model: ad.phase === "play" ? ad.choices : []
                Rectangle { width: 858; height: 100; radius: 14; border.width: 3
                    Text { x: 24; anchors.verticalCenter: parent.verticalCenter; width: 810; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(32); font.weight: Font.DemiBold; text: (index + 1) + ".  " + root.t(modelData) }
                    MouseArea { anchors.fill: parent; onClicked: ad.choose(index) } } }
            Rectangle { visible: ad.phase === "won" || ad.phase === "dead"; width: 858; height: 100; radius: 14; color: ad.phase === "won" ? "#d6eedc" : "#f7d0d2"; border.width: 3
                Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(32); font.weight: Font.DemiBold; text: ad.phase === "won" ? root.t("You brought the lantern home!") : root.t("You fell in the dark.") } }
            Row { spacing: 18
                Btn { width: 420; label: ad.phase === "thinking" ? root.t("Stop") : root.t("New adventure"); filled: ad.phase === "won" || ad.phase === "dead"
                      onClicked: { if (ad.phase === "thinking") { ad.asking = false; llm.stop(); ad.rollback(); ad.live = ""; ad.phase = ad.story ? "play" : "title"; if (ad.story && !ad.choices.length) ad.choices = A.parseTurn("").choices } else ad.begin() } }
                Btn { width: 420; label: root.t("Quit to title"); dim: ad.phase === "thinking"; onClicked: { if (ad.phase !== "thinking") { ad.phase = "title"; ad.save() } } } } }
    }
    Timer { interval: 500; running: String(root.page).indexOf("#demo") >= 0; onTriggered: ad.begin() }   // README screenshots
}
