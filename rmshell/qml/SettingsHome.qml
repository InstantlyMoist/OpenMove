import QtQuick
// Settings › Home screen
Column {
    width: 858; spacing: 26
    SetChoice { label: "TOP PANEL"; path: "home.top"; dflt: "headlines"
                options: [["headlines", "Headlines"], ["forecast", "Forecast"], ["models", "AI models"]] }
    SetChoice { label: "BOTTOM PANEL"; path: "home.bottom"; dflt: "today"
                options: [["today", "Today"]].concat(root.setting("nl112", false) ? [["nearby112", "112 Nearby"]] : []) }
}
