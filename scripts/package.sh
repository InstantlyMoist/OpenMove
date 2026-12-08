#!/bin/sh
# Bundle a release: the built binaries plus everything deploy.sh needs, laid out like the repo.
#   scripts/package.sh            -> dist/openmove-<VERSION>-aarch64.tar.gz (+ .sha256)
# Build first (rmshell/build.sh, rmnews/build.sh, rmdoom/build.sh, rmgb/build.sh, scripts/build-llama.sh,
# scripts/build-stockfish.sh). The last two are optional: they are bundled when built.
set -e
cd "$(dirname "$0")/.."
V=$(cat VERSION)
N=openmove-$V-aarch64
for f in rmshell/rmshell rmshell/rmreturn rmnews/rmnews rmdoom/rmdoom rmgb/rmgb; do
  [ -x "$f" ] || { echo "missing $f: build it first"; exit 1; }
done
rm -rf "dist/$N"; mkdir -p "dist/$N"
cp -r README.md LICENSE VERSION CHANGELOG.md docs "dist/$N/"
mkdir -p "dist/$N/scripts" "dist/$N/rmshell" "dist/$N/rmnews" "dist/$N/rmdoom"
cp scripts/common.sh scripts/deploy.sh scripts/repair.sh scripts/news.sh scripts/fetch-models.sh scripts/fetch-freedoom.sh "dist/$N/scripts/"
cp -r rmshell/rmshell rmshell/rmreturn rmshell/qml rmshell/units rmshell/install.sh rmshell/uninstall.sh rmshell/etcsync.sh rmshell/onupdate.sh rmshell/self-update.sh rmshell/chromium-run.sh rmshell/audio-run.sh \
      rmshell/ai.conf rmshell/config.example.json rmshell/p2000.conf.example "dist/$N/rmshell/"
cp -r rmnews/rmnews rmnews/units rmnews/install.sh rmnews/uninstall.sh rmnews/feeds rmnews/feeds.conf "dist/$N/rmnews/"
cp rmdoom/rmdoom "dist/$N/rmdoom/"
mkdir -p "dist/$N/rmgb/boot"; cp rmgb/rmgb rmgb/LICENSE-SameBoy.txt "dist/$N/rmgb/"; cp rmgb/boot/dmg_boot.bin rmgb/boot/cgb_boot.bin "dist/$N/rmgb/boot/"
# NES, Game Gear, text adventure and comics/PDF helpers, when built (rmnes, rmgg, rmif, rmdoc build.sh)
if [ -x rmnes/rmnes ]; then mkdir -p "dist/$N/rmnes"; for f in rmnes LICENSE-agnes.txt; do [ -f rmnes/$f ] && cp rmnes/$f "dist/$N/rmnes/"; done; fi
if [ -x rmgg/rmgg ]; then mkdir -p "dist/$N/rmgg"; for f in rmgg LICENSE-Gearsystem.txt; do [ -f rmgg/$f ] && cp rmgg/$f "dist/$N/rmgg/"; done; fi
if [ -x rmif/dfrotz ]; then mkdir -p "dist/$N/rmif"; for f in dfrotz LICENSE-Frotz.txt; do [ -f rmif/$f ] && cp rmif/$f "dist/$N/rmif/"; done; fi
if [ -x rmdoc/rmdoc ]; then mkdir -p "dist/$N/rmdoc"; for f in rmdoc bsdtar mutool LICENSE-libarchive.txt LICENSE-MuPDF.txt; do [ -f rmdoc/$f ] && cp rmdoc/$f "dist/$N/rmdoc/"; done; fi
# offline AI runtime (MIT) and Stockfish (GPL-3.0, with its licence and a source pointer), when built
if [ -x rmllm/llama-server ]; then
  mkdir -p "dist/$N/rmllm"; cp rmllm/llama-server rmllm/llama-bench rmllm/LICENSE-llama.cpp.txt "dist/$N/rmllm/"
fi
if [ -x stockfish/stockfish ]; then
  mkdir -p "dist/$N/stockfish"; cp stockfish/stockfish stockfish/COPYING.txt stockfish/SOURCE.txt "dist/$N/stockfish/"
fi
# DejaVu Sans for the chess pieces and symbols (the tablet-side installer copies it when missing)
mkdir -p "dist/$N/fonts"
if [ ! -s dist/DejaVuSans.ttf ]; then
  T=$(mktemp -d)
  curl -sfL -o "$T/dv.tar.bz2" https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/dejavu-fonts-ttf-2.37.tar.bz2
  tar xjf "$T/dv.tar.bz2" -C "$T"
  cp "$T/dejavu-fonts-ttf-2.37/ttf/DejaVuSans.ttf" dist/DejaVuSans.ttf; cp "$T/dejavu-fonts-ttf-2.37/LICENSE" dist/DejaVu-LICENSE
  rm -rf "$T"
fi
cp dist/DejaVuSans.ttf "dist/$N/fonts/"; cp dist/DejaVu-LICENSE "dist/$N/fonts/"
tar czf "dist/$N.tar.gz" -C dist "$N"
( cd dist && sha256sum "$N.tar.gz" > "$N.tar.gz.sha256" 2>/dev/null || shasum -a 256 "$N.tar.gz" > "$N.tar.gz.sha256" )
echo "dist/$N.tar.gz"
