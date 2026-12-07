<p align="center">
  <img src="docs/images/hero.png" alt="OpenMove on a reMarkable Paper Pro Move: home screen, the games tab and chess against Stockfish" width="100%">
</p>

# OpenMove

No cloud, no subscriptions, no closed-source crap. A launcher and 150+ offline apps for the
reMarkable Paper Pro Move. It runs next to the stock OS and uninstalls cleanly.

The Paper Pro Move is nice hardware that mostly gets used as a notebook. I wanted more out of it,
so this adds a home screen with the weather, news and your day, plus games, tools, reference
books, a local AI model and a chess engine. Everything runs on the tablet. There's no account and
no tracking; it only goes online for things like weather and news. Your notebooks are one tap away.

A device you paid for should do what you want. Fork it, break it, make it better.

[Install](docs/install.md) · [Configure](docs/configuration.md) · [News sources](docs/news.md) ·
[Offline AI](docs/ai.md) · [All apps](docs/apps.md) · [Build](docs/building.md) · [Write an app](docs/writing-apps.md)

---

## A local AI, on an e-ink tablet

<p align="center"><img src="docs/images/ai.png" alt="Chat, AI news summaries, Ask Wiki and Story Time running on the tablet" width="100%"></p>

OpenMove runs [llama.cpp](https://github.com/ggml-org/llama.cpp) with Qwen 2.5 on the tablet's
own two ARM cores. No internet, no API key.

- Chat: ask anything with the on-screen keyboard. Conversations are saved.
- News summaries: one tap gives a 2–3 sentence summary of an article, in the article's language.
- Ask Wiki: fetches a Wikipedia article and explains it like you're 10.
- Story Time and Adventure: a bedtime story and a text adventure, written as you play.

There are two models: Fast (0.5B, about 11 tokens/s) and Smart (1.5B, about 3 tokens/s). They're
small, so they get things wrong. Answer length, style and language are in Settings. Benchmarks and
what didn't work are in [docs/ai.md](docs/ai.md).

Chess has Stockfish 17.1 too. At full strength it searches about 18 plies in 3 seconds and will
destroy you. There are easier levels lol.

## Home screen

<p align="center"><img src="docs/images/home.png" alt="Two home screen layouts: headlines with Today, and the weekly forecast" width="100%"></p>

Clock, weather with a daylight bar, battery and moon phase up top, then nine favourite apps and
two panels:

- Top: headlines from your news feeds, a 7-day forecast, newly released AI models, or nothing.
- Bottom: Today (next holiday, shopping list, habits, quote of the day), 112 Nearby (emergency
  alerts, Netherlands only), or nothing.

Almost everything on it can be changed: which apps are on the tiles, a compact clock, which
status items show, and what the sleep screen shows. On first start it asks for your city, which
sets the weather, time zone, night sky and air quality.

## Games

<p align="center"><img src="docs/images/games.png" alt="Solitaire, Doom, Traffic Jam, Maze, Hitori, Roulette, Word Ladder and Adventure" width="100%"></p>

About 100 games and puzzles made for e-ink: no animations, big tap targets, and each one
remembers where you left off.

- Board: chess, draughts, checkers, backgammon, Go 9×9, mill, mancala, reversi, hex, walls, four in a row and more, each with a computer opponent.
- Cards: 12 solitaires (Klondike, Spider, FreeCell, Yukon, Canfield, TriPeaks...), hearts, gin rummy, crazy eights.
- Casino and dice: blackjack, hold'em, video poker, roulette, craps, keno, liar's dice against bluffing bots, yacht, farkle. They share one chip balance.
- Puzzles: sudoku, killer sudoku, kakuro, nonograms, hitori, star battle, futoshiki, light up, traffic jam (40 levels, each checked by a solver), water sort, a maze you draw with the pen...
- Words: five-letter guessing, word hive, word ladder, cryptograms, jumble, hangman, trivia.
- Doom, on e-ink, with the [Freedoom](https://freedoom.github.io) data or your own WAD.

## In case the internet ends

<p align="center"><img src="docs/images/know.png" alt="Survival guide, first aid, knots and a game rules sheet" width="100%"></p>

Every game has a ? button with the full rules, so if WW3 ever comes you'll at least know how to
play all of them. There's also offline reference:

- Survival: survival guide (water, fire, shelter, food, signalling), first aid, wild edibles and
  their deadly look-alikes, field navigation, 12 knots with diagrams, Morse code (it can flash the front light).
- Reference: 195 countries, the solar system, a 314-event history timeline, 60 dinosaurs, 100 inventions,
  the periodic table, a math cheat sheet, a sky map for your location.
- Books: download from Project Gutenberg once, then read offline.

> The survival and first-aid guides are general reference, written with AI help and not checked
> by experts. Learn real first aid.

## Tools

<p align="center"><img src="docs/images/tools.png" alt="Sensors spirit level, weather, night sky and markets" width="100%"></p>

Notes with the pen, calculator, converter, timers, pomodoro, world clock, calendar with public
holidays, shopping list, habits, journal, flashcards, graphing, currency, markets...

The Sensors app uses hardware the stock software ignores: the accelerometer as a spirit level and
angle finder, an on-screen ruler you can calibrate, a room thermometer, battery health and the
pen's battery.

## Settings and sleep

Settings covers the home screen, power, region and units (12/24h, metric/imperial, week start),
hidden apps and start page, game options, keyboard layout, news sources, the AI and app data.
Swipe down from the top-right corner on any page for quick settings: light, Wi-Fi, auto-sleep,
sleep now.

The tablet sleeps when you press power, close the folio cover, or leave it alone for 15 minutes
(you can change that). Opening the cover wakes it. See [docs/configuration.md](docs/configuration.md).

Full list: [docs/apps.md](docs/apps.md).

## Install

You need developer mode (SSH). On the Paper Pro family, **turning on developer mode
factory-resets the tablet**, so sync your notebooks first. Full guide: [docs/install.md](docs/install.md).

Download the latest bundle from [Releases](https://github.com/InstantlyMoist/OpenMove/releases),
then with the tablet on USB:

```sh
tar xzf openmove-*-aarch64.tar.gz && cd openmove-*-aarch64
scripts/deploy.sh --default        # install and make OpenMove the startup screen
scripts/news.sh world tech         # pick news sources (or do it in Settings › News)
scripts/fetch-freedoom.sh          # optional: Doom data
scripts/fetch-models.sh            # optional: offline AI models (~1.4 GB download)
```

The bundle already contains the llama.cpp server and Stockfish, and `deploy.sh` installs them. Only
the AI models are a separate download.

To switch, hold three fingers on the screen in the reMarkable interface to get to OpenMove. Go to
quick settings → Notebooks (or System → Open the reMarkable app) to get back.

A reMarkable OS update removes OpenMove's services, but your apps and data stay. Run
`sh /home/root/rmshell/install.sh` on the tablet afterwards, or turn off automatic updates.

To uninstall, run `sh /home/root/rmshell/uninstall.sh` on the tablet.

## News

Headlines on the home screen, a News app with a reader, and every hour a 4-page newspaper PDF
(The Daily Move) in your reMarkable library to scribble on. Pick sources in Settings › News from
the presets (world, UK, US, Canada, Australia, tech, science, sport, Dutch, German, French) or
add your own RSS feeds. See [docs/news.md](docs/news.md).

Settings › Phone page (off by default, PIN protected) lets you add feeds, shopping items, notes and
books from a phone on the same Wi-Fi. See [docs/configuration.md](docs/configuration.md#phone-page).

## How it works

It's a Qt Quick app (C++ and QML) that draws through reMarkable's own e-paper backend, so it
refreshes like the stock UI. It runs as a systemd service that takes the screen over from the
reMarkable app and hands it back. Each app is one QML file; see [writing an app](docs/writing-apps.md)
and [building](docs/building.md).

## Status

Hobby project. It works on my tablet (Paper Pro Move, OS 3.29.1) and I use it every day, but:

- A lot of the games were built quickly and some will have bugs. Issues and PRs welcome.
- Other reMarkable models won't work without changes (screen size, input devices).
- You're messing with your tablet. It's all reversible, but it's on you.

## Credits

Built on Qt, llama.cpp, Qwen, Stockfish, doomgeneric, Freedoom, DejaVu and a lot of free
public APIs. See [docs/CREDITS.md](docs/CREDITS.md). OpenMove's own code is MIT.

Not affiliated with reMarkable. reMarkable and Paper Pro are their trademarks.
