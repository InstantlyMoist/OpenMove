# Building from source

Everything is built for aarch64 Linux and runs on the stock OS. The launcher links against the
tablet's own Qt 6.10, which isn't in this repo: `scripts/sysroot.sh` copies it from your tablet.

## Build environment

Any aarch64 Linux with a compiler works. I use a [Lima](https://lima-vm.io) VM on an Apple
Silicon Mac:

```sh
limactl create --name rmbuild --vm-type vz template://ubuntu-24.04
limactl start rmbuild
limactl shell rmbuild sudo apt-get install -y g++ make cmake git patchelf qt6-base-dev qt6-declarative-dev qt6-websockets-dev
```

The scripts default to that VM. On a native aarch64 machine (a Raspberry Pi 5, an Ampere
server, Asahi Linux...) set `BUILD_VM=none`.

Lima mounts your home directory at the same path, so keep the repo under `~`.

## Steps

```sh
scripts/sysroot.sh          # copy the Qt libraries from your tablet into ./sysroot (gitignored)
rmshell/build.sh            # the launcher -> rmshell/rmshell
rmnews/build.sh             # news fetcher -> rmnews/rmnews (see rmnews/README.md)
rmdoom/build.sh             # Doom -> rmdoom/rmdoom (static)
rmgb/build.sh               # Game Boy (SameBoy core) -> rmgb/rmgb (static) + rmgb/boot/
scripts/build-llama.sh      # offline AI server -> rmllm/ (static, llama.cpp pinned in the script)
scripts/build-stockfish.sh  # chess engine -> stockfish/ (static, NNUE networks embedded)
scripts/deploy.sh           # copy to the tablet (also installs rmllm/ and stockfish/ when present)
scripts/fetch-models.sh     # AI models (~1.4 GB), downloaded and copied to the tablet
```

The two engine scripts only build; they need `cmake`, `make`, `g++` and `git` and keep their source
checkouts in `~/llama.cpp` and `~/Stockfish` (override with `LLAMA_SRC` / `SF_SRC`, and the pins with
`LLAMA_COMMIT` / `SF_TAG`). Both are statically linked, so the tablet's glibc doesn't matter.

The headers come from Ubuntu's Qt 6.4 while the libraries are the tablet's 6.10. That works
because the launcher only uses stable API and links with `--allow-shlib-undefined`, and the
binary's interpreter and rpath are patched to the tablet's.

## Without the tablet's libraries

`SYSROOT=system rmshell/build.sh` links against the build machine's own Qt 6 and a two-function
stand-in for reMarkable's `libqsgepaper.so` (`rmshell/stubs/`). The result runs on the tablet,
where the real library is loaded. This is how the GitHub workflow builds releases.

## Releases

1. Bump `VERSION` and add a section for it at the top of `CHANGELOG.md`.
2. Commit, then tag and push: `git tag v0.2.0 && git push origin main v0.2.0`.
3. The `build` workflow builds on an arm64 runner (including llama.cpp and Stockfish, with their
   source checkouts cached), runs `scripts/package.sh` and publishes the release with that
   version's changelog section as notes. The AI models are not in the bundle.

Every push to `main` also builds and keeps the bundle as a workflow artifact.

## Iterating on apps

QML doesn't need a rebuild:

```sh
scripts/deploy.sh qml       # copy the qml folder and restart the launcher
```

To open a page straight away, set `RMSHELL_PAGE` in `/home/root/rmshell/env`, e.g.
`RMSHELL_PAGE=app:ChessGame`, and restart the launcher.

A quick load check without touching the screen (catches QML errors, not behaviour: timers
don't run in this mode because the real launcher owns the display):

```sh
RMSHELL_PAGE=app:ChessGame QT_QPA_PLATFORM=offscreen timeout 6 /home/root/rmshell/rmshell 2>&1 | grep -E '\.qml|\.js'
```

Screenshot of what the screen shows: `kill -USR1 $(systemctl show -p MainPID --value rmshell)`,
then read `/tmp/rmshell.png`.

## Tests

The pure JavaScript libraries in `rmshell/qml/` (dates, holidays, Sudoku, chess, handwriting...)
have unit tests in `tests/`. They use Node's built-in test runner, so there are no packages to
install; CI runs Node 20:

```sh
node --test tests/
```

`tests/run.js` loads each library by dropping its `.pragma library` line and compiling the rest as a
CommonJS module. The GitHub workflow runs the same command before the build.

## Layout

```
rmshell/            launcher: C++ (Qt Quick on the epaper backend) + QML apps
  main.cpp sys.h      system bits: battery, light, files, config.json, sensors
  live.cpp            weather, AI-model feed, P2000 collector
  llm.cpp engine.cpp  local LLM server and Stockfish (UCI) bridges
  ink.cpp pen.cpp     pen input and the notes canvas
  doom.cpp            runs rmdoom and blits its frames
  qml/                every page and app, one file each (+ .js for logic)
  qml/rules/          the "?" rules sheet for each game
  units/              systemd services
rmnews/             RSS -> headlines.json + "The Daily Move" PDF
rmdoom/             doomgeneric with a framebuffer backend
scripts/            deploy, news, build and download helpers
docs/               you are here
```

## Screenshots

`scripts/shoot-all.sh <dir> [page ...]` renders pages offscreen on the tablet (software scene
graph, private copy of the build) and copies the PNGs back. It never touches the running launcher.
With no page names it renders every page. The hook behind it, for one-off use:

- `RMSHELL_SHOT=<file.png>` grabs the window after `RMSHELL_SHOT_DELAY` ms (default 1500) and quits.
- `RMSHELL_SHOT_COUNT=<n>` and `RMSHELL_SHOT_EVERY=<ms>` grab a series; put `%1` in the file name
  for the frame number. `ffmpeg` turns the frames into a GIF.
- The AI server stays off in screenshot mode unless `RMSHELL_SHOT_LLM=1` (that's how
  `docs/images/ai-chat.gif` was recorded). Set `RMSHELL_HOME` to a scratch folder so the run
  doesn't write into your real chat history.


## Test builds for chosen testers

To let a few people try a fix before it's released, put it on a branch named `fix/...`, `feat/...` or
`test/...` and push it:

    git checkout -b fix/pen-older-versions
    # ...commit the fix...
    git push -u origin fix/pen-older-versions

CI builds the branch and publishes it as the GitHub pre-release `test-fix-pen-older-versions` (every
push replaces it; pre-releases never show up as the normal update). Testers open
**Settings › Data & about › About › Try a test build...** and type the branch name,
`fix/pen-older-versions`. Their version then reads `<version>-fix-pen-older-versions`, and
**Check for updates** offers the normal release again to go back. Deleting the branch (or merging and
deleting it) takes the test build down. Testers need 0.7.1 or later for the button.

`scripts/test-build.sh` does the same from your own machine, for a branch with any name.
