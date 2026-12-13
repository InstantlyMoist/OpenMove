# Languages

OpenMove's text comes in any language that has a language file. Pick one in **Settings › Language**.

## How it works

Each language is one JSON file named after its language code, in `rmshell/qml/i18n/`:

```json
{
 "_name": "Nederlands",
 "Settings": "Instellingen",
 "Battery %1%": "Accu %1%",
 "You win by %1 points": "Je wint met %1 punten"
}
```

- The key is the English text, the value its translation. Anything missing stays English, so a half-done file still works.
- `%1`, `%2`… are filled in with numbers or names. Keep every `%n` of the key in the translation; the order may change.
- Keys starting with `_` are not text: `_name` is the name shown in Settings.
- A key ending in `##something` (`"Check##poker"`) is a word with a context; translate the word, leave out the `##` part.
- Dates (day and month names) follow the language by themselves.

Things that come from elsewhere stay as they are: news, Wikipedia, books, Doom, emulator games, and the word lists and
questions of word games and quizzes.

## Adding a language

1. Copy `rmshell/qml/i18n/en.json` to `<code>.json`, for example `it.json` (codes: ISO 639-1).
2. Set `_name` to the language's own name (`"Italiano"`) and translate the values. Delete `_note`.
3. Check it: `node scripts/i18n.js check` lists missing keys and any `%n` that got lost.
4. On the tablet, put the file in `/home/root/rmshell/i18n/` (your own languages folder; a file there wins over the
   included one with the same code) and restart the launcher. It shows up in Settings › Language.

Pull requests with new or better languages are welcome.

## Word games

The word games (Five Letters, Ghost, Word Hive, Word Grid, Word Ladder, Word Chain, Typing, Tessera) check words
against a word list. English uses `rmshell/qml/words/enable1.txt`. A language with `words/<code>.txt` uses that
instead; French ships with `fr.txt` (all valid words, accents removed: é is e) and `fr-common.txt` (everyday words),
built by `scripts/build-french-words.sh`. Hangman, Word Search, Jumble, Cryptogram, Five Letters' answers and
Typing's passages have French texts too. Words are typed without accents.

To add your own list for another language, put `words-<code>.txt` (one lowercase a-z word per line) and optionally
`words-<code>-common.txt` next to your language file in `/home/root/rmshell/i18n/`. Games without their own texts
for that language (Hangman, Jumble, Five Letters answers…) keep using English words for those.

The crossword has French grids too, with definitions from the Wiktionnaire. Their clues are built by
`scripts/extract-wiktionary-clues.py` (reduces the kaikki.org French Wiktionary extract) and
`scripts/build-french-crossword.sh`.

## For developers

- In QML, wrap text the user sees in `root.t("English text")`; with values: `root.t("%1 of %2", done, total)`.
  Whole sentences, never fragments glued together.
- Strings made in a `.pragma library` JavaScript file can't call `root.t`. Wrap them where QML shows them
  (`text: root.t(Lib.status(g))`) and list them in a comment next to where they're made: `// t: "Draw by repetition"`, or
  with values as a template: `// t: "You win by %1 points"`. The finished English sentence is matched against templates.
- One English word that needs two translations (poker "Check" isn't a puzzle's "Check") gets a context after `##`:
  `root.t("Check##poker")`. English shows "Check"; translators see the context; translations leave it out.
- Dates: `root.fmtDate(date, "dddd d MMMM")` instead of `Qt.formatDate`.
- After adding text, run `node scripts/i18n.js extract` to update `en.json`; `node scripts/i18n.js missing nl` prints what
  a language still needs.
