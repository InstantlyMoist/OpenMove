import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Build all four suits up from Ace to King on the four foundation piles."),
        "",
        root.t("<b>Setup (Klondike).</b> Seven tableau columns contain 1, 2, 3, ... up to 7 cards. Only the top card of each column is face up. The 24 remaining cards form the face-down stock."),
        "",
        root.t("<b>Moves.</b>"),
        root.t("• On the tableau, build downward in alternating colours: a red 6 may go on a black 7."),
        root.t("• Move a card, or a whole face-up run, onto a column whose top card is one rank higher and the opposite colour."),
        root.t("• When a face-down card is exposed it is turned face up."),
        root.t("• An empty column can normally take only a King (with its run). In this app you can switch the rule so any card or run may fill an empty column."),
        root.t("• Foundations start with the Ace of their suit and go up in suit: A, 2, 3 ... K."),
        root.t("• Tap the stock to turn one card to the waste pile. The top waste card can be played. When the stock is empty, tapping it turns the waste back into a new stock (unlimited redeals)."),
        "",
        root.t("<b>Winning.</b> All 52 cards on the foundations. The header shows your move count."),
        "",
        root.t("<b>How to play here.</b> Tap a face-up card to select it (it and everything on top of it lifts), then tap the destination column or foundation. Tap the selected card again to send it to its foundation if it fits. Tap the waste card to select it. Tap a foundation card to pull it back down. Illegal moves show a short red hint. Buttons: \"New deal\", \"Rule: any/Kings\" (what may go in an empty column), \"Undo\" (up to 60 moves) and \"Auto home\" (send every card that fits to the foundations). The game is saved automatically."),
        "",
        root.t("<b>Tips.</b> Free face-down cards first. Do not rush Aces and 2s home if you need them as lower cards. Avoid emptying a column if you have no King to place.")
    ].join("\n")
}
