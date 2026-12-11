import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> A plain, fast web reader made for e-ink. Pages are turned into text blocks and shown one page at a time. It can't run JavaScript, so sites that need it show little or nothing. Needs Wi-Fi."),
        "",
        root.t("<b>Going somewhere.</b>"),
        root.t("• Tap the address bar. Type a web address to open it, or any words to search (DuckDuckGo, or Wikipedia in Settings)."),
        root.t("• Tap a link to open it. Press and hold a link to see its address, then <b>Open</b> it or <b>Copy to address bar</b>."),
        root.t("• <b>Back</b>, <b>Fwd</b> and <b>Reload</b> work as in any browser. Reload turns into <b>Stop</b> while a page loads."),
        "",
        root.t("<b>Reading.</b>"),
        root.t("• <b>Next ›</b> and <b>‹ Prev</b>, or a swipe left or right, turn the page. The number shows where you are."),
        root.t("• <b>A−</b> and <b>A+</b> change the text size, and it is remembered."),
        root.t("• <b>Reader</b> keeps only the article and drops menus, footers and cookie banners. Switch it off to see the whole page."),
        root.t("• <b>Mark</b> saves the page as a bookmark. <b>Menu</b> has Bookmarks, History and Settings."),
        "",
        root.t("<b>The small web.</b> The browser also opens <b>gopher://</b> and <b>gemini://</b> addresses: Gopher and Gemini are text-only corners of the internet, with no ads or scripts, so they read well on e-ink. The start page has a few places to begin. Search boxes on these sites ask for your words on their own page. Gemini sites use their own certificates: the browser remembers each site's certificate on your first visit and warns if it ever changes."),
        "",
        root.t("<b>Forms.</b> Tap a box to type in it, tap a tick box to switch it, tap a choice list to pick. The big black button sends the form. Passwords show as dots (Show reveals them)."),
        "",
        root.t("<b>Wi-Fi logins.</b> Hotel, train and café Wi-Fi often shows a page to accept terms or enter a code. When the tablet notices this, the home screen and quick settings say <b>Wi-Fi needs a login</b>. Tap it, or use <b>Menu › Log in to Wi-Fi</b>, fill in the page and send it. It says <b>Connected to the internet</b> when it worked. Pages that need JavaScript can't be used."),
        "",
        root.t("<b>Privacy.</b> Nothing about you is sent besides the page request. Cookies are kept only until the app is closed. Images are off by default (Settings).")
    ].join("\n")
}
