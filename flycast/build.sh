#!/bin/bash
# build.sh: Flycast v2.7 for the TrimUI Smart Pro (A133, Cortex-A53, GLES 3, no Vulkan).
# Needs aarch64-linux-gnu-g++ 13, cmake, ninja; ../inc with headers of SDL2 2.30.0, curl and zlib;
# NEW = root of NoGGy OS 1.5 (libz, libgomp), TRIM = root of TrimUI's system (SDL2, libcurl).
set -e
K=$(cd "$(dirname "$0")" && pwd); D=$(dirname "$K"); C=$(dirname "$D")
SRC=${SRC:-$C/flycast}; B=${B:-$C/flycast-build/b}; OUT=${OUT:-/home/user/out-cores/flycast-standalone}
export NEW=${NEW:-/home/user/w/new} TRIM=${TRIM:-/home/user/stock/fw/root} FCINC=$D/inc
export PKG_CONFIG_LIBDIR=/nonexistent PKG_CONFIG_PATH=
cd "$SRC"
for p in "$K"/*.patch; do
	patch -p1 -R -s -f --dry-run < "$p" > /dev/null 2>&1 || patch -p1 -N --no-backup-if-mismatch < "$p"
done
cmake -S . -B "$B" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$K/toolchain.cmake" -DCMAKE_BUILD_TYPE=Release \
	-DUSE_GLES=ON -DUSE_GLES2=OFF -DUSE_VULKAN=OFF -DUSE_DX9=OFF -DUSE_DX11=OFF -DUSE_LUA=OFF -DUSE_DISCORD=OFF \
	-DUSE_BREAKPAD=OFF -DUSE_PULSEAUDIO=OFF -DUSE_LIBAO=OFF -DUSE_ALSA=OFF -DUSE_OSS=OFF -DUSE_LIBCDIO=OFF \
	-DUSE_HOST_LIBZIP=OFF -DUSE_HOST_LIBCHDR=OFF -DWITH_SYSTEM_ZSTD=OFF -DUSE_HOST_SDL=ON -DSDL2_DIR="$K" -DNO_DREAMLINK=ON \
	-DCURL_INCLUDE_DIR="$FCINC" -DCURL_LIBRARY="$TRIM/usr/lib/libcurl.so.4" -DCURL_NO_CURL_CMAKE=ON \
	-DZLIB_INCLUDE_DIR="$FCINC" -DZLIB_LIBRARY="$NEW/usr/lib/libz.so.1" -DBUILD_SHARED_LIBS=OFF -DCMAKE_SKIP_RPATH=ON
nice ninja -C "$B" -j${J:-2} flycast
mkdir -p "$OUT"
aarch64-linux-gnu-strip -o "$OUT/flycast" "$B/flycast"
ls -l "$OUT/flycast"
