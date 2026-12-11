#!/bin/sh
# Builds booktext.cpp alone (QtCore + zlib) and checks every tests/fixtures/booktext/NAME.{txt,epub} against NAME.out.
# Runs in the Lima VM "rmbuild" (BUILD_VM=none: right here, needs g++ and Qt 6 headers).
R=$(cd "$(dirname "$0")/.." && pwd)
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -e; Q=/usr/include/aarch64-linux-gnu/qt6; B=$(mktemp -d); cd $B
g++ -O1 -fPIC -std=c++17 -I'"$R"'/rmshell -I$Q -I$Q/QtCore '"$R"'/rmshell/booktext.cpp '"$R"'/tests/booktext-main.cpp -o bt -lQt6Core -lz
fail=0; n=0
for f in '"$R"'/tests/fixtures/booktext/*.txt '"$R"'/tests/fixtures/booktext/*.epub; do
  [ -e "$f" ] || continue; n=$((n+1)); base=${f%.*}
  ./bt "${f##*.}" "$f" > out.txt
  if diff -u "$base.out" out.txt > d.txt; then echo "ok   ${base##*/}"; else echo "FAIL ${base##*/}"; cat d.txt; fail=1; fi
done
echo "$n cases"; rm -rf $B; exit $fail'
