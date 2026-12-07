#!/bin/sh
# Run headless Chromium from the Full-page browsing rootfs (see scripts/build-chromium-rootfs.sh).
# Started on demand by the launcher through
#   systemd-run --unit=openmove-chromium --collect -p MemoryMax=900M -p CPUWeight=50 --nice=5 chromium-run.sh <port> [keep]
# so an out-of-memory kill takes Chromium, never the launcher or xochitl. Stop it with
#   systemctl stop openmove-chromium
# The bind mounts under the rootfs are removed whenever this script ends (trap), and by
#   chromium-run.sh --cleanup
# Nothing outside $OM_CHROMIUM (default /home/root/rmshell/chromium) is modified; / is never touched.
#   <port>   DevTools port on 127.0.0.1; a third argument is the launcher pid to watch
#   keep     keep cookies and logins in $OM_CHROMIUM/../chromium-profile (default: a RAM-backed profile that is gone at the end)
# Environment: OM_CHROMIUM (install folder), OM_CHROMIUM_UA (user agent override)
D=${OM_CHROMIUM:-/home/root/rmshell/chromium}
R=$D/rootfs
PROFILE=$(dirname "$D")/chromium-profile

cleanup() {
  for m in dev/shm dev/pts dev sys proc etc/resolv.conf tmp profile; do
    umount "$R/$m" 2>/dev/null || umount -l "$R/$m" 2>/dev/null
  done
}
if [ "$1" = "--cleanup" ]; then cleanup; exit 0; fi

PORT=$1
[ -n "$PORT" ] || { echo "usage: chromium-run.sh <port> [keep|-] [launcher-pid]" >&2; exit 2; }
[ -x "$R/usr/bin/chromium-headless-shell" ] || { echo "chromium-run: no Chromium in $R" >&2; exit 1; }

# the Chrome version for the user agent comes from the VERSION file written by the rootfs build
CV=$(sed -n 's/^chromium=\([0-9.]*\).*/\1/p' "$D/VERSION" 2>/dev/null)
CV=${CV:-156.0.0.0}; CV=${CV%%.*}.0.0.0       # Chrome reports only the major version
UA=${OM_CHROMIUM_UA:-"Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$CV Mobile Safari/537.36"}

cleanup
CHILD=
WD=
stop() { [ -n "$WD" ] && kill "$WD" 2>/dev/null; [ -n "$CHILD" ] && kill "$CHILD" 2>/dev/null; }
trap 'stop; [ -n "$CHILD" ] && wait "$CHILD"; cleanup; exit 0' TERM INT HUP
trap cleanup EXIT
# stop when the launcher (pid in $3) is gone, so a crash can't leave Chromium running
if [ -n "$3" ]; then ( while kill -0 "$3" 2>/dev/null; do sleep 5; done; kill -TERM $$ ) & WD=$!; fi

mkdir -p "$R/proc" "$R/sys" "$R/dev" "$R/tmp" "$R/etc" "$R/profile"
touch "$R/etc/resolv.conf"
mount --bind /proc "$R/proc" &&
mount --bind /sys "$R/sys" &&
mount --bind /dev "$R/dev" &&
mount --make-private "$R/dev" &&      # so the tmpfs below does not show up on the real /dev/shm
mount -t tmpfs -o size=256m tmpfs "$R/dev/shm" &&
mount -t tmpfs -o size=160m tmpfs "$R/tmp" &&
mount --bind /etc/resolv.conf "$R/etc/resolv.conf" || { echo "chromium-run: mount failed" >&2; exit 1; }
mount -o remount,bind,ro "$R/etc/resolv.conf" 2>/dev/null

if [ "$2" = keep ]; then
  mkdir -p "$PROFILE"
  mount --bind "$PROFILE" "$R/profile" || exit 1
  UDD=/profile
else
  UDD=/tmp/chr-profile
fi

chroot "$R" /usr/bin/env HOME=/tmp /usr/bin/chromium-headless-shell \
  --no-sandbox --disable-gpu --disable-dev-shm-usage --hide-scrollbars \
  --window-size=477,848 --force-device-scale-factor=2 \
  --remote-debugging-address=127.0.0.1 --remote-debugging-port="$PORT" \
  --user-data-dir="$UDD" --renderer-process-limit=1 --disable-features=BackForwardCache \
  --disable-background-networking --disable-sync --no-first-run \
  --user-agent="$UA" about:blank &
CHILD=$!
wait $CHILD
rc=$?
cleanup
exit $rc
