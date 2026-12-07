#!/bin/sh
# Build the launcher (rmshell) and the three-finger watcher (rmreturn) for the tablet.
#   Needs an aarch64 Linux with g++, patchelf and Qt 6 headers (Ubuntu 24.04: qt6-base-dev qt6-declarative-dev).
#   By default it runs in the Lima VM "rmbuild" (BUILD_VM=none: build right here).
#   Libraries to link against, in order of preference:
#     SYSROOT=/path/to/usr/lib   or ../sysroot/usr/lib (scripts/sysroot.sh): the tablet's own Qt 6.10
#     SYSROOT=system             the build machine's Qt plus a stand-in for libqsgepaper (CI/releases)
R=$(cd "$(dirname "$0")" && pwd)
V=${SYSROOT:-$R/../sysroot/usr/lib}; [ "$V" = system ] || [ -d "$V" ] || V=/srv/rootfs/opt/vendor/usr/lib
[ "$V" = system ] || [ -d "$V" ] || V=system
VER=$(cat "$R/../VERSION" 2>/dev/null || echo dev)
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; V='"$V"'; Q=/usr/include/aarch64-linux-gnu/qt6; INC="-I. -I$Q -I$Q/QtCore -I$Q/QtGui -I$Q/QtQuick -I$Q/QtQml -I$Q/QtNetwork"
rm -rf /tmp/rmshell; mkdir -p /tmp/rmshell; cd /tmp/rmshell; cp "'$R'"/{main.cpp,sys.h,live.h,live.cpp,ink.h,ink.cpp,epfb.h,pen.h,pen.cpp,doom.h,doom.cpp,llm.h,llm.cpp,engine.h,engine.cpp,web.h,web.cpp} .
if [ "$V" = system ]; then
  mkdir -p stubs; cp "'$R'"/stubs/qsgepaper.cpp stubs/
  g++ -O2 -fPIC -shared -std=c++17 $INC stubs/qsgepaper.cpp -o libqsgepaper.so -Wl,-soname,libqsgepaper.so -lQt6Core
  LIBS="-L. -l:libqsgepaper.so"
else
  LIBS="-L$V -L$V/plugins/scenegraph -Wl,--allow-shlib-undefined -l:libqsgepaper.so"
fi
for h in sys live ink doom llm engine web; do /usr/lib/qt6/libexec/moc $h.h -o moc_$h.cpp; done
g++ -O2 -Wall -Wextra -fPIE -std=c++17 -DOPENMOVE_VERSION="\"'"$VER"'\"" $INC main.cpp live.cpp ink.cpp pen.cpp doom.cpp llm.cpp engine.cpp web.cpp moc_web.cpp moc_engine.cpp moc_sys.cpp moc_doom.cpp moc_llm.cpp moc_live.cpp moc_ink.cpp -o rmshell $LIBS -lQt6Core -lQt6Gui -lQt6Quick -lQt6Qml -lQt6Network -lz 2>&1 | grep -E "error|warning" || true
test -s rmshell
patchelf --set-interpreter /lib/ld-linux-aarch64.so.1 --force-rpath --set-rpath /usr/lib/plugins/scenegraph rmshell
cp rmshell "'$R'/"
gcc -O2 -static -Wall "'$R'"/rmreturn.c -o "'$R'"/rmreturn   # three-finger hold watcher (plain C, static)
echo BUILD_OK'
