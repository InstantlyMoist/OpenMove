# Changelog

Versions follow [semantic versioning](https://semver.org): while it's 0.x, a minor bump can
change settings or file layouts. Each release on GitHub has a ready-to-install bundle.

## Unreleased

## 0.11.3

### Added
- Radio Frequencies (Apps › Know › Survival): offline reference lists for the New York area: emergency and weather
  frequencies, amateur repeaters, marine VHF channels and airport airband. Thanks to jnubian (#8).

### Fixed
- News: going back from an article returns to the same page of the list instead of page 1. Thanks to jnubian (#9).

## 0.11.2

### Added
- Countdowns: add your own (birthdays every year, a vacation just once), edit or delete them, and hide the built-in ones.
- Flashcards: Choose sets… ticks several sets to study and quiz together.
- Keyboard: superscript and subscript pages (x², x₂) behind the symbols key, for formulas like H₂O or 10⁻³.

### Fixed
- Flashcards: long questions, answers and explanations grow their box instead of running over the buttons.
- Quick settings: the clock no longer runs into the battery and Wi-Fi line in 12-hour time.

## 0.11.1

### Fixed
- Check for updates could download the Chromium add-on instead of the launcher and then say "This release cannot
  install itself". It now picks the launcher bundle, and the add-ons are named .tgz so older versions pick the right one too.
- Check for updates no longer hangs on "Asking GitHub..." when an update is still downloading in the background.
- City search in Location & region finds "Kyoto Japan" or "Portland Oregon": a country or region after the name
  narrows the results instead of finding nothing.

## 0.11.0

### Added
- Twelve new games, each with the full rules (?), Easy / Normal / Hard opponents where there are any, a Hint button, and
  an Options button with its variants and helpers (auto-play the only move, auto-pass, auto-sort, show mistakes, the
  tablet's speed...):
  - Board: Royal Ur, Hnefatafl (Brandubh, Tablut, Copenhagen), Dominoes (Block, Draw, All Fives).
  - Cards: Klaverjas (Rotterdam or Amsterdam, verplicht or vrij), Durak (throw-in or transfer), Sevens.
  - Puzzles: Loop, Slant and Rectangles, generated with one solution, in three sizes and levels; the pen draws lines,
    diagonals and rectangles.
  - Action & fun: Mini Golf (18 holes, pull back to aim), Paper Racing (graph-paper racing against the tablet or
    friends, with a steering pad), Pen Skills (trace, mirror, perfect shapes, pen pressure, drawing from memory; solo
    or 2 to 4 players).
- Fourteen more games, the same way (rules, opponents, Hint, Options):
  - Board: Chinese Checkers (2, 3, 4 or 6 players), Pachisi (with a partner, against the tablet or pass and play),
    Tigers & Goats (or Alquerque).
  - Cards: Whist (or Oh Hell), Scopa (or Escoba).
  - Solitaire: Scorpion, Calculation, Beleaguered Castle, Streets & Alleys, with Undo and a "no more moves" check.
  - Puzzles: Sudoku Variants (Jigsaw, Kropki, Arrow, Diagonal, Even-Odd), Islands, Regions, Logic Grid and Links,
    generated with one solution, in sizes and levels; the pen writes digits and draws links.
- Backgammon: Plakoto and Fevga, each with its own score. Mancala: Oware and Toguz Kumalak next to Kalah.
- Apps can read the pen's pressure.
- Flashcards: sets (folders) for your cards, card editing, 12 cards a page in the list, and a Quiz mode: each card's
  front with 4 shuffled answers taken from your other cards. You can also write your own multiple-choice questions
  with an explanation. The phone page exports your cards (.txt or .json) and imports a Quizlet export.
- Two new themes: Space and Plants.
- Low battery warning at 10% and 5%. At 2% the tablet goes to sleep, so the screen shows something sensible.
- Keyboard: ◀ and ▶ move the cursor to fix a typo in the middle of the text (the arrow keys of a keyboard too).
- Books: Hide ▴ hides the toolbars for more text; Show toolbar ▾ brings them back.
- Habits: add, rename, delete and reorder your habits (Edit). The check history stays with a renamed habit.
- Kakuro: a small + / − calculator for the run totals.
- Word Hive: Clear empties the word you're typing.
- Air quality: the same places as the Weather page.
- Survival guide: the NATO phonetic alphabet.
- Settings › Power: Wake to the home screen (off: waking returns to the app that was open).
- Your own quotes: upload a Kindle My Clippings.txt or a plain text file on the phone page. They show in the Quotes app (Mine tab, with Show another and Delete) and, if you like, as the home screen's quote of the day (Settings › Home screen › Panels › Quotes from).
- Weather: add up to 5 more places (Settings › Location & region) and switch between them on the Weather page. The home screen keeps showing your home location.
- Calendar: tap a day to see its events and add one with the keyboard (all day or a time, optionally every year). Days with events get a mark, and today's or the next event shows in the home screen's Today panel. Below the month there's a notepad for pen scribbles, one per month, with Erase, Undo and Clear.

- Phone page: pick several books at once; they upload one after another.
- Phone page: Journal backup. Download the whole Journal as text or JSON, and restore it by uploading either file.
  A restore never deletes anything: missing days come back, and a day that differs keeps both texts.
- Flashcards: in a quiz, study session or the card editor the top-left button is ‹ Decks and goes back to your decks.
- Flashcards quiz: a right answer moves the card up a box and a wrong one sends it back to box 1, as in Study (it
  says where the card went; Settings › Apps & games can turn this off). A Scratch pad button opens a page to work
  things out with the pen; it is wiped for each question.
- Sudoku: Auto-fill notes (Settings › Apps & games): a new game starts with every possible number noted in each square.
- Home screen: Today panel › Heading and date can be turned off, so the panel shows just the quote.
- Flashcards: the default set (My cards) can be deleted too; that deletes its cards.
- Reminders: a list of things to remember, with an optional date and time; the next ones show in the home screen's
  Today panel (Settings › Home screen › Panels › Reminders) and can be added from the phone page.
- Shopping: Edit adds your own items with the keyboard, takes items off the grid, and brings the standard items back.
- Notes: a home tile can open one note directly (Settings › Home screen › Apps › Notes), and the editor has a Clear
  button for the page (Undo brings it back).
- French word games: with the language set to Français, Five Letters (AZERTY keys), Ghost, Word Hive, Word Grid
  (French dice), Word Ladder, Word Chain, Typing (words and passages), Tessera (French tiles and values), Hangman, Word
  Search, Jumble and Cryptogram (proverbs and quotes) use French words, and the Crossword has French grids with
  definitions from the Wiktionnaire. Words are typed without accents.
  Other languages can bring their own word list (docs/languages.md).

### Changed
- Word Grid, Word Ladder, Word Chain and Typing read the word list from `words/` like the other word games.
- Flashcards: a long quiz question, its answers and the explanation scroll instead of being cut off, and a long set
  name on the Set button goes over two lines. Saving a multiple-choice card works (Save stayed grey).
- Shopping: items added from the phone page stay on the list after you tick them off, so they can be used again.
- Books and Comics: waking the tablet goes back into the book you were reading, not the library.
- Notes: after Send the button says Library: the note is copied as a PDF into the reMarkable library. Reminder times
  follow the 12/24-hour clock setting.
- Home screen: the big clock gets smaller with a smaller text size (Fonts) and always fits its box, AM/PM included.
  The quote wraps over more lines and shrinks a little instead of being cut off. Headlines no longer run into their
  source line at large text sizes.
- Journal: a note or restore from the phone page shows at once, and saving an entry no longer overwrites days that
  the phone page added while the Journal was open.
- Settings pages that are longer than the screen (Apps & games › Cards & puzzles, Home screen › Panels) split into
  pages with ‹ Prev / Next ›. The last rows were cut off before.
- Home screen: the quote of the day always shows. It was pushed off the Today panel by the holiday and event rows,
  or by Notebooks at the top; now the rows give way. Desktop 95 shows the quote and the notebooks panel too, and a
  new quote import shows without a restart.
- Waking from sleep goes back to the app you were in. Spider, Klondike, FreeCell and Baker's Dozen keep their Undo
  after sleep and restarts.
- Games keep the game you're playing when you leave or the tablet sleeps: every card game, solitaire (TriPeaks,
  Golf, Pyramid, Yukon, Forty Thieves and Canfield with their Undo), casino game (your bet stays on the table), board
  game against the tablet (it carries on if it was its turn), puzzle and word game, with its size or level. Snake and
  Colour Echo keep only their high score.
- Every theme shows the home screen panels you pick (headlines, forecast, notebooks, Today with the quote), each in
  its own style.
- Word Chain, Word Grid and Typing (words) use the built-in word list; they needed a file that wasn't there.
- Spades, Euchre and Cribbage: tapping a card always plays it.
- Books: hiding the toolbar or changing the text size keeps you on the same text, not just about the same page.
- Word Ladder works again ("word list unavailable").
- News: each feed shows at most its "max stories" in the headlines, one feed after another, so a feed with a long
  list no longer pushes the others off the home screen and News page.
- Maps: the header shows ONLINE or OFFLINE like the home screen (it always said OFFLINE).
- Pen battery: shows the level the pen reports while you write, not only the last level seen on the holder, and
  100% when the holder says full.
- Calendar notepad: writing no longer lags.
- Flashcards: cards imported on the phone page show right away. Export then import keeps set names and cards
  starting with # or ?, and a quiz never offers the same answer twice.
- Sudoku: your game is saved, so a restart or an update no longer starts a new board. Handwritten digits no longer
  leave ink behind in the cell now and then (also in the other pen puzzles), and strokes that start on the board's
  edge are cleared too.
- Books: tables in EPUBs are shown as real tables (a grid, header row shaded, rows never cut between pages).
  Uploaded books keep their paragraphs: .txt files with one paragraph per line or indented paragraphs (most Chinese
  .txt books), and EPUBs that break lines with <br class="..."> (made with Calibre) or indent with "　". Chinese
  lines wrapped in the source no longer get spaces in them. Upload the book again to get this; it replaces the old
  copy and keeps your place.
- Books: EPUBs keep their italics, bold and headings, and links show in blue. Tap a link to a footnote, reference or
  section to jump there; ‹ Back takes you back. Long table rows continue on the next page instead of being cut off.
- Books: looking up a word works again (also inside tables).
- Books: Remove in the reader works (tap twice), uploading the same book again updates it instead of adding a
  copy, and Settings › Data shows books by title (deleting one there also takes it out of the library).
- Books: pages are measured with the real font, so a page is filled to the bottom and no line is cut off, also for
  Chinese and Japanese books and uploaded fonts. A− and A+ set the books' own text size.
- Fonts on the phone page can be up to 40 MB (was 30), so big Chinese, Japanese and Korean fonts fit.
- Waking from sleep refreshes the AI models list and the weather as soon as Wi-Fi is back.

### Fixed
- Maps downloads regions again, now straight from mapsforge.org (fixes the missing map index, issue #1): browse continents,
  countries and regions with their sizes, download one and use it offline. Search works after a short "Preparing search"
  step. Maps you copied onto the tablet in the old format still open.

## 0.10.1

### Added
- Sudoku: Notes mode for pencil marks. Placing a number clears the marks it rules out.
- Klondike: a Deck button to pick the card back (six designs). It applies to every card game.
- Keyboard: "=" on the symbols page, and a second symbols page (#+=) with % + _ ~ [ ] { } < > $ £ \ |.

### Fixed
- Phone page: the PIN login gave "Forbidden" (and a login.txt download) in Chrome on iPhone.
- Sudoku: erasing with an X sometimes put a digit in instead.
- Keyboard: typing a dot no longer turns on capitals, so web addresses stay lowercase.
- Home screen: a long weather description no longer runs into the clock.

## 0.10.0

### Added
- Languages: OpenMove in Nederlands, Deutsch, Français and Español besides English (Settings › Language). Everything
  is translated: home screen, settings, every app and game, hints and the how-to-play pages. Day and month names follow
  the language. What comes from elsewhere stays as it is: news, Wikipedia, books, emulator games, and the word lists
  and questions of word games and quizzes.
- Each language is one JSON file, so adding one is translating a file and dropping it in `/home/root/rmshell/i18n/`;
  it shows up in Settings › Language. See docs/languages.md.

### Changed
- Button labels, app names and page titles that don't fit shrink a little instead of running over the edge or being
  cut off (longer translations need it).

## 0.9.2

### Fixed
- "Stay on when plugged in and open" also works with a full battery: at 100% the battery stops saying "charging",
  so the launcher now asks the charger itself whether it's plugged in.
- Phone page: logging in from Chrome after its "this form is not secure, send anyway?" warning gave "Forbidden" and
  downloaded a `login.txt`. Chrome resends the form without the page's origin; the PIN login now accepts that (every
  other request still needs the page's own origin), and reloading the login address shows the PIN page again.
- Phone page and quick settings show which Wi-Fi network the tablet is on, so you can check your phone is on the same one.
- After waking, the home screen shows "online" as soon as Wi-Fi is back (checked every 3 s for a minute) instead of
  saying "offline" for up to 40 s.

## 0.9.1

### New
- Text size: Smallest, Small, Normal, Large or Largest in Fonts (also under Settings › Home screen). It scales all text
  up to 72 px across the launcher and every app; the big clock digits, chess pieces and card suits keep their size.
  Largest can make the odd button label tight.

## 0.9.0

### New
- Fonts. **Fonts** (Apps list, or Settings › Home screen) picks the launcher's text font and its label/button font,
  with a live preview. Ten free fonts are included (Literata, Lora, Source Serif 4, Libre Baskerville, Playfair Display,
  Inter, Atkinson Hyperlegible, IBM Plex Sans, Lexend, JetBrains Mono), and you can add any `.ttf`/`.otf` on the phone
  page (new Fonts section: upload, list, delete) or over USB to `/home/root/rmshell/fonts/user`. Every screen follows
  the choice; very wide fonts can cut off the odd label.

## 0.8.0

### New
- A third offline AI model, Best (Gemma 4 E2B), next to Fast and Smart in Chat and Settings › Offline AI. It gets
  noticeably more right than Smart (facts, reasoning, Dutch, fewer made-up answers) at about 2 words a second, and takes
  ~30 s to load. It's the most accurate model that still fits in the Move's memory; the 3–4B models answer better but
  run at under 0.1 words a second. Install it with `scripts/fetch-models.sh --best` (+3.3 GB). The button only shows
  when it's installed.

## 0.7.2

### Fixed
- Back on the app list goes to the home screen again (0.7.1 sent it back to the app list).
- The AI release tracker now also lists models that OpenRouter only offers free.

## 0.7.1

### New
- Test builds: Settings › Data & about › About › Try a test build... installs a named pre-release, so a fix can be
  tried by a few people before it's released. Pushing a fix/, feat/ or test/ branch publishes one by itself; testers type
  the branch name. Check for updates goes back.
- Report a problem (Settings › Data & about › About): a QR code that opens a pre-filled GitHub issue on your phone with
  the version, OS and recent errors from the launcher's log (addresses removed). Nothing is sent from the tablet.

### Fixed
- Writing with the pen could crash the launcher on other OS versions (seen on 3.27): the fast ink path
  looked for the screen image at a fixed place in the display engine. It's now found safely at startup,
  and if it can't be found, ink and games draw the normal (slower) way instead of crashing.
- Back from an app goes to where you opened it: a home screen shortcut returns to the home screen,
  the app list to the app list.

## 0.7.0

### New
- Browser: the small web. Opens gopher:// and gemini:// addresses as clean text pages with links, search boxes and
  ASCII art kept intact. The start page links to Floodgap, Wikipedia on Gopher, the Gemini project and a Gemini search.
  Gemini certificates are trusted on first use and checked on every later visit.

## 0.6.1

### Faster, lighter on the battery
- Pages stop redrawing and polling while they're hidden; the timer page no longer keeps the tablet awake when idle.
- Turning Wi-Fi or Bluetooth on or off no longer freezes the screen for seconds.
- Big downloads are checked off the screen's thread; pictures and thumbnails load at the size they're shown.
- The 112 collector writes to storage only for new alerts, and checks the feed once a minute.
- The Game Boy, NES and Game Gear screens skip identical frames; the comic page cache stays under 200 MB.

### Display
- Grey text is darker, so it reads well on e-ink.
- Empty screens explain themselves instead of showing NaN or -1%.
- Nothing sits behind the keyboard or the bottom buttons any more; Comics shows four big covers per page.

### Fixed
- The timer keeps counting when you leave its page; Restart asks for a second tap, like Power off.
- The calculator accepts numbers like 05.
- Yukon lets any face-up card move with the cards on top of it, as in the real game.
- A file sent over Bluetooth is announced only once the transfer is complete.
- About 60 more fixes in games and apps, among them Bridges, Calcudoku, Converter, Go 9×9, Killer Sudoku, Kakuro,
  Maze and Pipes right after a new puzzle or size change.

## 0.6.0

### New
- New games: Crossword (daily Mini, Medium and Large, plus .puz files), Delve (a turn-based dungeon crawler), Text
  Adventures (Frotz; Curses downloadable), Chess Puzzles (Lichess puzzle database, daily, rated and by theme), Go on
  13×13 and 19×19 with 70 problems, Shogi and Xiangqi, and the card games Spades, Cribbage and Euchre.
- NES and Game Gear emulators next to Game Boy (agnes, Gearsystem), with free NES homebrew downloads.
- Playing together: Play nearby (Hold'em, Sea Battle, Blackjack, and Chess, Checkers, Four in a Row and Go between
  tablets on the same Wi-Fi), Party nearby (Moonfall hidden roles, Tessera word tiles, co-op sudoku, quiz night), Draw
  Together (shared whiteboard, Guess the doodle, Telephone drawing, handwritten notes), Party Games on one tablet
  (hidden roles, find the spy, a team word grid, truth or dare) and a Face to face mode for Chess, Four in a Row and
  Reversi.
- Comics (CBZ, CBR, CB7, PDF; manga right to left; panel by panel) and Sheet Music (page turners and foot pedals).
- Offline Wikipedia (Kiwix) and offline Maps (OpenStreetMap), both optional downloads.
- Books: press and hold a word for a WordNet definition, saved words to Flashcards, and Read together.
- Recipes with a cooking mode, Handwriting Practice (letters, digits, joined writing, hiragana and katakana), and
  Tablet Link (send files to a nearby tablet, shared scoreboard, presenter mode).
- Comics: zoom with the Zoom button, a double-tap or a pinch; drag to move around a zoomed page.
- 112: optional short forms of your town's name (aliases= in p2000.conf), for pager messages that abbreviate it.

### Fixed (OS 3.28)
- The launcher starts on OS versions whose e-ink library no longer has the fast-refresh calls (fast refresh is then off). No preload shim needed.
- No more frozen screen when neither the launcher nor the reMarkable app ends up running: the launcher comes back after 15 s.
- The 112 collector no longer restarts every 10 s before a location is set.
- No more error from Net.qml at every start.
- On systems with a protected (dm-verity) system partition, install and update keep out of it, and install says to run the repair line after a reboot.

### Fixed
- Over 180 bugs found in a full sweep, among them: a Stockfish crash when idle, a crash in multi-tablet play, Mancala
  moving the tablet's seeds, Markets for USD and GBP, Play again in nearby chess and checkers, stuck Blackjack stacks,
  a Bluetooth on/off race, resumable downloads that stuck at the end, and the keyboard now keeps the tablet awake.
- Comics and Sheet Music: files didn't open (the helper used commands the tablet doesn't have).
- Seven apps that didn't open: Crossword, Handwriting Practice, Offline Wikipedia, Party nearby, Tablet Link, Water
  Sort and Chess Puzzles. The Books dictionary can read its files again.
- Offline Wikipedia: articles open in the Browser (the reader no longer stops when the page closes).
- The keyboard sits at the bottom of the screen in Maps and Books.
- Handwriting Practice shows the right example for every character (it kept showing "a").
- Install keeps your time zone, and leaves the system partition alone only when it really is protected.

## 0.5.2

- Installing from Windows: docs/install-windows.md (Command Prompt and the built-in ssh; the tablet unpacks and installs the
  release itself). self-update.sh can now do a complete first install: `--default` makes OpenMove the startup screen,
  and a first install also sets up the news service and the DejaVu font (now in the release bundle).

## 0.5.1

- Game Boy (Apps › Games, Action & fun): a Game Boy and Game Boy Color emulator (the SameBoy core, MIT) with
  multi-touch buttons; Bluetooth keyboards and controllers work too. B/W, grey or colour display, sound on Bluetooth
  headphones, the game's own saves kept automatically plus Save/Load snapshots. "Get free games" downloads two
  homebrew games their authors share (Libbet and the Magic Floor, µCity); your own .gb/.gbc go in
  /home/root/rmshell/gb/roms. Config: gb.mode, gb.sound.
- In-app updates now also update audio-run.sh (0.5.0 updated through the app kept the old one).

## 0.5.0

- Themes: ten looks for the home screen and the Apps page besides the standard one: Desktop 95, Millennium,
  Pocket, Sakura, Whiskers, Terminal, One-Bit, Bauhaus, Field Notes and Tiles. Pick one in the new Themes app
  (Apps › Calm, or Settings › Home screen › Theme). Stored as "theme" in config.json; a theme that fails to
  load falls back to the standard look. Make your own: docs/themes.md.
- Sleep screen pictures: send photos from your phone (Settings › Phone page, new Pictures section, several at
  once) or over Bluetooth, then pick Settings › Home screen › Sleep › One picture, or All, in turn for a
  different one each time the tablet sleeps. The picture fills the screen in colour, with a small time, date and
  battery label. Big photos are shrunk on the tablet; HEIC and WebP are turned into JPEG by the phone first.
  New config values: home.sleepScreen "picture" / "pictures" and home.sleepPicture.
- Bluetooth (unofficial: the Move has a Bluetooth radio that the stock software leaves off). Turn it on in Quick
  settings or Settings › Bluetooth (bt.on, off by default). Search, pair (the pairing code is shown big), connect,
  disconnect and forget devices.
  - Keyboards type into every text field that has the on-screen keyboard (Shift, Caps Lock, Backspace, Enter;
    the layout follows Keyboard & input, or input.hwLayout).
  - Mice: a cursor appears; click to tap (drag works too), scroll to turn pages, right button goes back.
  - Page turners, camera shutters and media remotes turn pages in Books, the Browser, News and the reader
    (arrows, Page Up/Down, Space, volume and next/previous keys).
  - Make visible (3 min) lets a phone pair and send pictures; they land in the sleep screen pictures. Experimental:
    the tablet's kernel has no RFCOMM, so only phones that send over L2CAP (recent Android) can. iPhones can't send
    files over Bluetooth: use the Phone page.
  - Headphone audio: an optional download (about 55 MB, 165 MB installed; Settings › Bluetooth or Music › Install
    headphone audio), a small Debian rootfs with bluealsa, mpg123 and espeak-ng (scripts/build-audio-rootfs.sh, run by
    rmshell/audio-run.sh). The tablet streams to Bluetooth headphones and speakers. All sound is converted to the
    rate the headphones chose, so the codec is never renegotiated mid-connection (Sony WF-1000XM6 and others close
    the audio channel when asked); headphones that come up without an audio channel are reconnected once.
- Music (Apps › Everyday): an MP3 player for Bluetooth headphones: play/pause, previous/next, seek, volume, shuffle,
  repeat; songs from the music folder, plus a "Get free songs" button (9 public domain / CC0 / CC BY tracks, ~44 MB,
  downloaded on request). Keeps playing in the background; Quick settings has a play/pause button.
- Radio (Apps › Everyday): internet radio from the open Radio Browser directory (MP3 stations): popular, search,
  favourites, with the stream's "now playing" title.
- Browser sound: with headphone audio installed, web pages (YouTube and the like) play on the headphones.
- Bluetooth headphones no longer drop: the controller's power saving (which lost audio start requests) is off while
  headphones are connected, and the tablet doesn't auto-sleep while music plays.

## 0.4.1

- Full page: a Desktop site switch (Menu › Desktop site), remembered per site. Desktop sites load as desktop
  Chrome with a full-width layout; discord.com uses it by default, so its QR login shows.
- Full page: pages that keep drawing after they load (app shells, login QR codes, live feeds) now appear: the
  browser looks again a few times after loading, then every 15 s, and only refreshes the screen when the
  page changed.
- Full page: text fields inside web components (such as Reddit's search bar) bring up the keyboard.

## 0.4.0

- New app: Browser (Know › Read & learn). A fast text-first reader for the web: pages become headings,
  paragraphs, lists, tables, links and forms, shown one page at a time (swipe or Prev/Next, A- / A+).
  Search (DuckDuckGo or Wikipedia), back/forward, reader mode, bookmarks, history, optional grey images, and
  forms (text, password, tick boxes, choice lists, GET and POST).
- Wi-Fi logins: the launcher notices hotel, train and café Wi-Fi that needs a login (home screen, Quick
  settings, Settings › Power & sleep) and opens its login page in the Browser.
- Optional Full page mode: real pages with JavaScript, logins and menus, from a Chromium browser that runs on
  the tablet. It is a separate download of about 220 MB (Browser › Settings › Install), not part of OpenMove;
  Remove deletes it. Chromium only runs while you use it, with its memory capped, and stops when you leave.
- Marker battery: the level read by the pen holder shows on the home status line, in Quick settings, on the
  System page and the sleep screen (the last known level while the pen is off the holder).
- Settings: `browser.search`, `browser.images`, `browser.reader`, `browser.fontSize`, `browser.portalCheck`,
  `browser.portalProbe`, `browser.engine`, `browser.fullKeepProfile`.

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
