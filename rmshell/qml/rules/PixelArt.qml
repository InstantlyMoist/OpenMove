import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>How to use.</b> Pixel Art is a small drawing pad. The picture is a 32 by 32 grid of square pixels, and you build images by colouring them one at a time, like a mosaic or cross-stitch pattern."),
        "",
        root.t("<b>Drawing.</b>"),
        root.t("• <b>Pen.</b> Tap a square to colour it, or drag your finger to paint a stroke."),
        root.t("• <b>Fill.</b> Tap a square to flood a whole connected area of the same colour with the chosen colour. Handy for backgrounds."),
        root.t("• <b>Erase.</b> Tap or drag to clear squares back to blank."),
        root.t("• <b>Colours.</b> Tap a swatch to choose it. The palette has black, three greys, white, four bold colours (red, amber, green, blue) and four pale tints. The tick marks the current colour."),
        "",
        root.t("<b>Mirror.</b> The Mirror button cycles through three modes. Off: normal drawing. L-R: everything you draw is copied across a red centre line, so faces, hearts and butterflies come out symmetrical. 4-way: your strokes are copied into all four quarters. Mirror works with the pen and erase."),
        "",
        root.t("<b>Undo and Clear.</b> Undo takes back your last stroke or fill (one step only). Clear wipes the whole picture, and you can Undo that too."),
        "",
        root.t("<b>Slots.</b> There are six separate canvases, Slot 1 to Slot 6. Tap a slot to switch to it. Slots that contain a picture have darker labels. Everything saves automatically after each stroke and is still there next time you open the app."),
        "",
        root.t("<b>Tips.</b> Draw an outline first, then fill. Use a light tint under a bold colour for shading. Start with mirror on for a quick symmetrical sprite.")
    ].join("\n")
}
