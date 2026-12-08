#!/bin/sh
# Build rmnes (agnes NES core + rmshell front end) as a static aarch64 binary in the Lima VM.
# Fetches agnes (MIT, Krzysztof Gabis) at a pinned commit into rmnes/: agnes.c, agnes.h, LICENSE-agnes.txt.
R=$(cd "$(dirname "$0")" && pwd)
C=0e4220b084c467e39c04805d955e78c463feadd0
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; S=/var/tmp/rmnes-agnes-'$C'; mkdir -p $S; cd $S
curl -sfL -o agnes.c https://raw.githubusercontent.com/kgabis/agnes/'$C'/agnes.c
curl -sfL -o agnes.h https://raw.githubusercontent.com/kgabis/agnes/'$C'/agnes.h
curl -sfL -o LICENSE https://raw.githubusercontent.com/kgabis/agnes/'$C'/LICENSE
gcc -O2 -static -std=gnu11 -I. "'$R'/rmnes.c" agnes.c -lm -o rmnes
test -s rmnes; cp rmnes "'$R'/"; cp agnes.c agnes.h "'$R'/"; cp LICENSE "'$R'/LICENSE-agnes.txt"
echo BUILD_OK'
