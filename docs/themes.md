# Themes

A theme changes the home screen and the Apps page. Every other app keeps its own look.
Pick one in **Themes** (in the Apps list, or Settings › Home screen › Theme). The choice is stored as
`"theme"` in `config.json`. If a theme's page fails to load, the standard look is shown instead,
so a broken theme can't lock you out.

## Files

```
rmshell/qml/Themes.js                 the list: id, name, one-line blurb, which pages the theme replaces
rmshell/qml/themes/<id>/Home.qml      the home screen
rmshell/qml/themes/<id>/Apps.qml      the Apps page
rmshell/qml/themes/<id>/preview.png   477 × 848 picture for the picker
rmshell/qml/themes/<id>/fonts/…       optional fonts (OFL or Apache licence, licence file next to them)
rmshell/qml/themes/<id>/…             optional pictures (SVG or PNG)
```

To make a theme, copy a theme folder, give it a new id, and add a line to `Themes.js`.

## The page

A theme page gets the whole screen, 954 × 1696, with no margins. The root item should be
`Item { anchors.fill: parent }`. Paths to its own files are relative: `source: "cat.svg"`,
`FontLoader { id: pix; source: "fonts/Pixel.ttf" }` then `font.family: pix.name`.
Shared files are one level up twice: `import "../../QuotesData.js" as QD`.

E-ink rules:
- No animations, transitions or scrolling. Use pages with Prev/Next buttons instead.
- Touch targets at least 64 px.
- Nothing should redraw more often than once a minute (`root.now` ticks every minute).
- The panel shows a few strong colours well; keep large areas flat.

## What a theme can use

| | |
|---|---|
| `root.now` | the current time (updates each minute) |
| `root.clock(d)`, `root.fullDate(d)`, `root.longDate(d)`, `root.caps(t)` | time and date in the user's format |
| `live.weather` | `{ temp, text, high, low, sunrise, sunset }` (temp is undefined until it arrives) |
| `root.temp(c)`, `root.hm(hhmm)` | temperature and time in the user's units |
| `root.wxData.daily` | 7 days: `{ date, high, low, text, rain }` |
| `root.newsData` | headlines: `{ title, feed, summary, link, when }`; `sys.newsUpdated` |
| `root.openReader(title, feed, summary, link)` | open a headline |
| `root.homeApps` | the nine favourite apps: `{ label, page }` |
| `root.go(page)` | open a page: `"apps"`, `"home"`, `"notes"`, `"app:Chess"`… ; page `"sleep"` needs `root.goSleep()` |
| `root.appTabs`, `root.appsTab` | the Apps list: `[tabName, [[sectionName, [[label, page], …]], …]]`; selected tab (writable) |
| `root.appHidden(page)` | true if the user hid that app |
| `sys.battery`, `sys.charging`, `sys.network`, `sys.marker` | battery %, charging, `"Wi-Fi 1 …"` when online, Marker % (−1 = unknown) |
| `browser.portal`, `root.openBrowser("portal")` | the Wi-Fi needs a login page; open it. Show this when true. |
| `sys.light` | front light 0–100, writable |
| `root.nextHoliday(root.now)` | `[date, name, "in N days"]` or null |
| `sys.recentDocuments(n)`, `sys.openDocument(id)`, `sys.openNotebooks()` | recent notebooks |
| `root.accent`, `root.green`, `root.blue`, `root.amber`, `root.serif`, `root.sans` | the standard colours and fonts |
| `root.touch()` | call on a tap you handle yourself |
| `root.homeTop`, `root.homeBottom` | the panels picked in Settings › Home screen: `"headlines"`, `"forecast"`, `"notebooks"`, `"today"`, `"none"`… |
| `QuoteOfDay { id: q }` (with `import "../.."`) | `q.q` is the quote of the day `{ t, a, b }`, from the user's choice of quotes; updates after an import |

A home screen should show the time, the date, the battery, the Wi-Fi login notice when
`browser.portal` is true, the nine favourites and a way to the Apps page. It should follow `root.homeTop` and `root.homeBottom`
where it has room (`themes/shared/Panels.qml` draws them in a theme's colours). An Apps page should
reach every app in `root.appTabs` that isn't hidden, and a way back home. Swiping down for Quick
settings works on every page.

## Screenshots

`RMSHELL_THEME=<id> scripts/shoot-all.sh <folder> home apps#0` renders a theme offscreen on the
tablet without changing anything there.
