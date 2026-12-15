# All apps

Everything on the All apps screen, by tab. Every game has a ? button with the full rules, and the newer games an Options button for their variants and helpers (auto-play the only move, auto-pass, show mistakes, the tablet's speed...).

🌐 needs internet (keeps the last result for offline use) · 🤖 uses the [offline AI](ai.md)

## Apps

**Everyday**: Notes · Notebooks (recent reMarkable documents, tap to open) · Chat (AI) 🤖 · Shopping · Habits · Tally · Calculator · Sensors · Converter · Tip & Split · Currency 🌐 · Graph · Flashcards · Typing

**Time**: Calendar · Timer · Stopwatch · Pomodoro · World Clock · Countdowns · Desk Clock · Chess Clock

**Calm**: Journal · Breathe · Quotes · Dice & Coin · Oracle Ball · Settings · Themes · Fonts · System · Sleep

## Know

**Live**: News 🌐 · Weather 🌐 · Air Quality 🌐 · 112 Nearby 🌐 (Netherlands, off by default) · Markets 🌐 · Earth Live 🌐 · Launches 🌐 · Hacker News 🌐

**Read & learn**: Books 🌐 · Browser 🌐 · Ask Wiki 🌐 🤖 · Random Article 🌐 · On This Day 🌐 · Countries · History · Inventions · Dinosaurs · Solar System · Night Sky · Sun & Moon · Periodic Table · Math

**Survival**: Survival Guide · First Aid · Wild Edibles · Field Nav · Knots · Morse Code

## Games

**Board**: Chess · Draughts · Checkers · Backgammon (or Plakoto, Fevga) · Go 9×9 · Mill · Mancala (Kalah, Oware, Toguz Kumalak) · Royal Ur · Hnefatafl (Brandubh, Tablut, Copenhagen) · Tigers & Goats (or Alquerque) · Chinese Checkers (2 to 6 players) · Pachisi (with a partner) · Dominoes (Block, Draw, All Fives) · Reversi · Hex · Walls · Breakthrough · Konane · Four in a Row · Gomoku · Fox & Geese · Nim · Dots & Boxes · Sea Battle · Noughts 3D · Ult. Noughts · Noughts

**Action & fun**: Doom · Adventure 🤖 · Story Time 🤖 · Mini Golf (18 holes, pull back to aim) · Paper Racing (graph-paper racing against the tablet or friends) · Pen Skills (trace, mirror, perfect shapes, pen pressure, draw from memory) · Snake · Colour Echo · Life · Cell Rules · Fractals · Gear Draw · Pixel Art

## Cards

**Card games**: Hearts · Crazy Eights · Gin Rummy · Klaverjas (Rotterdam or Amsterdam rules) · Durak (throw-in or transfer) · Sevens · Whist (or Oh Hell) · Scopa (or Escoba)

**Solitaire**: Klondike · Spider · FreeCell · Yukon · Forty Thieves · Canfield · Baker's Dozen · Scorpion · Calculation · Beleaguered Castle · Streets & Alleys · Pyramid · Golf · TriPeaks · Accordion · Clock

**Casino & dice**: Blackjack · Hold'em · Video Poker · Roulette · Craps · Keno · Chuck-a-Luck · Liar's Dice · Yacht · Farkle · Pig

## Puzzles

**Number & grid**: Sudoku (tap a cell then a number, or write the number in the cell with the pen; scribble to clear) · Killer Sudoku · Sudoku Variants (Jigsaw, Kropki, Arrow, Diagonal, Even-Odd) · Kakuro · Calcudoku · Futoshiki · Skyscrapers · Nonograms · Binary · Hitori · Star Battle · Tents · Light Up · Bridges · Loop · Slant · Rectangles · Islands · Regions · Logic Grid · Mines

**Pen in puzzles** (Settings > Apps & games > Use the pen in games, `games.pen`; fingers always tap as usual, ink appears instantly): Killer Sudoku, Kakuro, Calcudoku, Futoshiki and Skyscrapers take a digit written in a cell (scribble or strike-through clears it; a dot selects; Calcudoku writes a note while Notes is on). Nonograms: a dot or filled-in scribble fills, a cross or line marks ×, the same mark again clears. Hitori: dot or scribble shades, cross circles. Star Battle: dot or scribble places a star, cross marks empty. Light Up: dot or scribble places a bulb, cross a dot. Tents: dot or scribble places a tent, cross a grass dot. Cryptogram: write the plain letter over a code letter (scribble clears). Hangman: write a letter anywhere on the gallows to guess it. Five Letters: write a letter on the board to type it (scribble or swipe left = backspace). Word Ladder: write letters into the input boxes (scribble clears a box).

**Spatial & colour**: Box Pusher · Traffic Jam · Pipes · Links · Water Sort · Maze · Lights Out · 2048 · Colour Clear · Flood Fill · Knight's Tour · Eight Queens · Hanoi · Slide Puzzle · Peg Solitaire · Mahjong · Code Breaker · Memory

## Words

**Word games**: Five Letters · Word Hive · Word Grid · Word Ladder · Jumble · Cryptogram · Word Chain · Ghost · Word Search · Hangman

**Quiz**: Trivia

Plus the built-ins on the home screen: Notes (pen), News, Weather, Calendar, Timer, Sudoku, Calculator, System.

Calendar: tap a day, then Add, to give it an event (title, all day or a time, optional yearly repeat). Events are stored in `data/calendar.json`; each month also has a pen notepad at the bottom, stored in `data/calendar_notes.json` (strokes as integer coordinates 0-1000 of the pad).

Flashcards: cards live in sets (Set: … › on the My cards deck). Every deck has Study (spaced repetition) and Quiz
(multiple choice: a card's back plus the backs of 3 other cards, shuffled; your own multiple-choice questions use
their own answers and show the explanation). On the phone page, Flashcards downloads your cards as `.txt` or
`.json` and uploads a Quizlet export or a text file:

```
# Set name                 starts a set (optional)
term<TAB>definition        or term,definition
? Question                 a multiple-choice card: the question,
* right answer             the right answer,
- wrong answer             1 to 5 wrong ones,
! explanation              and an optional explanation; a blank line ends it
```

Habits: Edit adds, renames, deletes and reorders habits (up to 12; `data/habits_list.json`).

Keyboard cursor: ◀ and ▶ (or the arrow keys of a keyboard) move the cursor; the line above the keyboard shows
where it is, and a tap there puts it on that spot.

**Notes to the reMarkable library**: the editor's **Send** button turns the note into a PDF (all pages, paper
template included, 264 ppi like the screen) and puts it in the library as "Note <title>". Sending again updates
the same document (the id is derived from the note). It appears the next time the stock UI starts. Offline test:
`rmshell --export-note <note dir> <out.pdf>`.

**Handwriting keyboard**: with Settings > Keyboard & input > Handwriting on, the keyboard gets a pen key. Write one
letter (or, after switching to 123, one digit), pause, and it is typed; swipe right for a space, left to delete.
Recognition is an offline $P point-cloud matcher (`qml/Handwriting.js`); `node rmshell/tools/hw_test.js` measures it.
