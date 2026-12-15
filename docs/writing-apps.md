# Writing an app

An app is one QML file in `rmshell/qml/<Name>.qml`, optionally with logic in `<Name>.js`.
It opens as page `app:<Name>`. Add it to `appTabs` in `Main.qml` to put it on the All apps screen.

The files in `rmshell/qml/` fall into three kinds:

- Pages are `<Name>Page.qml` files (`HomePage.qml`, `WeatherPage.qml`...). `Main.qml` holds the router
  that picks the page to show for the current name.
- Apps and games are `<Name>.qml`, each with its logic in `<Name>.js` when it has any.
- Pure logic lives in `.js` libraries with no Qt or root references (`Format.js`, `Holidays.js`,
  `Sudoku.js`, `Astro.js`, `Chess.js`, `Handwriting.js`). They start with `.pragma library` and end with
  a `typeof module !== "undefined"` line that exports their functions. That line does nothing in QML and
  lets Node load the file. The tests in `tests/` load them this way (see [building.md](building.md#tests)).

Start by reading a few existing ones: `Farkle.qml` (dice game), `Mill.qml` + `MillAI.js` (board game
with AI), `Markets.qml` (network), `Chat.qml` (keyboard + local AI), `Sensors.qml` (hardware).

## The screen

- The page is 858 px wide (portrait, margins already applied) and about 1600 tall.
- It's e-paper: no animations, no scrolling lists (use pages with ‹ Prev / Next ›), no fast
  timers (≥ 500 ms unless you must). Touch targets of at least 80 px.
- The panel shows a few colours. Use them where they mean something: `root.accent` (red),
  `root.green`, `root.blue`, `root.amber`. Light tints (`#d6eedc`, `#fbe8bf`...) work for fills.
- Fonts: `EB Garamond` (serif), `Noto Sans` (UI), `DejaVu Sans` (symbols: ♠♥♦♣ ♛ ★).

## Building blocks

| Component | |
|---|---|
| `AppHeader { title: "Name"; note: "SMALL NOTE" }` | top bar with back button, and ? if a rules file exists |
| `Btn { label; filled; dim; onClicked }` | button, 200×96 by default |
| `Caps`, `Serif` | text styles |
| `Keyboard { onEnter; onHide }`, `NumPad` | on-screen input |
| `Card`, `Die`, `Cards.js` | playing cards and dice |
| `Net { url; cacheName; onLoaded }` | JSON GET with an offline cache |
| `Bank { }` | the casino chip balance shared by the casino games |
| `NewBtn { onConfirmed }` | New game button that asks first when the player turned that on |
| `OptionsPanel { SetChoice {…} SetToggle {…} }` | in-game options over the board, paged, with Done; `show()`, `shown`, `onClosed` |
| `PagedRows { SetChoice {…} SetToggle {…} }` | a settings column that splits into pages with ‹ Prev / Next › when taller than its `height` |
| `AppHeader { innerBack: root.t("‹ Decks"); onInnerBackClicked }` | the back button goes back a screen inside the app instead of to Apps (`""` = normal) |
| `Stuck.js` | solitaire helpers: `explore(start, expand, keyOf)` and `search(...)`, the same search in slices (`run(ms)` until it returns true, then `result`), so "no more moves" checks don't freeze a slow tablet |

## Settings

Read a setting with `root.setting("games.myGame.option", defaultValue)` and save with
`root.setSetting(path, value)`; both go to `config.json`. For a settings row use
`SetChoice { label; path; dflt; options: [[value, "Label"], ...] }` or `SetToggle { label; path; dflt }`,
and put the rows in the matching `Settings<Category>.qml`. Use `root.clock(d)`, `root.temp(c)`,
`root.dist(km)`, `root.speed(kmh)` and `root.shortDate(d)` instead of hard-coding formats, so 12/24h,
units and date format follow the user's choice. Set `root.appKeepAwake = true` while your app must
not auto-sleep (a running timer, say).

## System calls

From C++: `sys.readData(name)` / `sys.writeData(name, text)` (per-app JSON storage),
`sys.config` (settings), `sys.readSys(path)` (read-only `/sys` sensors), `sys.penPressure()` (0–1 while the pen
touches, -1 without a pressure pen), `llm.ask(...)`
(local AI), `engine.go(fen, ms, elo)` (Stockfish), `root.go(page)`, `root.now`.

## Rules sheet

Put `rmshell/qml/rules/<Name>.qml` next to it:

```qml
import QtQuick
Item { property string text: "<b>Goal.</b> ...\n\n<b>Your turn.</b> ..." }
```

The ? button shows up by itself.

## Pen input

The Paper Pro Move pen reaches QML as a mouse (`mouse.source === Qt.MouseEventNotSynthesized`); a finger is a
touch-synthesised mouse. `sys.setPenEcho(x, y, w, h)` (scene coordinates, size 0 = off) makes the pen layer draw
strokes inside that rectangle straight to the e-ink panel with the fast pen waveform, so ink is instant. After you
handle a stroke, make the scene graph repaint that area (a nearly transparent rectangle whose opacity you flip) to
wipe the raw ink, and clear the echo area in `Component.onDestruction`.

For a grid of cells use `PenCells.qml` and skip all of that. Put it after the cells (it sits on top; a finger falls
through to the cells below, so finger play is unchanged):

```qml
PenCells { cellsX: 5; cellsY: 5; cellW: 128; cellH: 128; originX: 19; originY: 250; mode: "digit"
           onTapped: (c) => sel = c
           onWritten: (c, v) => { sel = c; enter(v) }          // v = 1-9 (letter mode: "a"-"z")
           onCleared: (c) => { sel = c; enter(0) } }            // scribble or strike-through
```

- `mode: "digit"` gives `written(cell, 1-9)`, `cleared`, `tapped`; `"letter"` gives `written(cell, "a"-"z")`, `cleared`
  (scribble or left swipe), `tapped`; `"mark"` gives only `marked(cell, kind)` with kind `"dot"` (a dot or tap),
  `"cross"` (a line or X) or `"fill"` (a filled-in scribble). Map them onto your tap cycle, e.g. dot/fill = the first
  state, cross = the second, the same mark again = empty.
- `cell` is `row * cellsX + col`. Strokes are collected per cell and recognised after a 600 ms pause or when the pen
  starts in another cell. For irregular layouts (the Cryptogram's wrapped words) set `locate: function (x, y)` to
  return `{ i, x, y, w, h }` for the cell under a point, plus `rectOf(i)` for the test hook. For one big writing area
  use a single huge cell (Hangman, Five Letters). `classSize` is the "cell size" given to the recognizer
  (default the smaller cell side); `joinMargin` lets a letter's strokes spill into neighbouring cells.
- It turns itself off when `games.pen` is false, sets and clears the echo area, and does the wipe repaint.
- Optional, all off by default: `allowedAt: function (cell) { return [digits] }` makes the recognizer pick only from
  the digits that cell can hold (Sudoku Variants: Even-Odd squares); `adaptive: true` uses the pen-tuned settle time
  and recognizer (`SudokuPen.js`); `learn: true` keeps written digits and later corrections (`observe(cell, v)`) so the
  recognizer learns the player's handwriting.
- Recognition is `SudokuPen.js` (digits, tap, clear) and `Handwriting.js` (letters). Both are plain JS with tests in
  `tests/handwriting.test.js`.
- Test hook: open the page with `RMSHELL_PAGE=app:Name#peninput` (screenshot tool) and PenCells feeds synthetic
  strokes through the same pipeline: set `testPick: function () { return [cell, ...] }` (default cell 0) and
  `testChar` (the glyph to draw, default "7"; mark mode draws a cross, a scribble and a dot in the first three
  cells it returns).

## QML traps that bit us

- Don't name properties `left`, `right`, `top`, `bottom`, `state`, `data`, `sys`, `root`,
  `llm` and so on. You get "Cannot override FINAL property" or silent shadowing. Don't give an
  element `id: top` either.
- `y: header.bottom + 20` is wrong (`bottom` is an anchor line, not a number). Use
  `header.y + header.height + 20` or `anchors.top: header.bottom`.
- A JS line starting with `[` or `(` merges with the line before it. Put a `;` in front.
- In nested Repeaters, the inner `modelData` hides the outer one. Copy the outer value into a
  `readonly property` first.
- Changing an array or object in place doesn't update bindings. Copy, change, reassign.

Test on the device (see [building.md](building.md)). Game logic that is pure JavaScript can get a
unit test in `tests/`, loaded with `tests/run.js`, and `node --test tests/` runs them.
