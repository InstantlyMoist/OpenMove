# Configuration

Most of this is set from the **Settings** app on the tablet (All apps → Apps → Calm → Settings).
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
| `home.top` | `headlines`, `forecast`, `models` | upper home panel |
| `home.bottom` | `today`, `nearby112` | lower (black) home panel |
| `holidays` | `none`, `uk`, `us`, `nl`, `de` | Calendar, the Today panel |
| `currency` | `eur`, `usd`, `gbp`, ... | Markets |
| `nl112` | `true` / `false` | shows the Netherlands-only 112 Nearby app and panel |

Searching for your city in Settings fills in `location` and `timezone` for you. The
geocoder is Open-Meteo's, and only the name you type is sent.

## Home panels

- **headlines**: the top four stories from your news feeds. Tap one to read it.
- **forecast**: seven days of highs, lows and chance of rain.
- **models**: newly released AI models from Hugging Face and OpenRouter (edit sources in `ai.conf`).
- **today**: next public holiday, your shopping list, habits done today and a quote of the day.
- **nearby112**: Dutch emergency service alerts near home (see below).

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
