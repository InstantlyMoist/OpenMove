# Credits and licences

OpenMove's own code is MIT (see [LICENSE](../LICENSE)). It builds on, downloads or talks to:

| Project | Used for | Licence |
|---|---|---|
| [Qt 6](https://www.qt.io) | the UI. The tablet's own copy, not redistributed | LGPL-3.0 |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | offline AI server, built by `scripts/build-llama.sh` and included in the release (licence in `rmllm/`) | MIT |
| [Qwen 2.5 Instruct](https://huggingface.co/Qwen) | the AI models (downloaded by `scripts/fetch-models.sh`) | Apache-2.0 |
| [Stockfish](https://stockfishchess.org) | chess engine, built by `scripts/build-stockfish.sh` and included in the release with its licence; source: [sf_17.1](https://github.com/official-stockfish/Stockfish/tree/sf_17.1) | GPL-3.0 |
| [Chromium](https://www.chromium.org) | optional Full page browsing: Debian's `chromium-headless-shell` in a separate download built by `scripts/build-chromium-rootfs.sh` (Debian trixie packages, with their licences in `/usr/share/doc` of that download) | BSD-3-Clause and others |
| [doomgeneric](https://github.com/ozkl/doomgeneric) | Doom engine, in `rmdoom/engine` | GPL-2.0 |
| [SameBoy](https://github.com/LIJI32/SameBoy) | Game Boy / Game Boy Color emulator core and its own boot ROMs, in `rmgb` (fetched and built by `rmgb/build.sh`) | MIT |
| [Freedoom](https://freedoom.github.io) | Doom game data (downloaded) | BSD-3-Clause |
| [DejaVu fonts](https://dejavu-fonts.github.io) | chess pieces, card suits and symbols | Bitstream Vera licence |
| Theme fonts: [Pixelify Sans](https://github.com/eifetx/Pixelify-Sans), [Silkscreen](https://github.com/googlefonts/silkscreen), [VT323](https://github.com/google/fonts/tree/main/ofl/vt323), [Fredoka](https://github.com/hafontia-zz/Fredoka), [Archivo Black](https://github.com/Omnibus-Type/ArchivoBlack), [Patrick Hand](https://github.com/google/fonts/tree/main/ofl/patrickhand), [Bangers](https://github.com/google/fonts/tree/main/ofl/bangers) | home screen themes, in `rmshell/qml/themes/*/fonts` with their licences | SIL OFL 1.1 |
| EB Garamond, Noto Sans | text. Already on the tablet | OFL-1.1 |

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
