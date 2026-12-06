#!/bin/sh
# Copy the Qt 6 libraries the launcher links against from YOUR tablet into ./sysroot.
# (They are reMarkable's; they are not redistributed with this repo.)
. "$(dirname "$0")/common.sh"
set -e
mkdir -p "$REPO/sysroot/usr/lib/plugins/scenegraph"
rm_ssh 'cd / && tar cf - usr/lib/libQt6Core.so.6* usr/lib/libQt6Gui.so.6* usr/lib/libQt6Quick.so.6* usr/lib/libQt6Qml.so.6* \
        usr/lib/libQt6QmlModels.so.6* usr/lib/libQt6QmlMeta.so.6* usr/lib/libQt6QmlWorkerScript.so.6* usr/lib/libQt6OpenGL.so.6* \
        usr/lib/libQt6Network.so.6* usr/lib/plugins/scenegraph/libqsgepaper.so 2>/dev/null' | tar xf - -C "$REPO/sysroot"
cd "$REPO/sysroot/usr/lib"
for l in Core Gui Quick Qml Network; do [ -e libQt6$l.so ] || ln -s libQt6$l.so.6 libQt6$l.so; done
echo "sysroot ready: $REPO/sysroot/usr/lib ($(ls | wc -l) files)"
