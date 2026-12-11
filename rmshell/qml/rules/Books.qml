import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A library of public-domain books from Project Gutenberg, stored on the tablet so you can read them offline."),
        "",
        root.t("<b>Find a book.</b> Tap Find a book, type a title or an author on the keyboard and press Enter. Popular shows the most-downloaded English books."),
        "",
        root.t("<b>Download.</b> Tap a result to save its plain-text edition. Books you already have show IN LIBRARY and open where you left off."),
        "",
        root.t("<b>Reading.</b> Each page holds about 1,200 characters. Use Prev and Next, or the 10 buttons to skip ten pages. Your place is saved automatically."),
        "",
        root.t("<b>Library.</b> Downloaded books stay listed with their page. Use Remove in the reader to delete a book from the tablet."),
        "",
        root.t("<b>Tips.</b> Long books have hundreds of pages, so use the 10 buttons to move quickly. The last results list is kept, so it still shows offline.")
    ].join("\n")
}
