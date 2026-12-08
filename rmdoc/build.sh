#!/bin/sh
# Build the rmdoc helper tools as static aarch64 binaries in the Lima VM:
#   bsdtar   (libarchive 3.7.7, 2-clause BSD licence): lists and extracts CBZ, CBR, CB7 (zip, rar, 7z) comics
#   mutool   (MuPDF 1.24.10, AGPL-3.0, run as a separate program): page count and PNG rendering of PDFs
# Output: rmdoc/bsdtar, rmdoc/mutool. The rmdoc/rmdoc shell script drives them.
R=$(cd "$(dirname "$0")" && pwd)
LA=3.7.7
MU=1.24.10
RUN="limactl shell ${BUILD_VM:-rmbuild} bash -c"; [ "${BUILD_VM:-rmbuild}" = none ] && RUN="bash -c"
$RUN 'set -eo pipefail; S=/var/tmp/rmdoc-build; mkdir -p $S; cd $S
if ! dpkg -s zlib1g-dev liblzma-dev libbz2-dev libzstd-dev cmake >/dev/null 2>&1; then
  sudo apt-get install -y zlib1g-dev liblzma-dev libbz2-dev libzstd-dev cmake >/dev/null
fi
if [ ! -s bsdtar ]; then
  rm -rf libarchive-'$LA' la-build
  curl -sfL https://www.libarchive.org/downloads/libarchive-'$LA'.tar.gz | tar xz
  cmake -S libarchive-'$LA' -B la-build -DBUILD_SHARED_LIBS=OFF -DENABLE_TEST=OFF -DENABLE_CAT=OFF -DENABLE_CPIO=OFF \
    -DENABLE_UNZIP=OFF -DENABLE_NETTLE=OFF -DENABLE_OPENSSL=OFF -DENABLE_MBEDTLS=OFF -DENABLE_LZO=OFF -DENABLE_LZMA=ON \
    -DENABLE_ZLIB=ON -DENABLE_BZip2=ON -DENABLE_ZSTD=ON -DENABLE_LIBXML2=OFF -DENABLE_EXPAT=OFF -DENABLE_PCREPOSIX=OFF \
    -DENABLE_ICONV=OFF -DENABLE_ACL=OFF -DENABLE_XATTR=OFF -DENABLE_LIBB2=OFF -DENABLE_LZ4=OFF \
    -DCMAKE_EXE_LINKER_FLAGS=-static -DCMAKE_BUILD_TYPE=Release >/dev/null
  cmake --build la-build -j8 --target bsdtar >/dev/null
  cp la-build/bin/bsdtar bsdtar
fi
if [ ! -s mutool ]; then
  rm -rf mupdf-'$MU'-source
  curl -sfL https://mupdf.com/downloads/archive/mupdf-'$MU'-source.tar.gz | tar xz
  make -C mupdf-'$MU'-source build=release HAVE_X11=no HAVE_GLUT=no HAVE_CURL=no HAVE_LIBCRYPTO=no HAVE_OPENSSL=no XCFLAGS="-DTOFU_CJK -DTOFU_NOTO -DTOFU_SIL" \
    LDFLAGS=-static -j8 build/release/mutool >/dev/null
  cp mupdf-'$MU'-source/build/release/mutool mutool
fi
strip bsdtar mutool
test -s bsdtar && test -s mutool
cp bsdtar mutool "'$R'/"
cp mupdf-'$MU'-source/COPYING "'$R'/LICENSE-MuPDF.txt" 2>/dev/null || true
cp libarchive-'$LA'/COPYING "'$R'/LICENSE-libarchive.txt" 2>/dev/null || true
echo BUILD_OK'
