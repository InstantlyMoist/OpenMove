# Configuration

Most of this is set from the Settings app on the tablet (All apps → Apps → Calm → Settings).
Settings are stored in `/home/root/rmshell/config.json`. You can also edit the file directly
and restart the launcher (`systemctl restart rmshell`).

```json
{
  "location": { "name": "London", "lat": 51.51, "lon": -0.13 },
  "timezone": "Europe/London",
  "home": { "top": "headlines", "bottom": "today" },
  "holidays": "uk",
  "currency": "gbp",
  "nl112": false
}
```

| Key | Values | Used by |
|---|---|---|
| `location` | name + latitude/longitude (2 decimals is plenty) | weather, rain radar, Night Sky, Air Quality, Earth Live, World Clock |
| `weather.places` | up to 5 extra places, `[{ "name": "Paris", "lat": 48.86, "lon": 2.35 }, ...]` | switch buttons on the Weather page (Settings › Location & region › Weather places). Home stays the first place. |
| `timezone` | IANA name, e.g. `Europe/Berlin` | the clock. Takes effect after a launcher restart. |
| `theme` | `newspaper`, `desktop95`, `millennium`, `pocket`, `sakura`, `whiskers`, `terminal`, `onebit`, `bauhaus`, `fieldnotes`, `tiles` | look of the home screen and Apps page (docs/themes.md) |
| `language` | `en`, `nl`, `de`, `fr`, `es`, or the code of your own language file | language of the launcher and apps (Settings › Language, see [languages.md](languages.md)) |
| `fonts.size` | `0.85`, `0.92`, `1`, `1.08`, `1.15` | text size (Fonts › Text size); scales text up to 72 px |
| `fonts.serif`, `fonts.sans` | a font family name, or `""` for the built-in EB Garamond / Noto Sans | the launcher's text font and its label/button font (Settings › Fonts, see below) |
| `home.top` | `headlines`, `forecast`, `models`, `notebooks` | upper home panel |
| `home.bottom` | `today`, `notebooks`, `nearby112` | lower (black) home panel |
| `holidays` | `none`, `uk`, `us`, `nl`, `de`, `fr`, `be`, `ca`, `au`, `ie`, `es`, `it`, `at`, `ch` | Calendar, the Today panel |
| `currency` | `eur`, `usd`, `gbp`, ... | Markets |
| `nl112` | `true` / `false` | shows the Netherlands-only 112 Nearby app and panel |

Searching for your city in Settings fills in `location` and `timezone` for you. The
geocoder is Open-Meteo's, and only the name you type is sent.

## All settings

Everything below can be changed in Settings on the tablet, so you rarely need to edit the file.
Swipe down from the top-right corner on any page for quick settings (light, Wi-Fi, auto-sleep,
cover sleep, fast CPU, clean screen, sleep now).

