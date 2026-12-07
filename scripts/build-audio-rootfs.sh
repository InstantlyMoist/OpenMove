#!/bin/sh
# Build the root filesystem for Bluetooth audio (A2DP): Debian trixie (arm64, minbase) with bluez-alsa
# (the bluealsa daemon + its ALSA PCM plugin), alsa-utils (aplay), espeak-ng (offline text to speech) and mpg123,
# stripped of docs, man pages and most locales. The tablet has no sound card and no ALSA kernel modules;
# none is needed: bluealsa registers A2DP endpoints with the tablet's own bluetoothd over the system
# D-Bus and the "bluealsa" ALSA device streams to the headphones from userspace.
#   sudo scripts/build-audio-rootfs.sh [out-dir]    -> <out-dir>/openmove-audio-<bluez-alsa version>-aarch64.tar.gz (+ .sha256)
# Runs as root on an aarch64 machine with debootstrap, debian-archive-keyring, curl and tar:
# the Lima VM (limactl shell rmbuild sudo scripts/build-audio-rootfs.sh) or the ubuntu-24.04-arm CI runner.
# The tarball holds rootfs/ and a VERSION file; rmshell/audio-run.sh runs it in a chroot.
# Environment: SUITE (default trixie), MIRROR, SEC_MIRROR, ESPEAK_LANGS (text-to-speech languages kept,
# default "en nl de fr es it pt pl sv da nb fi"), WORK (scratch dir, default /var/tmp/om-audio-build).
set -e
SUITE=${SUITE:-trixie}
MIRROR=${MIRROR:-http://deb.debian.org/debian}
SEC_MIRROR=${SEC_MIRROR:-http://deb.debian.org/debian-security}
ESPEAK_LANGS=${ESPEAK_LANGS:-en nl de fr es it pt pl sv da nb fi}

[ "$(id -u)" = 0 ] || { echo "run as root (sudo $0)" >&2; exit 1; }
for t in debootstrap tar gzip sha256sum; do command -v $t >/dev/null || { echo "missing $t" >&2; exit 1; }; done
OUT=$(mkdir -p "${1:-dist}" && cd "${1:-dist}" && pwd)
W=${WORK:-/var/tmp/om-audio-build}
R=$W/rootfs

cleanup() {
  for m in dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || umount -l "$R/$m" 2>/dev/null || true; done
}
trap cleanup EXIT
cleanup
rm -rf "$W"; mkdir -p "$W"

echo "== debootstrap $SUITE (minbase)"
debootstrap --arch=arm64 --variant=minbase "$SUITE" "$R" "$MIRROR"
cat > "$R/etc/apt/sources.list" <<EOF
deb $MIRROR $SUITE main
deb $MIRROR $SUITE-updates main
deb $SEC_MIRROR $SUITE-security main
EOF
rm -f "$R/etc/apt/sources.list.d/"*.sources 2>/dev/null || true
mount --bind /proc "$R/proc"; mount --bind /sys "$R/sys"; mount --bind /dev "$R/dev"
cp /etc/resolv.conf "$R/etc/resolv.conf"
inch() { chroot "$R" env DEBIAN_FRONTEND=noninteractive LC_ALL=C "$@"; }
inch apt-get update -q

# bluez-alsa-utils: the bluealsa daemon + bluealsa-cli (pulls libasound2-plugin-bluez, the "bluealsa" PCM);
# alsa-utils: aplay; espeak-ng: text to speech; mpg123: MP3 decoding (files and internet radio);
# curl + ca-certificates: mpg123 fetches https:// radio streams through curl
PKGS="bluez-alsa-utils libasound2-plugin-bluez alsa-utils espeak-ng mpg123 curl ca-certificates"
echo "== installing: $PKGS"
inch apt-get install -y -q --no-install-recommends $PKGS

BV=$(inch dpkg-query -W -f '${Version}' bluez-alsa-utils)
echo "== bluez-alsa $BV"
D=
for b in bluealsa bluealsad; do [ -x "$R/usr/bin/$b" ] && D=$b && break; done
[ -n "$D" ] || { echo "no bluealsa daemon in the rootfs" >&2; exit 1; }
[ -x "$R/usr/bin/aplay" ] && [ -x "$R/usr/bin/espeak-ng" ] || { echo "aplay or espeak-ng is missing" >&2; exit 1; }

echo "== stripping"
inch apt-get clean
# the services and their D-Bus/systemd files are never started inside the chroot
rm -rf "$R/lib/systemd/system/"* "$R/usr/lib/systemd/system/"* 2>/dev/null || true
cleanup
rm -rf "$R/var/lib/apt/lists/"* "$R/var/cache/apt/"* "$R/var/log/"* "$R/tmp/"* "$R/root/".[!.]* 2>/dev/null || true
# keep each package's licence (usr/share/doc/<pkg>/copyright, required when redistributing), drop the rest of the docs
find "$R/usr/share/doc" -mindepth 1 ! -type d ! -name copyright -delete 2>/dev/null || true
find "$R/usr/share/doc" -mindepth 1 -type d -empty -delete 2>/dev/null || true
rm -rf "$R/usr/share/man" "$R/usr/share/info" "$R/usr/share/lintian" "$R/usr/share/bash-completion" "$R/usr/share/doc-base"
find "$R/usr/share/locale" -mindepth 1 -maxdepth 1 ! -name 'en*' ! -name 'nl*' ! -name locale.alias -exec rm -rf {} + 2>/dev/null || true
# espeak-ng voices: keep the dictionaries of the languages in ESPEAK_LANGS only (ru_dict alone is 8 MB)
for f in "$R"/usr/lib/aarch64-linux-gnu/espeak-ng-data/*_dict; do
  l=$(basename "$f" _dict)
  case " $ESPEAK_LANGS " in *" $l "*) ;; *) rm -f "$f" ;; esac
done
find "$R/dev" -mindepth 1 -delete 2>/dev/null || true      # debootstrap device nodes: the runner bind-mounts the real /dev
mkdir -p "$R/tmp" "$R/proc" "$R/sys" "$R/dev" "$R/run/dbus"; chmod 1777 "$R/tmp"
: > "$R/etc/resolv.conf"

echo "bluez-alsa=${BV%%-*}" > "$W/VERSION"
echo "debian=$SUITE" >> "$W/VERSION"
echo "daemon=$D" >> "$W/VERSION"

N=openmove-audio-${BV%%-*}-aarch64.tar.gz
echo "== packing $N"
tar --numeric-owner -C "$W" -cf - VERSION rootfs | gzip -9 > "$OUT/$N"
( cd "$OUT" && sha256sum "$N" > "$N.sha256" )
du -sh "$R" | sed 's/^/unpacked: /'
ls -l "$OUT/$N" | sed 's/^/packed:   /'
echo "$OUT/$N"
rm -rf "$W"
