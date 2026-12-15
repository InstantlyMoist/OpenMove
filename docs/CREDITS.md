# Credits and licences

OpenMove's own code is MIT (see [LICENSE](../LICENSE)). It builds on, downloads or talks to:

| Project | Used for | Licence |
|---|---|---|
| [Qt 6](https://www.qt.io) | the UI. The tablet's own copy, not redistributed | LGPL-3.0 |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | offline AI server, built by `scripts/build-llama.sh` and included in the release (licence in `rmllm/`) | MIT |
| [Qwen 2.5 Instruct](https://huggingface.co/Qwen) | the AI models (downloaded by `scripts/fetch-models.sh`) | Apache-2.0 |
| [Gemma 4 E2B](https://huggingface.co/google/gemma-4-E2B-it-qat-q4_0-gguf) | the optional Best AI model (`scripts/fetch-models.sh --best`) | [Gemma terms](https://ai.google.dev/gemma/terms) |
| [Stockfish](https://stockfishchess.org) | chess engine, built by `scripts/build-stockfish.sh` and included in the release with its licence; source: [sf_17.1](https://github.com/official-stockfish/Stockfish/tree/sf_17.1) | GPL-3.0 |
| [Chromium](https://www.chromium.org) | optional Full page browsing: Debian's `chromium-headless-shell` in a separate download built by `scripts/build-chromium-rootfs.sh` (Debian trixie packages, with their licences in `/usr/share/doc` of that download) | BSD-3-Clause and others |
| [doomgeneric](https://github.com/ozkl/doomgeneric) | Doom engine, in `rmdoom/engine` | GPL-2.0 |
| [SameBoy](https://github.com/LIJI32/SameBoy) | Game Boy / Game Boy Color emulator core and its own boot ROMs, in `rmgb` (fetched and built by `rmgb/build.sh`) | MIT |
| [agnes](https://github.com/kgabis/agnes) | NES emulator core, in `rmnes` (fetched and built by `rmnes/build.sh`) | MIT |
| [Gearsystem](https://github.com/drhelius/Gearsystem) | Game Gear emulator core, in `rmgg` (fetched and built by `rmgg/build.sh`; source: release 3.9.27) | GPL-3.0 |
| [Frotz](https://gitlab.com/DavidGriffith/frotz) (dfrotz) | Z-machine interpreter for Text Adventures, in `rmif` | GPL-2.0-or-later |
| [libarchive](https://www.libarchive.org) (bsdtar) | opening CBZ, CBR and CB7 comics, in `rmdoc` | BSD-2-Clause |
| [MuPDF](https://mupdf.com) (mutool) | drawing PDF pages for Comics and Sheet Music, a separate program in `rmdoc` (source: 1.24.10) | AGPL-3.0 |
| [Kiwix](https://kiwix.org) (kiwix-serve) | Offline Wikipedia, downloaded on the tablet when you install it | GPL-3.0 |
| [Wikipedia](https://www.wikipedia.org) via Kiwix ZIM files | Offline Wikipedia articles (downloaded) | CC BY-SA |
| [OpenStreetMap](https://www.openstreetmap.org/copyright) via [Geofabrik](https://download.geofabrik.de) | Maps: © OpenStreetMap contributors | ODbL 1.0 |
| [Princeton WordNet](https://wordnet.princeton.edu) | Crossword clues (3.0) and the Books dictionary (3.1), in `rmshell/qml/CrosswordClues.js`, `CrosswordBank.js` and `rmshell/qml/dict/` | WordNet licence |
| [Lichess puzzle database](https://database.lichess.org) | Chess Puzzles, picked by `scripts/build-chess-puzzles.sh` | CC0 1.0 |
| [ENABLE word list](https://github.com/dolph/dictionary) | Tessera word checks, `rmshell/qml/words/enable1.txt` | Public domain |
| [an-array-of-french-words](https://github.com/words/an-array-of-french-words) | French word games, `rmshell/qml/words/fr.txt` (accents removed) | MIT |
| [FrequencyWords](https://github.com/hermitdave/FrequencyWords) (French, 2018) | everyday French words, `words/fr-common.txt`, `FiveLettersFr.js` | MIT |
| [French-Wordlist](https://github.com/Taknok/French-Wordlist) | keeps English and slang out of the French Five Letters answers | MIT |
| [Wiktionnaire](https://fr.wiktionary.org) via [kaikki.org](https://kaikki.org/frwiktionary/) (wiktextract) | French crossword clues, in `rmshell/qml/CrosswordCluesFr.js` and `CrosswordBankFr.js` | CC BY-SA 4.0 |
| [Freedoom](https://freedoom.github.io) | Doom game data (downloaded) | BSD-3-Clause |
| [DejaVu fonts](https://dejavu-fonts.github.io) | chess pieces, card suits and symbols | Bitstream Vera licence |
| Theme fonts: [Pixelify Sans](https://github.com/eifetx/Pixelify-Sans), [Silkscreen](https://github.com/googlefonts/silkscreen), [VT323](https://github.com/google/fonts/tree/main/ofl/vt323), [Fredoka](https://github.com/hafontia-zz/Fredoka), [Archivo Black](https://github.com/Omnibus-Type/ArchivoBlack), [Patrick Hand](https://github.com/google/fonts/tree/main/ofl/patrickhand), [Bangers](https://github.com/google/fonts/tree/main/ofl/bangers), [Audiowide](https://github.com/google/fonts/tree/main/ofl/audiowide), [Gloock](https://github.com/google/fonts/tree/main/ofl/gloock) | home screen themes, in `rmshell/qml/themes/*/fonts` with their licences | SIL OFL 1.1 |
| EB Garamond, Noto Sans | text. Already on the tablet | OFL-1.1 |
| Included fonts: [Literata](https://github.com/google/fonts/tree/main/ofl/literata), [Lora](https://github.com/google/fonts/tree/main/ofl/lora), [Source Serif 4](https://github.com/google/fonts/tree/main/ofl/sourceserif4), [Libre Baskerville](https://github.com/google/fonts/tree/main/ofl/librebaskerville), [Playfair Display](https://github.com/google/fonts/tree/main/ofl/playfairdisplay), [Inter](https://github.com/google/fonts/tree/main/ofl/inter), [Atkinson Hyperlegible](https://github.com/google/fonts/tree/main/ofl/atkinsonhyperlegible), [IBM Plex Sans](https://github.com/google/fonts/tree/main/ofl/ibmplexsans), [Lexend](https://github.com/google/fonts/tree/main/ofl/lexend), [JetBrains Mono](https://github.com/google/fonts/tree/main/ofl/jetbrainsmono) | Settings › Fonts, in `rmshell/qml/fonts` with their licences | SIL OFL 1.1 |

Sample songs (downloaded on request by Music › Get free songs, not bundled; list in `rmshell/qml/MusicSamples.js`):

| Song | Artist | Source | Licence |
|---|---|---|---|
| Goldberg Variations: Aria | J.S. Bach, played by Kimiko Ishizaka | [The Open Goldberg Variations](https://archive.org/details/OpenGoldbergVariations) | CC0 1.0 |
| Fantaisie-Impromptu, Op. 66 | Frédéric Chopin, Musopen | [Musopen Chopin collection](https://archive.org/details/musopen-chopin) | CC0 1.0 |
| Maple Leaf Rag | Scott Joplin, recorded by Zachary Brewster-Geisz | [archive.org](https://archive.org/details/MapleLeafRag) | Public domain |
| Backbay Lounge, Hustle, Surf Shimmy, Voxel Revolution, Ether Vox, Carefree | Kevin MacLeod | [incompetech.com](https://incompetech.com) | [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/): "<title>" Kevin MacLeod (incompetech.com), Licensed under Creative Commons: By Attribution 4.0 License |

Online services (only contacted when you open the app that uses them):
[Radio Browser](https://www.radio-browser.info) (Radio station directory; the stations themselves stream from their own servers),
[Open-Meteo](https://open-meteo.com) (weather, air quality, geocoding),
[Wikipedia](https://www.wikipedia.org) (Ask Wiki, Random Article, On This Day),
[Project Gutenberg](https://www.gutenberg.org) (Books), [CoinGecko](https://www.coingecko.com) (Markets),
[USGS](https://earthquake.usgs.gov) and Open Notify (Earth Live), The Space Devs (Launches),
Hacker News, Hugging Face and OpenRouter (new models panel), Buienradar (rain radar in the
Netherlands), P2000 feeds (112 Nearby) and whatever news feeds you configure.

Most of the 150-odd apps and their rules sheets were written with the help of AI coding tools
and then tested on the device. The survival, first-aid and edible-plant
guides are general reference only. They haven't been checked by experts, so **don't bet your
life on them**.

reMarkable and Paper Pro are trademarks of reMarkable AS. OpenMove isn't affiliated with or
endorsed by reMarkable.

### Free Game Boy games (downloaded on request, not bundled)

| Game | Author | Licence | Source |
|---|---|---|---|
| Libbet and the Magic Floor | Damian Yerrick | zlib | https://github.com/pinobatch/libbet |
| µCity | Antonio Niño Díaz | GPL-3.0 (source: the link) | https://github.com/AntonioND/ucity |

Free games and comics downloaded on request (not bundled): Robot Finds Kitten (zlib), Concentration Room and Thwaite
(GPL-3.0), All Pads (zlib), all by Damian Yerrick ([pinobatch](https://github.com/pinobatch)); Curses by Graham Nelson
(free to share unmodified, from the IF Archive); Little Nemo by Winsor McCay and Barney Baxter (public domain, from the
Internet Archive). Recipes, Delve, Go problems, party word lists, handwriting model strokes and the other new game
content are original to OpenMove.