| Section | Keys | Defaults |
|---|---|---|
| `power` | `autoSleep` (minutes, 0 = never), `coverSleep`, `coverWake`, `awakeCharging` (no auto-sleep while charging with the cover open) | 15, true, true, false |
| `display` | `fastRefresh`: quickest e-ink waveform (Animation) during touch/key input, then one clean UI refresh of the whole panel 1 s after the last input. Experimental. `RMSHELL_FASTREFRESH=1` (or `0`) in the service environment overrides it | false |
| `home` | `top`, `bottom`, `headlineCount`, `favourites` (9 × `[label, page]`), `clockStyle` (big/compact), `showWeather`, `showSun`, `showDaylight`, `showBattery`, `showNetwork`, `showDayOfYear`, `showMoon`, `showLight`, `tileNumbers`, `todayHoliday`/`todayShopping`/`todayHabits`/`todayQuote`, `sleepScreen` (headlines/clock/quote/minimal/today/picture/pictures; `today` = date, weather, next holiday, top headlines, battery; `picture` = the picture named in `sleepPicture`, full screen in colour with a small time and battery label; `pictures` = a different picture from the pictures folder each time it sleeps; preview with `RMSHELL_PAGE=sleep#today`), `sleepCount`, `sleepPicture` (a file name in `/home/root/rmshell/pictures`; the newest picture if empty or gone) | today's look |
| `region` | `clock24`, `units` (metric/imperial), `weekStart` (1 Mon, 0 Sun, 6 Sat), `dateFormat` (dmy/mdy/ymd) | true, metric, 1, dmy |
| `apps` | `startPage` (page id), `hidden` (page ids) | home, none |
| `games` | `confirmNew`, `liveTimer`, `klondikeDraw` (1/3), `autoHome`, `chess.side` (white/black/random), `chess.theme` (green/brown/grey), `chess.hints`, `chess.thinkTime` (0.5/1/2), `sudoku.highlight`, `sudoku.mistakes`, `sudoku.pen`, `pen`, `hints` (Hint button), `sudoku.level` (easy/medium/hard) | off, on, 1, off, white, green, on, 1, on, off, on, on, on, medium |
| `input` | `layout` (qwerty/azerty/qwertz), `numberRow`, `keyHeight` (normal/large), `handwriting`, `hwLayout` (a Bluetooth/USB keyboard's layout, read at start) | qwerty, off, normal, off, same as layout |
| `bt` | `on`: Bluetooth radio on at start (Quick settings and Settings › Bluetooth set it) | off |
| `ai` | `model` (fast/smart), `length` (short/normal/long), `creativity` (precise/balanced/creative), `style` (plain/friendly/concise), `language` (auto or a language name) | fast, normal, balanced, plain, auto |
| `updates` | `check`: look for a new release once a week when Settings opens and show a notice (never installs by itself) | false |
| `privacy` | `telemetry`: reMarkable's crash reports and metrics (Memfault); false stops them while OpenMove runs | true |
| `web` | `enabled`: the phone page (below). Always off after a launcher restart, and switches itself off after 15 minutes without use | false |
| `browser` | `search` (duckduckgo/wikipedia), `images` (load up to 10 grey pictures per page), `reader` (article only), `fontSize` (22 to 46 px), `portalCheck`, `portalProbe` (see Browser below) | duckduckgo, false, true, 31, true, `http://connectivitycheck.gstatic.com/generate_204` |

News sources and the 112 radius are edited from Settings › News too (they live in `feeds.conf`
and `p2000.conf`).

## Browser

The Browser app (All apps → Know → Read & learn) is a text-first reader: it fetches a page, turns it into
headings, paragraphs, lists, tables, links and forms, and shows it one page at a time. There is no JavaScript.
It sends only the page request (a common browser User-Agent, no personal headers, no Referer); cookies are kept
in memory until the launcher stops. Bookmarks and the last 100 pages are saved in `data/browser.json`.

- `browser.search`: the engine for words typed in the address bar. `duckduckgo` uses DuckDuckGo's HTML page,
  `wikipedia` uses English Wikipedia's search.
- `browser.images`: off by default. On, the first 10 pictures of a page are downloaded, turned to grey and scaled to
  the page width (cached in `/tmp/rmbrowser`).
- `browser.reader`: keep only the article (`<article>`/`<main>`), without menus, footers and cookie banners. Pages
  with a login form keep the form either way.
- `browser.fontSize`: set with A- and A+.
- `browser.engine`: `text` (default) or `full`. Full page shows the real page, with JavaScript, as pictures from headless
  Chromium running on the tablet (`rmshell/cdp.cpp`, `chromium-run.sh`). Needs the Chromium rootfs in
  `/home/root/rmshell/chromium/` (built by `scripts/build-chromium-rootfs.sh`; the in-app installer downloads it from the
  release). Chromium starts on first use in its own systemd unit `openmove-chromium` (MemoryMax 900M), stops when the
  Browser closes or after 5 minutes idle. "Open full page" appears on text pages that need JavaScript.
- `browser.fullKeepProfile` (default `false`): keep Full page cookies and logins between sessions.
- Headphone audio (Music, Radio, Full page sound, Test sound) needs the audio rootfs in `/home/root/rmshell/audio/`
  (built by `scripts/build-audio-rootfs.sh`; the in-app installer in Settings › Bluetooth or Music downloads
  `openmove-audio-*.tar.gz` from the release). bluealsa runs in the systemd unit `openmove-audio` (MemoryMax 150M)
  while Bluetooth is on. Songs: MP3s in `/home/root/rmshell/music/`.

### Wi-Fi logins (captive portals)

Hotel, train and café Wi-Fi often hides the internet behind a page with terms or a code, which the stock OS can't show.
When the network changes (and once at start), at most once a minute, the launcher asks a plain-HTTP address
that should answer "204 No Content". An answer that is a redirect or a page means a login is needed; the home
screen, quick settings, Settings › Power & sleep and the Browser menu then offer "Log in to Wi-Fi", which opens the
login page in the Browser. The form is filled in and sent like any form (GET or POST, cookies kept, redirects followed),
then the check runs again and the Browser says "Connected to the internet". Login pages that are built with
JavaScript can't be used.

- `browser.portalCheck` (default `true`): set to `false` to stop the automatic check. This contacts Google's
  connectivity check (`connectivitycheck.gstatic.com`) and sends nothing but the request. The Browser menu's
  "Log in to Wi-Fi" still works.
- `browser.portalProbe`: another plain `http://` address, for example Firefox's
  `http://detectportal.firefox.com/canonical.html`. Anything that doesn't answer 204 is treated as online only if
  the page says "success" or points at `support.mozilla.org/kb/captive-portal`.

## Sleep

Press power, close the folio cover, or leave it alone for the auto-sleep time. The front light goes
off while it sleeps. It takes up to 30 seconds to really suspend: the e-paper power chip refuses to
sleep for about 30 s after each screen refresh, so the launcher waits for it and retries until the
kernel confirms. Open the cover or press power to wake.

## Home panels

- `headlines`: the top four stories from your news feeds. Tap one to read it.
- `forecast`: seven days of highs, lows and chance of rain.
- `models`: newly released AI models from Hugging Face and OpenRouter (edit sources in `ai.conf`).
- `today`: next public holiday, your shopping list, habits done today and a quote of the day.
- `notebooks`: your four most recent reMarkable notebooks and documents, with a thumbnail of the first page. Tap one to open it in the reMarkable app (the launcher sets xochitl's `LastOpen` before handing over the screen; if your OS version ignores that, the app opens where it usually does). Tap the heading to open the library.
- `nearby112`: Dutch emergency service alerts near home (see below).
- `none`: leave that part of the home screen empty.

## 112 Nearby (Netherlands only)

The P2000 collector runs as its own service and needs `/home/root/rmshell/p2000.conf`:

```
52.37 4.90 2000
municipality=Amsterdam
```

That's latitude, longitude and radius in metres. Alerts without coordinates are placed by looking up
the street, but only when the message names the `municipality`. Pager messages often shorten town
names; list those short forms on an `aliases=` line (comma separated), for example `aliases=adam`.
Then turn on *112 Nearby* in Settings.

## Phone page

Settings › Phone page starts a small web server so you can add things from a phone instead of
typing on e-ink. It shows an address like `http://192.168.1.20:8080` and a 6-digit PIN; open the
address on a phone on the same Wi-Fi and enter the PIN. A new PIN is made each time you switch it on.

- Add a news feed (appended to `feeds.conf`), add or remove shopping items, add a note (appended to
  today's Journal entry), and upload a book (`.epub`, `.pdf` or `.txt`, up to 50 MB). Books are converted
  to plain text and appear in the Books app. PDFs only work if they contain real text, not scans.
- Upload pictures for the sleep screen (several at once, up to 25 MB each), see them as thumbnails and
  delete them. The phone turns HEIC and WebP photos into JPEG before sending; the tablet shrinks big
  pictures to just cover the 954 × 1696 screen and saves them as JPEG (quality 90) in
  `/home/root/rmshell/pictures`, under a cleaned-up file name (never overwriting: `photo-1.jpg`, `photo-2.jpg`).
  Pick one in Settings › Home screen › Sleep.
- Upload fonts (`.ttf`, `.otf` or `.ttc`, up to 40 MB each (big CJK fonts fit)), see which family each file adds and delete
  them. See [Fonts](#fonts).
- Upload your own quotes (`.txt`, up to 8 MB). See [Your own quotes](#your-own-quotes). The reply says how many were added.
- It listens on the Wi-Fi address only (not the USB network), is off by default, and switches
  itself off after 15 minutes without a request or when Wi-Fi goes away. Five wrong PINs lock logins
  for a while. There is no encryption (plain HTTP), so anyone on your network who has the PIN can use it.
  It can only touch the shopping list, Journal, Books library, the pictures folder, your fonts folder and `feeds.conf`; nothing else on the
  tablet can be read or written through it.
- `RMSHELL_WEB_PORT` changes the port (default 8080). For testing, `RMSHELL_HOME` and `RMNEWS_HOME`
  point the launcher at other data folders than `/home/root/rmshell` and `/home/root/rmnews`.

## Your own quotes

Upload a text file on the phone page (Quotes section). Two formats are understood:

- A Kindle `My Clippings.txt` (copy it from the Kindle over USB). Highlights with text are kept; notes and
  bookmarks are skipped. `Title (Last, First)` becomes the book plus the author "First Last".
- Plain text: quotes separated by a blank line. An optional last line starting with `—`, `–` or `-` gives the
  author, then optionally a comma and the book:

      The only way out is through.
      — Robert Frost, A Servant to Servants

      Be yourself; everyone else is already taken.
      - Oscar Wilde

Exact duplicates, and highlights fully contained in a longer one from the same book, are skipped; uploading the same
file again adds nothing. The quotes are kept in `/home/root/rmshell/data/quotes_user.json`, a list of
`{"t": text, "a": author, "b": book}` (you can edit it by hand). Up to 5000.

They show in the Quotes app under **Mine** (Show another, Delete), and on the home screen's quote of the day:
Settings › Home screen › Panels › Quotes from: Both (default), Built-in or Mine.

## Fonts

The launcher uses two fonts: one for text (headings, articles, books; EB Garamond by default) and one for
labels and buttons (Noto Sans). **Fonts** (in the Apps list, or Settings › Home screen › Fonts) swaps either
one for another font, with a preview of the two together. **Text size** makes all text (up to 72 px; the
big clock, chess pieces and card suits stay as they are) smaller or larger in five steps. Reset goes back to the
built-in pair at normal size.

Ten free fonts come with OpenMove (SIL Open Font License, in `rmshell/qml/fonts`): the serifs Literata (made
for reading on screens), Lora, Source Serif 4, Libre Baskerville and Playfair Display; the sans Inter, Atkinson
Hyperlegible (made for low vision), IBM Plex Sans and Lexend; and JetBrains Mono. You can add any others.

- Add fonts on the phone page, or copy `.ttf`/`.otf`/`.ttc` files over USB into
  `/home/root/rmshell/fonts/user`. They show up in the list within a second. WOFF web fonts don't work:
  download the TTF or OTF version (every Google Fonts family has one).
- A variable font (one file with all weights, like Inter or Lora) gets its proper bold after the next launcher
  restart; until then bold text is drawn in the regular weight. Fonts that come as separate files per weight
  need each file uploaded.
- Layouts are made for the two built-in fonts. A much wider font (a monospace one, say) can cut off the odd
  label or tab; narrow and normal fonts fit fine. A few places keep their own font on purpose (card suits,
  chess pieces, Japanese text in the Sakura theme).
- Removing a font that's in use switches that role back to the built-in font.

## Other files

| File | What |
|---|---|
| `/home/root/rmshell/env` | environment for the launcher service (locale, `TZ`). Written by the installer and Settings. |
| `/home/root/rmshell/ai.conf` | sources for the *New models* panel: `name|url|openrouter, hf or rss|items` |
| `/home/root/rmshell/data/*.json` | per-app saved data (notes, scores, journal, your own quotes...). Back this up if you care about it. |
| `/home/root/rmshell/pictures/` | pictures for the sleep screen (`.jpg`, `.jpeg`, `.png`), from the phone page or Bluetooth. Any picture file copied here shows up in Settings › Home screen › Sleep. Big ones copied in by hand are shrunk when shown, not on disk. |
| `/home/root/rmshell/enabled` | if present, OpenMove is the startup screen |
| `/home/root/rmshell/cpu-fast` | if present, the CPU runs at full speed (snappier, slightly more battery) |
| `/home/root/rmnews/feeds.conf` | news sources, see [news.md](news.md) |
