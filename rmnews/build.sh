#!/bin/sh
# Build rmnews (QtNetwork + QPdfWriter). Same environment and SYSROOT options as rmshell/build.sh.
R=$(cd "$(dirname "$0")" && pwd)
V=${SYSROOT:-$R/../sysroot/usr/lib}; [ "$V" = system ] || [ -d "$V" ] || V=/srv/rootfs/opt/vendor/usr/lib
[ "$V" = system ] || [ -d "$V" ] || V=system
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; V='"$V"'; Q=/usr/include/aarch64-linux-gnu/qt6
L="-L$V -Wl,--allow-shlib-undefined"; [ "$V" = system ] && L=""
cd "'"$R"'"
g++ -O2 -std=c++17 -I$Q -I$Q/QtCore -I$Q/QtGui -I$Q/QtNetwork $L rmnews.cpp -o rmnews -lQt6Core -lQt6Gui -lQt6Network
patchelf --set-interpreter /lib/ld-linux-aarch64.so.1 --remove-rpath rmnews
echo BUILD_OK'
