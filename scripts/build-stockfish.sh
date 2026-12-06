#!/bin/sh
# Build Stockfish (GPL-3.0) as a static binary for the tablet and copy it over. Chess then gets 4 Stockfish levels.
. "$(dirname "$0")/common.sh"
set -e
TAG=${SF_TAG:-sf_17.1}
in_build "set -e; cd ~ && rm -rf Stockfish && git clone -q --depth 1 --branch $TAG https://github.com/official-stockfish/Stockfish.git
  cd Stockfish/src && make -j build ARCH=armv8-dotprod COMP=gcc EXTRALDFLAGS=-static >/dev/null 2>&1 && strip stockfish
  mkdir -p '$REPO/stockfish' && cp stockfish '$REPO/stockfish/' && cp ../Copying.txt '$REPO/stockfish/COPYING.txt'"
rm_ssh 'mkdir -p /home/root/rmshell/stockfish'
rm_ssh 'cat > /home/root/rmshell/stockfish/stockfish && chmod +x /home/root/rmshell/stockfish/stockfish' < "$REPO/stockfish/stockfish"
echo "Stockfish $TAG installed (about 80 MB, networks included)."
