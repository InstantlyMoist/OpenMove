#!/bin/sh
# Builds browserparse.cpp alone (QtCore only) and runs it: tests/browser-parse.sh [--full] [--search] [--base URL] /abs/path/file.html
# Runs in the Lima VM "rmbuild" (BUILD_VM=none: right here, needs g++ and Qt 6 headers). Same output as `rmshell --browser-parse`.
R=$(cd "$(dirname "$0")/.." && pwd)
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
ARGS=""; for a in "$@"; do ARGS="$ARGS '$a'"; done
$RUN 'set -e; Q=/usr/include/aarch64-linux-gnu/qt6; B=$(mktemp -d); cd $B
g++ -O1 -fPIC -std=c++17 -I'"$R"'/rmshell -I$Q -I$Q/QtCore '"$R"'/rmshell/browserparse.cpp '"$R"'/tests/browser-parse-main.cpp -o bp -lQt6Core
./bp'"$ARGS"'; rm -rf $B'
