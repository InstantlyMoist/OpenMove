#!/bin/sh
# Build the root filesystem for the Browser's "Full page" engine: Debian trixie (arm64, minbase) with
# chromium-headless-shell, CA certificates and fonts, stripped of docs, man pages and most locales.
#   sudo scripts/build-chromium-rootfs.sh [out-dir]    -> <out-dir>/openmove-chromium-<version>-aarch64.tar.gz (+ .sha256)
#   scripts/build-chromium-rootfs.sh --version         print the chromium version the build would get (no root, no build)
# Runs as root on an aarch64 machine with debootstrap, debian-archive-keyring, curl, xz-utils and tar:
# the Lima VM (limactl shell rmbuild sudo scripts/build-chromium-rootfs.sh) or the ubuntu-24.04-arm CI runner.
# The tarball holds rootfs/ and a VERSION file. On the tablet it unpacks to /home/root/rmshell/chromium/
# (Browser > Menu > Settings > Full-page browsing, or scripts/deploy.sh --chromium <file>).
# Environment: SUITE (default trixie), MIRROR, SEC_MIRROR, NOTO_MAX_KB (fonts-noto-core size limit, default 60000),
# EMOJI_MAX_KB (fonts-noto-color-emoji limit, default 15000), WORK (scratch dir, default /var/tmp/om-chromium-build).
set -e
SUITE=${SUITE:-trixie}
MIRROR=${MIRROR:-http://deb.debian.org/debian}
SEC_MIRROR=${SEC_MIRROR:-http://deb.debian.org/debian-security}
NOTO_MAX_KB=${NOTO_MAX_KB:-60000}
EMOJI_MAX_KB=${EMOJI_MAX_KB:-15000}

# the newest chromium-headless-shell version in the suite, its updates and security repositories
chromium_version() {
  for r in "$SUITE:$MIRROR" "$SUITE-updates:$MIRROR" "$SUITE-security:$SEC_MIRROR"; do
    s=${r%%:*}; m=${r#*:}
    curl -fsSL "$m/dists/$s/main/binary-arm64/Packages.xz" 2>/dev/null | xz -dc 2>/dev/null |
      awk '/^Package: /{p=($2=="chromium-headless-shell")} p && /^Version: /{print $2}'
  done | sort -V | tail -n 1
}

if [ "$1" = "--version" ]; then
  V=$(chromium_version); [ -n "$V" ] || { echo "cannot read the package index" >&2; exit 1; }
  echo "${V%%-*}"; exit 0
fi

[ "$(id -u)" = 0 ] || { echo "run as root (sudo $0)" >&2; exit 1; }
for t in debootstrap curl tar gzip sha256sum; do command -v $t >/dev/null || { echo "missing $t" >&2; exit 1; }; done
OUT=$(mkdir -p "${1:-dist}" && cd "${1:-dist}" && pwd)
W=${WORK:-/var/tmp/om-chromium-build}
R=$W/rootfs

cleanup() {
  for m in dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || umount -l "$R/$m" 2>/dev/null || true; done
}
trap cleanup EXIT
cleanup
rm -rf "$W"; mkdir -p "$W"

echo "== debootstrap $SUITE (minbase)"
debootstrap --arch=arm64 --variant=minbase --include=ca-certificates "$SUITE" "$R" "$MIRROR"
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

# optional fonts: only when small enough (Installed-Size is in KiB)
kb() { inch apt-cache show "$1" 2>/dev/null | awk '/^Installed-Size:/{print $2; exit}'; }
PKGS="chromium-headless-shell ca-certificates fonts-dejavu-core"
NK=$(kb fonts-noto-core); EK=$(kb fonts-noto-color-emoji)
echo "fonts-noto-core: ${NK:-?} KiB, fonts-noto-color-emoji: ${EK:-?} KiB"
[ -n "$NK" ] && [ "$NK" -le "$NOTO_MAX_KB" ] && PKGS="$PKGS fonts-noto-core"
[ -n "$EK" ] && [ "$EK" -le "$EMOJI_MAX_KB" ] && PKGS="$PKGS fonts-noto-color-emoji"
echo "== installing: $PKGS"
inch apt-get install -y -q --no-install-recommends $PKGS

VER=$(inch dpkg-query -W -f '${Version}' chromium-headless-shell)
CV=${VER%%-*}
echo "== chromium $VER"
[ -x "$R/usr/bin/chromium-headless-shell" ] || { echo "chromium-headless-shell is missing from the rootfs" >&2; exit 1; }

echo "== stripping"
inch apt-get clean
cleanup
rm -rf "$R/var/lib/apt/lists/"* "$R/var/cache/apt/"* "$R/var/log/"* "$R/tmp/"* "$R/root/".[!.]* 2>/dev/null || true
# keep each package's licence (usr/share/doc/<pkg>/copyright, required when redistributing), drop the rest of the docs
find "$R/usr/share/doc" -mindepth 1 ! -type d ! -name copyright -delete 2>/dev/null || true
find "$R/usr/share/doc" -mindepth 1 -type d -empty -delete 2>/dev/null || true
rm -rf "$R/usr/share/man" "$R/usr/share/info" "$R/usr/share/lintian" "$R/usr/share/bash-completion" "$R/usr/share/doc-base"
# locales: keep English and Dutch only (gettext catalogs, Chromium's .pak files)
find "$R/usr/share/locale" -mindepth 1 -maxdepth 1 ! -name 'en*' ! -name 'nl*' ! -name locale.alias -exec rm -rf {} + 2>/dev/null || true
find "$R" -type d -name locales -path '*chromium*' | while read -r d; do
  find "$d" -type f -name '*.pak' ! -name 'en-US.pak' ! -name 'nl.pak' -delete
done
# Vulkan validation layers (never used without a GPU)
rm -rf "$R/usr/share/vulkan/explicit_layer.d" "$R/usr/share/vulkan/implicit_layer.d"
find "$R" -name 'libVkLayer_*' -delete 2>/dev/null || true
# Mesa's software GL (LLVM, gallium, z3: ~190 MB unpacked) is only opened by libgbm for a GPU; Chromium runs with
# --disable-gpu and its own SwiftShader, so none of it is needed
rm -rf "$R"/usr/lib/aarch64-linux-gnu/libLLVM* "$R"/usr/lib/aarch64-linux-gnu/libgallium* "$R"/usr/lib/aarch64-linux-gnu/libz3* \
       "$R"/usr/lib/aarch64-linux-gnu/dri "$R"/usr/lib/aarch64-linux-gnu/gbm
find "$R/dev" -mindepth 1 -delete 2>/dev/null || true      # debootstrap device nodes: the runner bind-mounts the real /dev
mkdir -p "$R/tmp" "$R/proc" "$R/sys" "$R/dev" "$R/profile"; chmod 1777 "$R/tmp"
: > "$R/etc/resolv.conf"

echo "chromium=$CV" > "$W/VERSION"
echo "debian=$SUITE" >> "$W/VERSION"
echo "package=$VER" >> "$W/VERSION"

N=openmove-chromium-$CV-aarch64.tar.gz
echo "== packing $N"
tar --numeric-owner -C "$W" -cf - VERSION rootfs | gzip -9 > "$OUT/$N"
( cd "$OUT" && sha256sum "$N" > "$N.sha256" )
du -sh "$R" | sed 's/^/unpacked: /'
ls -l "$OUT/$N" | sed 's/^/packed:   /'
echo "$OUT/$N"
rm -rf "$W"
