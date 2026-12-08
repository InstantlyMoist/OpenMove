#!/bin/sh
# Compile rmshell/lan.cpp with tests/lan/lantest.cpp and run it in the Lima VM "rmbuild" (Qt 6 headers).
R=$(cd "$(dirname "$0")/../.." && pwd)
limactl shell rmbuild bash -c "set -e; B=\$(mktemp -d); cd \$B; cp '$R'/rmshell/lan.cpp '$R'/rmshell/lan.h '$R'/tests/lan/lantest.cpp .
Q=/usr/include/aarch64-linux-gnu/qt6; INC=\"-I. -I\$Q -I\$Q/QtCore -I\$Q/QtNetwork\"
/usr/lib/qt6/libexec/moc lan.h -o moc_lan.cpp
g++ -std=c++17 -fPIC -O1 \$INC lantest.cpp lan.cpp moc_lan.cpp -o lantest -lQt6Core -lQt6Network
QT_QPA_PLATFORM=offscreen ./lantest; RC=\$?; cd /; rm -rf \$B; exit \$RC"
