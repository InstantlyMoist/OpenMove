import QtQuick
Item {
    id: ch
    property var msgs: []                     // [{role, content}]
    property string live: ""                  // reply being streamed
    property string err: ""
    property bool typing: true
    readonly property string sysPrompt: "You are a helpful assistant running offline on a small e-paper tablet. Answer briefly and plainly, in the language of the question. Today is " + root.fmtDate(new Date(), "dddd d MMMM yyyy") + "." + aiStyle() + aiLang()
    // Offline AI settings (Settings > Offline AI); defaults give the original behaviour
    function aiTokens(base) { var l = root.setting("ai.length", "normal"); return Math.round(base * (l === "short" ? 0.5 : l === "long" ? 2 : 1)) }
    function aiTemp(base) { var c = root.setting("ai.creativity", "balanced"); return Math.max(0.1, Math.min(1.2, base + (c === "precise" ? -0.3 : c === "creative" ? 0.3 : 0))) }
    function aiStyle() { var s = root.setting("ai.style", "plain"); return s === "friendly" ? " Be warm and friendly." : s === "concise" ? " Be very concise: one or two short sentences." : "" }
    function aiLang() { var l = root.setting("ai.language", "auto"); return l === "auto" ? "" : " Always answer in " + l + "." }
    // starters are shown and sent as the user's own message, in the chosen language
    // t: "Tell me a fun fact"
    // t: "Write a short poem about rain"
    // t: "Give me a dinner idea"
    // t: "Translate to Dutch: good morning, how are you?"
    // t: "Explain black holes simply"
    // t: "A riddle, please"
    // t: "The AI engine stopped while starting"
    // t: "AI model not installed"
    // t: "The AI engine couldn't start: %1"
    readonly property var starters: ["Tell me a fun fact", "Write a short poem about rain", "Give me a dinner idea", "Translate to Dutch: good morning, how are you?", "Explain black holes simply", "A riddle, please"]
    function save() { sys.writeData("chat", JSON.stringify(msgs.slice(-30))) }
    function send(text) {
        text = text.trim(); if (!text || llm.status === "thinking") return
        msgs = msgs.concat([{ role: "user", content: text }]); kb.text = ""; kb.shift = true; err = ""; live = ""; typing = false
        var conv = [{ role: "system", content: sysPrompt }].concat(msgs.slice(-8))
        llm.ask(conv, aiTokens(350), aiTemp(0.5)); save(); scrollDown.restart()
    }
    Connections { target: llm
        function onToken(t) { ch.live += t; if (ch.live.length % 40 < t.length) scrollDown.restart() }
        function onFinished(t) { if (t) { ch.msgs = ch.msgs.concat([{ role: "assistant", content: t }]); ch.save() } ch.live = ""; scrollDown.restart() }
        function onFailed(e) { ch.err = e; ch.live = "" } }
    Timer { id: scrollDown; interval: 250; onTriggered: flick.contentY = Math.max(0, flick.contentHeight - flick.height) }
    Component.onCompleted: { try { msgs = JSON.parse(sys.readData("chat") || "[]") } catch (e) {} llm.warm(); scrollDown.start()
                             var q = root.page.split("#")[1]; if (q) { msgs = []; send(decodeURIComponent(q)) } }
    AppHeader { id: hd; title: root.t("Chat")
        note: llm.status === "loading" ? (llm.model !== "fast" ? root.t("LOADING BIG MODEL…") : root.t("WAKING UP…")) : llm.status === "thinking" ? (ch.live ? root.t("WRITING…") : root.t("READING…")) : llm.status === "missing" ? root.t("MODEL MISSING")
              : (llm.speed > 0 ? root.t("OFFLINE AI · %1 TOK/S", llm.speed.toFixed(1)) : root.t("OFFLINE AI")) }
    Flickable {
        id: flick; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.bottom: bottomBox.top; anchors.bottomMargin: 14; width: 858
        contentHeight: Math.max(col.height, height); clip: true; boundsBehavior: Flickable.StopAtBounds; flickDeceleration: 100000; maximumFlickVelocity: 4000
        MouseArea { width: 858; height: Math.max(col.height, flick.height); onClicked: ch.typing = false }
        Column {
            id: col; width: 858; spacing: 18
            Column { visible: ch.msgs.length === 0 && !ch.live; width: 858; spacing: 14
                Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); text: root.t("Ask me anything.") }
                Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#777"
                        text: root.t("A small language model (%1) running entirely on this tablet — no internet needed. It answers plainly, but it does make things up, so double-check anything that matters.", llm.model === "best" ? "Gemma 4 E2B" : "Qwen 2.5 " + (llm.model === "smart" ? "1.5B" : "0.5B")) }
                Flow { width: 858; spacing: 12
                    Repeater { model: ch.starters
                        Rectangle { width: st.implicitWidth + 40; height: 72; radius: 36; border.width: 3; color: "white"
                            Text { id: st; anchors.centerIn: parent; text: root.t(modelData); font.family: root.sans; font.pixelSize: root.fs(26) }
                            MouseArea { anchors.fill: parent; onClicked: ch.send(root.t(modelData)) } } } } }
            Repeater { model: ch.msgs
                Item { width: 858; height: bubble.height
                    readonly property bool mine: modelData.role === "user"
                    Rectangle { id: bubble; anchors.right: parent.mine ? parent.right : undefined
                        width: Math.min(760, txt.implicitWidth + 44); height: txt.height + 32; radius: 22
                        color: parent.mine ? "black" : "#f0f0f0"
                        Text { id: txt; x: 22; y: 16; width: Math.min(716, implicitWidth); text: modelData.content; wrapMode: Text.Wrap
                               font.family: parent.parent.mine ? root.sans : root.serif; font.pixelSize: root.fs(parent.parent.mine ? 30 : 34); lineHeight: 1.1
                               color: parent.parent.mine ? "white" : "black" } } } }
            Item { id: liveItem
                visible: ch.live !== "" || llm.status === "thinking" || (llm.status === "loading" && ch.msgs.length > 0 && ch.msgs[ch.msgs.length - 1].role === "user")
                width: 858; height: visible ? liveBubble.height : 0
                Rectangle { id: liveBubble; width: Math.min(760, liveTxt.implicitWidth + 44); height: liveTxt.height + 32; radius: 22
                    color: "#f0f0f0"; border.width: 3; border.color: root.blue
                    Text { id: liveTxt; x: 22; y: 16; width: Math.min(716, implicitWidth); text: ch.live || "…"; wrapMode: Text.Wrap
                           font.family: root.serif; font.pixelSize: root.fs(34); lineHeight: 1.1; color: "black" } } }
            Serif { visible: ch.err !== ""; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: root.accent; text: root.t(ch.err) }
        }
    }
    Column {
        id: bottomBox; anchors.bottom: parent.bottom; spacing: 12; width: 858
        Rectangle { width: 858; height: Math.max(90, inp.height + 30); radius: 16; border.width: 3; border.color: ch.typing ? "black" : "#bbb"
            Text { id: inp; x: 20; y: 15; width: 818; wrapMode: Text.Wrap; font.family: root.sans; font.pixelSize: root.fs(32); maximumLineCount: 4
                   text: kb.text.length ? (kb.text.length > 150 ? "…" + kb.text.slice(-150) : kb.text) + (ch.typing ? "▏" : "") : (ch.typing ? root.t("Type a message…") : root.t("Tap here to type")); color: kb.text.length ? "black" : "#666" }
            MouseArea { anchors.fill: parent; onClicked: ch.typing = true } }
        Keyboard { id: kb; visible: ch.typing; onEnter: ch.send(kb.text); onHide: ch.typing = false }
        Row { visible: !ch.typing; spacing: 18
            Btn { width: 274; label: llm.status === "thinking" ? root.t("Stop") : root.t("Type"); filled: llm.status === "thinking"; onClicked: { if (llm.status === "thinking") { llm.stop(); if (ch.live) { ch.msgs = ch.msgs.concat([{ role: "assistant", content: ch.live }]); ch.save() } ch.live = "" } else ch.typing = true } }
            Btn { width: 274; label: root.t("Again"); dim: !ch.msgs.length || llm.status === "thinking"
                  onClicked: { var m = ch.msgs.slice(); while (m.length && m[m.length - 1].role === "assistant") m.pop(); if (!m.length) return; var q = m.pop().content; ch.msgs = m; ch.send(q) } }
            Btn { width: 274; label: root.t("New chat"); onClicked: { llm.stop(); ch.msgs = []; ch.live = ""; ch.err = ""; ch.save(); ch.typing = true } } }
        Row { visible: !ch.typing && llm.hasSmart; spacing: 18
            Repeater { model: [["fast", llm.hasBest ? root.t("Fast") : root.t("Fast · 0.5B")], ["smart", llm.hasBest ? root.t("Smart") : root.t("Smart · 1.5B")]].concat(llm.hasBest ? [["best", root.t("Best")]] : [])
                Btn { width: llm.hasBest ? 274 : 420; height: 80; size: 26; label: modelData[1]; filled: llm.model === modelData[0]
                      onClicked: { llm.model = modelData[0]; llm.warm() } } } }
        Caps { visible: !ch.typing && llm.hasSmart; color: "#666"; font.pixelSize: root.fs(18)
               text: llm.model === "best" ? root.t("GEMMA 4 E2B · MOST ACCURATE, ~2 WORDS/S · TAKES ~30 S TO LOAD")
                     : llm.model === "smart" ? root.t("QWEN 1.5B · SMARTER, ~3 WORDS/S · TAKES ~10 S TO LOAD") : root.t("QWEN 0.5B · QUICK, ~10 WORDS/S · MAKES MORE MISTAKES") }
    }
}
