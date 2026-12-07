#!/bin/sh
# Build rmgb (SameBoy core + rmshell front end) as a static aarch64 binary in the Lima VM.
# Fetches SameBoy v1.0.5 (MIT) and its own open-source boot ROMs (from the release's Windows build, checked against
# the release's SHA2-256SUMS) into rmgb/: rmgb, boot/dmg_boot.bin, boot/cgb_boot.bin, LICENSE-SameBoy.txt.
R=$(cd "$(dirname "$0")" && pwd)
V=1.0.5
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; S=/var/tmp/rmgb-sameboy-'$V'; mkdir -p $S; cd $S
if [ ! -f SameBoy-'$V'/build/lib/libsameboy.a ]; then
  curl -sfL https://github.com/LIJI32/SameBoy/archive/refs/tags/v'$V'.tar.gz | tar xz
  make -C SameBoy-'$V' lib CONF=release -j4 >/dev/null
fi
if [ ! -f win/cgb_boot.bin ]; then
  curl -sfLO https://github.com/LIJI32/SameBoy/releases/download/v'$V'/sameboy_winsdl_v'$V'.zip
  curl -sfLO https://github.com/LIJI32/SameBoy/releases/download/v'$V'/SHA2-256SUMS
  grep winsdl SHA2-256SUMS | sha256sum -c - >/dev/null
  rm -rf win; unzip -q -o sameboy_winsdl_v'$V'.zip -d win
fi
gcc -O2 -static -std=gnu11 -I SameBoy-'$V' "'$R'/rmgb.c" SameBoy-'$V'/build/lib/libsameboy.a -lm -o rmgb
test -s rmgb; cp rmgb "'$R'/"
mkdir -p "'$R'/boot"; cp win/dmg_boot.bin win/cgb_boot.bin "'$R'/boot/"
cp SameBoy-'$V'/LICENSE "'$R'/LICENSE-SameBoy.txt"
echo BUILD_OK'
