# Changelog

Versions follow [semantic versioning](https://semver.org): while it's 0.x, a minor bump can
change settings or file layouts. Each release on GitHub has a ready-to-install bundle.

## Unreleased

- Marker battery: the level read by the pen holder shows on the home status line, in Quick
  settings, on the System page and the sleep screen (the last known level when the pen is off the holder).

- Browser: optional "Full page" engine. Real pages with JavaScript, shown as grey pictures from headless Chromium driven over
  the DevTools protocol; tap, scroll, type and back/forward work. Chromium is a separate download (Browser settings), runs only
  on demand in its own memory-capped systemd unit. Settings: `browser.engine`, `browser.fullKeepProfile`.
- New app: Browser (Know › Read & learn). A fast text-first reader for the web with no JavaScript: pages become
  headings, paragraphs, lists, tables, links and forms shown one page at a time (swipe or Prev/Next, A- / A+ for text
  size). Address bar with search (DuckDuckGo or Wikipedia), back/forward, reader mode, bookmarks, history, optional
  grey images, forms (text, password, tick boxes, choice lists, GET and POST) and a Wi-Fi login helper: the launcher
  notices hotel/train/café Wi-Fi that needs a login (home screen, quick settings, Settings › Power & sleep) and opens
  its page in the Browser. Settings: `browser.search`, `browser.images`, `browser.reader`, `browser.fontSize`,
  `browser.portalCheck`, `browser.portalProbe`. `rmshell --browser-parse file.html` prints the parsed blocks.

## 0.3.1

- A Hint button in 84 games. It rings one good next move on the board and says why in one line;
  the mark clears on your next move. Settings › Apps & games › "Hint button in games" hides it.
  The number of hints used shows when you win.
  - Patience games: the first move of a path that makes progress (foundations and face-down
    cards first), or "draw from the stock".
  - Logic puzzles (Sudoku, Killer, Kakuro, Calcudoku, Futoshiki, Skyscrapers, Nonograms, Binary,
    Hitori, Star Battle, Tents, Light Up, Bridges, Mines): a real deduction with its reason, such
    as "Only 2 fits here", then a wrong entry, then a reveal as the last resort.
  - Other puzzles: solver-backed steps for Box Pusher, Traffic Jam, Water Sort, Lights Out, Slide
    Puzzle, Hanoi, Peg Solitaire, Knight's Tour and more; a strong 2048 move.
  - Board games: the move the game's own engine would play for you; chess asks Stockfish.
  - Cards and dice: basic strategy in Blackjack, exact best hold in Video Poker, win chance in
    Hold'em, and keep-or-bank advice in Yacht, Farkle and Pig.
  - Word games: a fitting guess in Five Letters, a word's start in Word Hive, Word Grid and Word
    Search, the next ladder word, a free letter in Hangman, and 50/50 in Trivia.

## 0.3.0

- Games tell you when you're stuck: "NO MOVES LEFT" in the header, a hint to undo or start again,
  and the new-game button filled. A bounded look-ahead means no false alarms: if it can't decide
  in time, it stays quiet.
  - Klondike, Spider, FreeCell, Yukon, Canfield, Forty Thieves and Baker's Dozen look several moves
    ahead, including foundation-to-tableau moves and draw-3 deck order.
  - TriPeaks, Golf, Pyramid, Accordion and Clock check their own rules (stock left, pairs of 13,
    redeals, the 4th king).
  - Mahjong ("No pairs left: shuffle"), Peg Solitaire ("No way to win" when one peg can't be
    reached), Water Sort (only pointless pours left), Box Pusher (a box in a dead corner is
    marked), Knight's Tour, 2048 and Colour Clear.
- Peg Solitaire no longer calls a one-peg finish stuck.
- New-game buttons in the puzzle games honour "Confirm new game".

## 0.2.1

- Pen ink is instant: strokes go straight to the panel with the pen waveform, like Notes.
- Handwriting recognition rebuilt: better matching (about 82% → 96% on a hard synthetic set),
  Sudoku only considers digits that are legal in the cell, and one-stroke digits are placed as
  soon as you lift the pen.
- Learns your handwriting: corrections are remembered, and Settings › Keyboard & input › Teach my
  handwriting lets you write each digit a few times.
- Pen in 14 more apps: digits in Killer Sudoku, Calcudoku, Futoshiki, Kakuro and Skyscrapers;
  marks in Nonograms, Hitori, Star Battle, Light Up and Tents; letters in Cryptogram, Hangman, Five
  Letters and Word Ladder. "Use the pen in games" turns it off.
- Fewer needless screen refreshes: home, news, weather, system and calendar lists only redraw
  when their content changes.
- Fast screen updates (experimental) no longer redraw the whole panel.
- `deploy.sh` copies `self-update.sh`, so roll back works after a manual install.

## 0.2.0

- The release bundle now includes the offline AI runtime (llama.cpp) and Stockfish. Only the AI
  models are a separate download.
- Updates from the tablet: Settings → Data & about → Check for updates. Installs, keeps your
  settings and data, and can roll back. 0.1.0 can't update itself, so use `scripts/deploy.sh` once.
- OpenMove copies its services into a new reMarkable OS while the tablet shuts down after an
  update, so it comes back by itself. `scripts/repair.sh` if it doesn't.
- Sudoku: write digits with the pen, scribble to clear. Settings for highlighting, showing
  mistakes and the default difficulty.
- Recent notebooks: a home screen panel and a Notebooks app with thumbnails.
- Notes: send a note to your reMarkable library as a PDF.
- Phone page: add news feeds, shopping items, journal notes and books from a phone on the same
  Wi‑Fi. Off by default, PIN protected, switches itself off after 15 minutes.
- "Today" sleep screen: date, weather, next holiday, headlines and battery.
- Handwriting keyboard (experimental, off by default): write letters and digits one at a time.
- Fast screen updates (experimental, off by default): quicker e-ink refresh while you tap and
  scroll, then a clean redraw.
- About 20 layout fixes found by a screenshot audit of every page (clipped text, overlapping
  labels, rows past the edge, small text and touch targets).
- Fixed: day-of-year was one day short after the spring clock change.
- Developer side: Main.qml split into page files, unit tests run on every build, a screenshot
  tool (`scripts/shoot-all.sh`).

## 0.1.0

First release.

- Launcher with a home screen (clock, weather, news, your day) and 150+ offline apps: games,
  puzzles, tools, reference, survival guides, books.
- Offline AI with llama.cpp: chat, news summaries, Ask Wiki, Story Time, Adventure.
- Stockfish 17.1 in Chess, which you can now play as white, black or a random side.
- News: headlines, a reader and an hourly newspaper PDF in the reMarkable library, with preset
  source packs.
- Sleep that works: the launcher waits for the e-paper power chip and confirms the tablet really
  suspended. The front light goes off while it sleeps.
- Auto-sleep, sleep when the folio cover closes and wake when it opens, stay on while plugged in.
- Quick settings: swipe down from the top-right corner.
- Settings for the home screen, power, region and units, hidden apps, games, keyboard layout,
  news sources, the AI and app data.
- Public holidays for UK, US, NL, DE, FR, BE, CA, AU, IE, ES, IT, AT and CH.
- Switch to turn off reMarkable's crash reports and metrics (Memfault) while OpenMove runs.
