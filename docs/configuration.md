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
| `timezone` | IANA name, e.g. `Europe/Berlin` | the clock. Takes effect after a launcher restart. |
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
<<<<<<< HEAD
| `home` | `top`, `bottom`, `headlineCount`, `favourites` (9 × `[label, page]`), `clockStyle` (big/compact), `showWeather`, `showSun`, `showDaylight`, `showBattery`, `showNetwork`, `showDayOfYear`, `showMoon`, `showLight`, `tileNumbers`, `todayHoliday`/`todayShopping`/`todayHabits`/`todayQuote`, `sleepScreen` (headlines/clock/quote/minimal/today; `today` = date, weather, next holiday, top headlines, battery; preview with `RMSHELL_PAGE=sleep#today`), `sleepCount` | today's look |
=======
| `display` | `fastRefresh`: quickest e-ink waveform (Animation) during touch/key input, then one clean UI refresh of the whole panel 1 s after the last input. Experimental. `RMSHELL_FASTREFRESH=1` (or `0`) in the service environment overrides it | false |
| `home` | `top`, `bottom`, `headlineCount`, `favourites` (9 × `[label, page]`), `clockStyle` (big/compact), `showWeather`, `showSun`, `showDaylight`, `showBattery`, `showNetwork`, `showDayOfYear`, `showMoon`, `showLight`, `tileNumbers`, `todayHoliday`/`todayShopping`/`todayHabits`/`todayQuote`, `sleepScreen` (headlines/clock/quote/minimal), `sleepCount` | today's look |
>>>>>>> worktree-agent-aab4b972cb1b3bd94
| `region` | `clock24`, `units` (metric/imperial), `weekStart` (1 Mon, 0 Sun, 6 Sat), `dateFormat` (dmy/mdy/ymd) | true, metric, 1, dmy |
| `apps` | `startPage` (page id), `hidden` (page ids) | home, none |
| `games` | `confirmNew`, `liveTimer`, `klondikeDraw` (1/3), `autoHome`, `chess.side` (white/black/random), `chess.theme` (green/brown/grey), `chess.hints`, `chess.thinkTime` (0.5/1/2), `sudoku.highlight`, `sudoku.mistakes`, `sudoku.level` (easy/medium/hard) | off, on, 1, off, white, green, on, 1, on, off, medium |
| `input` | `layout` (qwerty/azerty/qwertz), `numberRow`, `keyHeight` (normal/large) | qwerty, off, normal |
| `ai` | `model` (fast/smart), `length` (short/normal/long), `creativity` (precise/balanced/creative), `style` (plain/friendly/concise), `language` (auto or a language name) | fast, normal, balanced, plain, auto |
| `privacy` | `telemetry`: reMarkable's crash reports and metrics (Memfault); false stops them while OpenMove runs | true |

News sources and the 112 radius are edited from Settings › News too (they live in `feeds.conf`
and `p2000.conf`).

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

That's latitude, longitude and radius in metres. The optional `municipality` line makes street
lookups for alerts without coordinates more accurate. Then turn on *112 Nearby* in Settings.

## Other files

| File | What |
|---|---|
| `/home/root/rmshell/env` | environment for the launcher service (locale, `TZ`). Written by the installer and Settings. |
| `/home/root/rmshell/ai.conf` | sources for the *New models* panel: `name|url|openrouter, hf or rss|items` |
| `/home/root/rmshell/data/*.json` | per-app saved data (notes, scores, journal...). Back this up if you care about it. |
| `/home/root/rmshell/enabled` | if present, OpenMove is the startup screen |
| `/home/root/rmshell/cpu-fast` | if present, the CPU runs at full speed (snappier, slightly more battery) |
| `/home/root/rmnews/feeds.conf` | news sources, see [news.md](news.md) |
