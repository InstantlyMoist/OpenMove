import QtQuick
// Settings > Offline AI. Keys under "ai.": model, length, creativity, style, language.
// Defaults (fast, normal, balanced, plain, auto) give each app its original behaviour.
Column {
    id: sa
    width: 858; spacing: 24
    property int rev: 0     // bumps to refresh the model buttons after llm.model changes
    Rectangle { visible: !llm.available; width: 858; height: noteTxt.height + 36; radius: 12; border.width: 3; color: "#fbe8bf"
        Serif { id: noteTxt; x: 18; y: 18; width: 822; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26)
                text: root.t("The offline AI is not installed on this tablet. On your computer, run scripts/build-llama.sh and then scripts/fetch-models.sh (see docs/ai.md), then restart the launcher. These settings apply once it is installed.") } }
    SetChoice { visible: llm.hasSmart; label: root.t("DEFAULT MODEL"); path: "ai.model"; dflt: "fast"
                options: [["fast", root.t("Fast (0.5B)")], ["smart", root.t("Smart (1.5B)")]].concat(llm.hasBest ? [["best", root.t("Best (Gemma)")]] : [])
                note: root.t("Fast answers at about 10 words a second. Smart is more accurate but about 3 words a second and takes ~10 s to load.") +
                      (llm.hasBest ? " " + root.t("Best (Gemma 4 E2B) gets the most right, at about 2 words a second.") : "")
                onPicked: function (v) { llm.model = v } }
    SetChoice { label: root.t("ANSWER LENGTH"); path: "ai.length"; dflt: "normal"
                options: [["short", root.t("Short")], ["normal", root.t("Normal")], ["long", root.t("Long")]]
                note: root.t("Short is about half the usual reply length, long about double. Longer replies take longer to write.") }
    SetChoice { label: root.t("CREATIVITY"); path: "ai.creativity"; dflt: "balanced"
                options: [["precise", root.t("Precise")], ["balanced", root.t("Balanced")], ["creative", root.t("Creative")]]
                note: root.t("Precise sticks to the facts and repeats itself more. Creative is more surprising and more often wrong.") }
    SetChoice { label: root.t("ANSWER STYLE"); path: "ai.style"; dflt: "plain"
                options: [["plain", root.t("Plain")], ["friendly", root.t("Friendly")], ["concise", root.t("Very concise")]] }
    SetChoice { label: root.t("ANSWER LANGUAGE"); path: "ai.language"; dflt: "auto"
                options: [["auto", root.t("Auto")], ["English", root.t("English")], ["Dutch", root.t("Dutch")], ["German", root.t("German")], ["French", root.t("French")], ["Spanish", root.t("Spanish")]]
                note: root.t("Auto answers in the language of the question. Used by Chat, Ask Wiki, Story Time and Adventure. A small model writes best in English.") }
}
