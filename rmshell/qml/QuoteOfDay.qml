import QtQuick
import "QuotesData.js" as QD
import "QuoteImport.js" as QI
// The quote of the day for the home screen ({t, a, b}), from the built-in bank and/or your own quotes (Settings > Home screen).
// Reads the saved quotes again after an import from the phone page or a change in the Quotes app.
Item {
    id: qd
    visible: false
    property int rev: 0
    readonly property var q: { var t = root.now, r = rev; return QI.pick(QD.QUOTES, QI.load(sys.readData("quotes_user")), root.setting("home.quoteSource", "both"), root.now) }
    Connections { target: web; function onDataChanged(n) { if (n === "quotes_user") qd.rev++ } }
}
