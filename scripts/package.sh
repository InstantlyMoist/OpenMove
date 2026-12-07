#!/bin/sh
# Bundle a release: the built binaries plus everything deploy.sh needs, laid out like the repo.
#   scripts/package.sh            -> dist/openmove-<VERSION>-aarch64.tar.gz (+ .sha256)
# Build first (rmshell/build.sh, rmnews/build.sh, rmdoom/build.sh).
set -e
cd "$(dirname "$0")/.."
V=$(cat VERSION)
N=openmove-$V-aarch64
for f in rmshell/rmshell rmshell/rmreturn rmnews/rmnews rmdoom/rmdoom; do
  [ -x "$f" ] || { echo "missing $f: build it first"; exit 1; }
done
rm -rf "dist/$N"; mkdir -p "dist/$N"
cp -r README.md LICENSE VERSION CHANGELOG.md docs "dist/$N/"
mkdir -p "dist/$N/scripts" "dist/$N/rmshell" "dist/$N/rmnews" "dist/$N/rmdoom"
cp scripts/common.sh scripts/deploy.sh scripts/repair.sh scripts/news.sh scripts/fetch-models.sh scripts/fetch-freedoom.sh "dist/$N/scripts/"
cp -r rmshell/rmshell rmshell/rmreturn rmshell/qml rmshell/units rmshell/install.sh rmshell/uninstall.sh rmshell/etcsync.sh rmshell/onupdate.sh \
      rmshell/ai.conf rmshell/config.example.json rmshell/p2000.conf.example "dist/$N/rmshell/"
cp -r rmnews/rmnews rmnews/units rmnews/install.sh rmnews/uninstall.sh rmnews/feeds rmnews/feeds.conf "dist/$N/rmnews/"
cp rmdoom/rmdoom "dist/$N/rmdoom/"
tar czf "dist/$N.tar.gz" -C dist "$N"
( cd dist && sha256sum "$N.tar.gz" > "$N.tar.gz.sha256" 2>/dev/null || shasum -a 256 "$N.tar.gz" > "$N.tar.gz.sha256" )
echo "dist/$N.tar.gz"
