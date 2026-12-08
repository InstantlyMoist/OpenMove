#!/bin/sh
# Build dfrotz (Frotz 2.55, "dumb" terminal interface, GPL-2.0-or-later) as a static aarch64 binary in the Lima VM.
# Frotz is the Z-machine interpreter behind the Text Adventures app (rmshell/qml/TextAdventures.qml).
# Output in rmif/: dfrotz (the binary, ships as <home>/if/dfrotz), LICENSE-Frotz.txt (GPL-2.0 text from the source).
# Source: https://gitlab.com/DavidGriffith/frotz (tag 2.55), checked against the SHA-256 below.
R=$(cd "$(dirname "$0")" && pwd)
V=2.55
SHA=a8c4c4d79a2aa9b39e0efbbd3e0803f1dc5ef36f75f2c2945e295d190575eb09
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; S=/var/tmp/rmif-frotz-'$V'; mkdir -p $S; cd $S
if [ ! -f frotz-'$V'.tar.gz ]; then curl -sfL -o frotz-'$V'.tar.gz https://gitlab.com/DavidGriffith/frotz/-/archive/'$V'/frotz-'$V'.tar.gz; fi
echo "'$SHA'  frotz-'$V'.tar.gz" | sha256sum -c -
rm -rf frotz-'$V'; tar xzf frotz-'$V'.tar.gz
make -C frotz-'$V' clean >/dev/null 2>&1 || true
make -C frotz-'$V' dumb LDFLAGS=-static -j4 >/dev/null
test -s frotz-'$V'/dfrotz
file frotz-'$V'/dfrotz | grep -q "ARM aarch64" && file frotz-'$V'/dfrotz | grep -q statically
cp frotz-'$V'/dfrotz "'$R'/dfrotz"
cp frotz-'$V'/COPYING "'$R'/LICENSE-Frotz.txt"
echo BUILD_OK'
