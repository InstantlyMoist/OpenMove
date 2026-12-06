#!/bin/sh
# Build rmdoom (doomgeneric + rmshell platform layer) as a static aarch64 binary in the Lima VM.
R=$(cd "$(dirname "$0")" && pwd)
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; rm -rf /tmp/rmdoom; mkdir -p /tmp/rmdoom; cd /tmp/rmdoom; cp "'$R'"/engine/*.c "'$R'"/engine/*.h "'$R'"/doomgeneric_rm.c .
rm -f doomgeneric_sdl.c doomgeneric_xlib.c doomgeneric_win.c doomgeneric_allegro.c doomgeneric_emscripten.c doomgeneric_soso.c doomgeneric_sosox.c doomgeneric_linuxvt.c i_allegromusic.c i_allegrosound.c i_sdlmusic.c i_sdlsound.c
gcc -O2 -static -DDOOMGENERIC_RESX=320 -DDOOMGENERIC_RESY=200 -DNORMALUNIX -DLINUX -D_DEFAULT_SOURCE -w *.c -o rmdoom -lm
test -s rmdoom; cp rmdoom "'$R'/"; echo BUILD_OK'
