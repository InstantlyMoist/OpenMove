import QtQuick
// Settings › Language: one button per language file (qml/i18n/<code>.json, or <RMSHELL_HOME>/i18n for your
// own), so a new language shows up here by itself. Stored as "language" in config.json.
Column {
    id: sl
    width: 858; spacing: 22
    Caps { text: root.t("LANGUAGE"); color: "#777"; font.pixelSize: root.fs(18) }
    Flow {
        width: 858; spacing: 14
        Repeater {
            model: i18n.languages
            Btn { width: 422; height: 96; size: 30; label: modelData.name; filled: i18n.lang === modelData.code
                  onClicked: { root.touch(); root.setSetting("language", modelData.code) } }
        }
    }
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
            text: root.t("Changes the launcher and the apps. Things that come from elsewhere stay as they are: news, Wikipedia, books, and the word lists and questions in some games.") }
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(22); color: "#777"
            text: root.t("Add a language: copy en.json from the OpenMove languages folder, translate the right-hand side and save it under the language code, for example it.json for Italian, in %1. It shows up here after a restart.", i18n.userDir) }
}
