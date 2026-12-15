#!/bin/sh
# Render views of a built pack to PNG with MapView's own drawing code (Qt offscreen, in the Lima VM "rmbuild").
#   sh scripts/render-map-test.sh <pack-dir> <out-prefix> <lon> <lat> <zoom> [<zoom> ...]
# e.g. sh scripts/render-map-test.sh /tmp/maps/nl /tmp/nl 4.9 52.37 9 12 16
# Both paths are as the VM sees them (the VM sees the repo but not every host folder; /var/tmp works). Prints paint times per view.
set -eu
R=$(cd "$(dirname "$0")/.." && pwd)
PACK=$1; PREFIX=$2; shift 2
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eu
Q=/usr/include/aarch64-linux-gnu/qt6; INC="-I'"$R"'/rmshell -I$Q -I$Q/QtCore -I$Q/QtGui -I$Q/QtQuick -I$Q/QtQml"
B=$(mktemp -d); cd $B
/usr/lib/qt6/libexec/moc '"$R"'/rmshell/mapview.h -o moc_mapview.cpp
g++ -O2 -fPIE -std=c++17 $INC '"$R"'/rmshell/mapview.cpp '"$R"'/rmshell/mapsforge.cpp '"$R"'/rmshell/tools/maprender.cpp moc_mapview.cpp -o maprender -lQt6Core -lQt6Gui -lQt6Quick -lQt6Qml -lz -pthread
T=; [ -x /usr/bin/time ] && T="/usr/bin/time -f PEAK_RSS_KB=%M,%es"
MAPRENDER_QUERY="'"${MAPRENDER_QUERY:-}"'" MAPVIEW_PROFILE="'"${MAPVIEW_PROFILE:-}"'" QT_QPA_PLATFORM=offscreen $T ./maprender "'"$PACK"'" "'"$PREFIX"'" '"$*"'
rm -rf $B'
