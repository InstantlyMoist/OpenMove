# News

`rmnews` fetches RSS feeds every hour, two minutes after boot and right after the tablet wakes.
It writes two things:

- `headlines.json`, which feeds the home screen and the News app (with a reader and an
  optional on-device AI summary);
- a 4-page PDF called The Daily Move in your reMarkable library, laid out for this screen,
  so you can read and scribble on the news in the normal notebook app.

## Picking sources

On the tablet: Settings › News. Add or remove preset packs, remove single feeds, set how many
stories each one gets, or type in your own feed. From your computer:

Preset packs live in [`rmnews/feeds/`](../rmnews/feeds):

```sh
scripts/news.sh                 # list the packs
scripts/news.sh world tech      # install world + tech and refresh now
scripts/news.sh uk science sport
scripts/news.sh my-feeds.conf   # your own file
```

| Pack | Sources |
|---|---|
| `world` | BBC World, Al Jazeera, NPR, DW and more |
| `uk`, `us`, `canada`, `australia` | national news in English |
| `tech` | Hacker News, Ars Technica, The Verge |
| `science` | ScienceDaily, Quanta, NASA, Nature |
| `sport` | BBC Sport, ESPN |
| `nl`, `de`, `fr` | Dutch, German and French news |

## Your own feeds

One feed per line, `Name|URL|max stories`:

```
BBC World|https://feeds.bbci.co.uk/news/world/rss.xml|6
My blog|https://example.com/feed.xml|3
```

Max stories applies to the News page and the home screen's headlines alike; the headlines take one story from
each feed in turn.

Edit `/home/root/rmnews/feeds.conf` on the tablet, or run `scripts/news.sh yourfile.conf`.
Changes apply at the next refresh. Run `systemctl start rmnews` to refresh now.

A few things to know:

- RSS and Atom both work.
- Some sites block feed readers (The Guardian sometimes returns 403). If a feed stays empty,
  check `journalctl -u rmnews`.
- The stock OS has an older OpenSSL. A few hosts (hnrss.org, for one) fail the TLS handshake.
  Use `https://news.ycombinator.com/rss` for Hacker News.
