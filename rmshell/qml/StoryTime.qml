import QtQuick
import "StoryTime.js" as S
Item {
    id: st
    readonly property var heroes: ["a little fox", "a sleepy dragon", "a girl named Mila", "a boy named Sam", "a tiny robot", "a wise old owl"]
    readonly property var places: ["a moonlit forest", "a cloud castle", "the deep sea", "a cosy village", "a faraway island", "a snowy mountain"]
    readonly property var moods: ["cosy", "magical", "funny", "brave", "dreamy"]
    // the choices are shown through root.t (the AI gets the English):
    // t: "a little fox"
    // t: "a sleepy dragon"
    // t: "a girl named Mila"
    // t: "a boy named Sam"
    // t: "a tiny robot"
    // t: "a wise old owl"
    // t: "a moonlit forest"
    // t: "a cloud castle"
    // t: "the deep sea"
    // t: "a cosy village"
    // t: "a faraway island"
    // t: "a snowy mountain"
    // t: "cosy"
    // t: "magical"
    // t: "funny"
    // t: "brave"
    // t: "dreamy"
    property int hi: 0
    property int pi: 0
    property int mi: 0
    property string view: "menu"             // menu | read
    property var story: ({ title: "", pages: [], done: false })
    property int pageIdx: 0
    property var opts: []
    property string job: ""                  // "" | page | opts
    property string live: ""
    property string err: ""
    property var saved: []
    readonly property bool busy: job !== ""
    readonly property int maxPages: 5
    function persist() {
        var s = saved.filter(function(x) { return x.id !== story.id })
        s.unshift(story); saved = s.slice(0, 10); sys.writeData("storytime", JSON.stringify(saved))
    }
    function cap(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    function startStory() {
        story = { id: Date.now(), title: cap(heroes[hi].replace(/^(a|an|the) /, "")) + " in " + places[pi].replace(/^(a|an|the) /, ""), hero: heroes[hi], place: places[pi], mood: moods[mi], pages: [], done: false }
        pageIdx = 0; opts = []; err = ""; view = "read"; pendingDone = false
        writePage("Write the opening of a short bedtime story, about 60 words. Hero: " + story.hero + ". Setting: " + story.place + ". Mood: " + story.mood + ". End at a moment where something is about to happen.")
    }
    // Offline AI settings (Settings > Offline AI); defaults give the original behaviour
    function aiTokens(base) { var l = root.setting("ai.length", "normal"); return Math.round(base * (l === "short" ? 0.5 : l === "long" ? 2 : 1)) }
    function aiTemp(base) { var c = root.setting("ai.creativity", "balanced"); return Math.max(0.1, Math.min(1.2, base + (c === "precise" ? -0.3 : c === "creative" ? 0.3 : 0))) }
    function aiStyle() { var s = root.setting("ai.style", "plain"); return s === "friendly" ? " Be warm and friendly." : s === "concise" ? " Be very concise: one or two short sentences." : "" }
    function aiLang() { var l = root.setting("ai.language", "auto"); return l === "auto" ? "" : " Write the story in " + l + "." }
    function writePage(prompt) {
        job = "page"; live = ""; err = ""; opts = []
        var conv = [{ role: "system", content: "You are a gentle storyteller for young children. Use simple words and short sentences. Write plain prose only: no title, no list, no questions to the reader. Hero: " + story.hero + ". Setting: " + story.place + ". Mood: " + story.mood + "." + aiStyle() + aiLang() }]
        if (story.pages.length) conv.push({ role: "assistant", content: story.pages.slice(-2).join("\n\n") })
        conv.push({ role: "user", content: prompt })
        llm.ask(conv, aiTokens(150), aiTemp(0.8))
    }
    function pick(i) {
        if (busy) return
        var last = story.pages.length >= maxPages - 1
        var p = "Continue the story, about 60 words: " + opts[i] + "." + (last ? " This is the final part: bring the story to a warm, happy ending and finish with the words The end." : " End at an exciting or curious moment.")
        pageIdx = story.pages.length
        writePage(p)
        pendingDone = last
    }
    property bool pendingDone: false
    function askOptions() {
        job = "opts"; live = ""
        llm.ask([{ role: "system", content: "You suggest story ideas for children." + aiLang() },
                 { role: "user", content: "Story so far: " + story.pages[story.pages.length - 1] + "\n\nGive two different, short ideas for what could happen next, each under 8 words, on two lines numbered 1. and 2. Nothing else." }], 50, 0.9)
    }
    Connections { target: llm
        function onToken(t) { if (st.job) st.live += t }
        function onFinished(t) {
            if (st.job === "page") {
                var txt = S.tidy(t)
                var s = JSON.parse(JSON.stringify(st.story)); s.pages.push(txt || "The night was quiet and still.")
                if (st.pendingDone || s.pages.length >= st.maxPages) { s.done = true; st.pendingDone = false }
                st.story = s; st.pageIdx = s.pages.length - 1; st.live = ""; st.persist()
                if (s.done) st.job = ""; else st.askOptions()
            } else if (st.job === "opts") { st.opts = S.parseOptions(t); st.job = ""; st.live = "" }
        }
        function onFailed(e) { if (!st.job) return; var j = st.job; st.job = ""; st.live = ""; st.pendingDone = false; if (st.pageIdx >= st.story.pages.length) st.pageIdx = Math.max(0, st.story.pages.length - 1)
            if (j === "opts" || st.story.pages.length) st.opts = S.parseOptions(""); if (j !== "opts") st.err = root.t("The storyteller lost the thread (%1). Try again.", e) } }
    Component.onCompleted: { try { saved = JSON.parse(sys.readData("storytime") || "[]") } catch (e) { saved = [] } llm.warm() }

    AppHeader { id: hd; title: root.t("Story Time"); note: st.view === "read" ? (st.busy ? (llm.status === "loading" ? root.t("WAKING UP…") : root.t("WRITING…")) : root.t("PAGE %1 / %2", st.pageIdx + 1, Math.max(1, st.story.pages.length))) : root.t("BEDTIME STORIES") }

    // ── menu ──
    Flickable { visible: st.view === "menu"; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; width: 858; clip: true
        contentHeight: mcol.height + 20; boundsBehavior: Flickable.StopAtBounds; flickDeceleration: 100000
        Column { id: mcol; width: 858; spacing: 14
            Repeater { model: [[root.t("WHO IS IT ABOUT?"), st.heroes, "hi"], [root.t("WHERE DOES IT HAPPEN?"), st.places, "pi"], [root.t("WHAT MOOD?"), st.moods, "mi"]]
                Column { width: 858; spacing: 10
                    readonly property var cfg: modelData
                    Caps { text: parent.cfg[0]; color: "#666"; font.pixelSize: root.fs(18) }
                    Flow { width: 858; spacing: 10
                        Repeater { model: parent.parent.cfg[1]
                            Rectangle { readonly property string key: parent.parent.cfg[2]
                                readonly property bool on: key === "hi" ? st.hi === index : key === "pi" ? st.pi === index : st.mi === index
                                width: lb.implicitWidth + 40; height: 72; radius: 36; border.width: 3; color: on ? "black" : "white"
                                Text { id: lb; anchors.centerIn: parent; text: root.t(modelData); font.family: root.sans; font.pixelSize: root.fs(27); color: parent.on ? "white" : "black" }
                                MouseArea { anchors.fill: parent; onClicked: { if (parent.key === "hi") st.hi = index; else if (parent.key === "pi") st.pi = index; else st.mi = index } } } } } } }
            Btn { width: 858; height: 110; filled: true; size: 38; label: root.t("Tell me a story"); onClicked: st.startStory() }
            Caps { visible: st.saved.length > 0; text: root.t("SAVED STORIES"); color: "#666"; font.pixelSize: root.fs(18) }
            Repeater { model: st.saved
                Rectangle { width: 858; height: 90; radius: 14; border.width: 3
                    Text { x: 24; anchors.verticalCenter: parent.verticalCenter; width: 700; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(36); text: modelData.title }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(18); color: modelData.done ? root.green : root.amber; text: modelData.done ? root.t("THE END") : root.t("%1 PAGES", modelData.pages.length) }
                    MouseArea { anchors.fill: parent; onClicked: { st.story = modelData; st.pendingDone = false; st.pageIdx = 0; st.opts = []; st.err = ""; st.view = "read"; if (!modelData.done) st.askOptions() } } } }
            Serif { visible: st.saved.length === 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#666"; text: root.t("Stories you read are saved here. The AI writes slowly, so each page takes a little while.") } } }

    // ── read ──
    Item { visible: st.view === "read"; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; width: 858
        Serif { id: ttl; width: 858; font.pixelSize: root.fs(50); font.weight: Font.DemiBold; wrapMode: Text.WordWrap; text: st.story.title }
        Rectangle { id: rl; anchors.top: ttl.bottom; anchors.topMargin: 8; width: 858; height: 3 }
        Serif { id: body; anchors.top: rl.bottom; anchors.topMargin: 24; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(42); lineHeight: 1.2
                color: st.job === "page" && st.pageIdx >= st.story.pages.length ? "#555" : "black"
                text: st.job === "page" && st.pageIdx >= st.story.pages.length ? root.t("Once upon a time…") : (st.story.pages[st.pageIdx] || "") }
        Caps { visible: st.busy; anchors.top: body.bottom; anchors.topMargin: 14; color: root.blue; text: st.job === "opts" ? root.t("THINKING OF WHAT COMES NEXT…") : st.live ? root.t("WRITING…") : root.t("THINKING…") }
        Serif { visible: st.err !== ""; anchors.top: body.bottom; anchors.topMargin: 14; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: root.accent; text: st.err }
        Column { anchors.bottom: parent.bottom; spacing: 14; width: 858
            Caps { visible: !st.busy && st.pageIdx === st.story.pages.length - 1 && !st.story.done && st.opts.length > 0; text: root.t("WHAT HAPPENS NEXT?"); color: "#666"; font.pixelSize: root.fs(18) }
            Repeater { model: !st.busy && st.pageIdx === st.story.pages.length - 1 && !st.story.done ? st.opts : []
                Rectangle { width: 858; height: 100; radius: 14; border.width: 3; color: "#fbe8bf"
                    Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; text: modelData }
                    MouseArea { anchors.fill: parent; onClicked: st.pick(index) } } }
            Rectangle { visible: st.story.done && st.pageIdx === st.story.pages.length - 1 && !st.busy; width: 858; height: 70; radius: 14; color: "#d6eedc"; border.width: 3
                Caps { anchors.centerIn: parent; text: root.t("THE END · SAVED") } }
            Row { spacing: 14
                Btn { width: 274; label: root.t("‹ Prev"); dim: st.pageIdx === 0; onClicked: if (st.pageIdx > 0) st.pageIdx-- }
                Btn { width: 274; label: root.t("Next ›"); dim: st.pageIdx >= st.story.pages.length - 1; onClicked: if (st.pageIdx < st.story.pages.length - 1) st.pageIdx++ }
                Btn { width: 274; label: st.busy ? root.t("Stop") : st.err && st.story.pages.length === 0 ? root.t("Retry") : root.t("Menu"); filled: st.busy
                      onClicked: { if (st.busy) { var j = st.job; st.job = ""; llm.stop(); st.live = ""; st.pendingDone = false; if (st.pageIdx >= st.story.pages.length) st.pageIdx = Math.max(0, st.story.pages.length - 1); if (j === "opts" || st.story.pages.length) st.opts = S.parseOptions(""); else st.view = "menu" }
                                   else if (st.err && st.story.pages.length === 0) st.startStory(); else st.view = "menu" } } } }
    }
    Timer { interval: 500; running: String(root.page).indexOf("#demo") >= 0; onTriggered: st.startStory() }   // README screenshots
}
