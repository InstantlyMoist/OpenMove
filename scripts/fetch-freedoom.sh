#!/bin/sh
# Doom needs game data. Freedoom is a free (BSD-licensed) replacement for the original episodes.
# Own the original game? Copy DOOM1.WAD / DOOM.WAD to /home/root/rmshell/doom/ instead.
. "$(dirname "$0")/common.sh"
set -e
V=${FREEDOOM_VERSION:-0.13.0}
T=$(mktemp -d); cd "$T"
curl -L --fail -o fd.zip "https://github.com/freedoom/freedoom/releases/download/v$V/freedoom-$V.zip"
unzip -q fd.zip
rm_ssh 'mkdir -p /home/root/rmshell/doom'
rm_ssh 'cat > /home/root/rmshell/doom/freedoom1.wad' < freedoom-$V/freedoom1.wad
rm_ssh 'cat > /home/root/rmshell/doom/freedoom2.wad' < freedoom-$V/freedoom2.wad
[ -x "$REPO/rmdoom/rmdoom" ] || echo "note: rmdoom/rmdoom isn't built yet. Run rmdoom/build.sh, then this script again."
[ -x "$REPO/rmdoom/rmdoom" ] && rm_ssh 'cat > /home/root/rmshell/doom/rmdoom && chmod +x /home/root/rmshell/doom/rmdoom' < "$REPO/rmdoom/rmdoom"
cd /; rm -rf "$T"; echo "Freedoom $V installed."
