#!/bin/sh
# Build rmgg (Gearsystem Game Gear core + rmshell front end) as a static aarch64 binary in the Lima VM.
# Fetches Gearsystem 3.9.27 (GPL-3.0, Ignacio Sanchez / drhelius) into the VM, checked against its SHA-256,
# and writes rmgg/rmgg and rmgg/LICENSE-Gearsystem.txt. Sources are the core files of the libretro build
# (platforms/libretro/Makefile.common) plus its emu2413 and miniz dependencies.
R=$(cd "$(dirname "$0")" && pwd)
V=3.9.27
SHA=48fa4417c957e5aa6d0064a59037296c6bdb90a5915bea0d5abdec8aca2bc276
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; S=/var/tmp/rmgg-gearsystem-'$V'; mkdir -p $S; cd $S
if [ ! -d src/src ]; then
  curl -sfL -o gs.tgz https://github.com/drhelius/Gearsystem/archive/refs/tags/'$V'.tar.gz
  echo "'$SHA'  gs.tgz" | sha256sum -c -
  rm -rf src; mkdir src; tar xzf gs.tgz -C src --strip-components=1
fi
cd $S/src
FILES=$(sed -n "/SOURCES_CXX/,/^$/p" platforms/libretro/Makefile.common | grep -o "SOURCE_DIR)/[^ ]*\.cpp" | sed "s|SOURCE_DIR)/|src/|")
FILES="$FILES src/audio/emu2413/emu2413.c platforms/shared/dependencies/miniz/miniz.c"
mkdir -p $S/obj; cd $S/obj; rm -f *.o
for f in $FILES; do echo "$f"; done | xargs -P 8 -I{} sh -c "case {} in *.c) CC=gcc;; *) CC=g++;; esac; \$CC -O2 -std=gnu++17 -DMINIZ_NO_TIME -w -c $S/src/{} -I$S/src/src -I$S/src/src/audio -I$S/src/src/audio/emu2413 -I$S/src/platforms/shared/dependencies/miniz -o \$(echo {} | tr / _).o"
g++ -O2 -std=gnu++17 -static -DMINIZ_NO_TIME -w -I$S/src/src -I$S/src/src/audio -I$S/src/platforms/shared/dependencies/miniz "'$R'/rmgg.cpp" *.o -lm -o rmgg
test -s rmgg; cp rmgg "'$R'/"; cp $S/src/LICENSE "'$R'/LICENSE-Gearsystem.txt"
echo BUILD_OK'
