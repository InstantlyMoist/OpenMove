#!/bin/sh
# Build Stockfish (GPL-3.0) as a static binary for the tablet into stockfish/ (the NNUE networks are
# embedded in the binary). Only builds: scripts/deploy.sh copies it to the tablet.
# BUILD_VM=none builds on this machine (needs make, g++, git). Source: ${SF_SRC:-~/Stockfish}.
. "$(dirname "$0")/common.sh"
set -e
TAG=${SF_TAG:-sf_17.1}
in_build "set -e; S=\${SF_SRC:-\$HOME/Stockfish}
  [ -f \"\$S/.tag\" ] && [ \"\$(cat \"\$S/.tag\")\" = $TAG ] || { rm -rf \"\$S\"; git -c advice.detachedHead=false clone -q --depth 1 --branch $TAG https://github.com/official-stockfish/Stockfish.git \"\$S\"; echo $TAG > \"\$S/.tag\"; }
  cd \"\$S/src\" && make clean >/dev/null 2>&1 || true
  make -j\$(nproc) build ARCH=armv8-dotprod COMP=gcc EXTRALDFLAGS=-static > build.log 2>&1 || { tail -40 build.log; exit 1; }
  strip stockfish
  mkdir -p '$REPO/stockfish' && cp stockfish '$REPO/stockfish/' && cp ../Copying.txt '$REPO/stockfish/COPYING.txt'
  printf 'Stockfish $TAG, GPL-3.0. Source: https://github.com/official-stockfish/Stockfish/tree/$TAG\n' > '$REPO/stockfish/SOURCE.txt'
  echo \"Stockfish $TAG -> $REPO/stockfish\""
echo "Next: scripts/deploy.sh (installs it)"
