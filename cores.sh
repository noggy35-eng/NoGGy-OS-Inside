#!/bin/bash
# Builds the newest emulators for the Smart Pro's chip: cores.sh <TrimUI's system, unpacked> <work folder> <folder for the results> [names]
# What to build, and which version, is in cores.txt. To update one, change its version there.
# Needs gcc-aarch64-linux-gnu, g++-aarch64-linux-gnu, cmake, patchelf and the headers from libgles-dev and libegl-dev.
set -uo pipefail
list=$(cd "$(dirname "$0")" && pwd)/cores.txt; tsp=$(realpath "$1"); work=$(realpath -m "$2"); out=$(realpath -m "$3"); shift 3
mkdir -p "$work/gl" "$out"; cp "$tsp"/usr/lib/lib{GLESv2,EGL}.so "$work/gl/"
X=aarch64-linux-gnu; F="-mcpu=cortex-a53 -O3 -fno-stack-protector -fno-plt -mbranch-protection=none"
GL="-L$work/gl -Wl,-rpath-link,$tsp/usr/lib -Wl,--allow-shlib-undefined -lGLESv2"; bad=0
while read -r name repo version dir make args; do
	[ $# = 0 ] || [[ " $* " = *" $name "* ]] || continue
	d=$work/$name
	if [ "$(git -C "$d" rev-parse HEAD 2>/dev/null)" != "$version" ]; then
		rm -rf "$d"; git init -q "$d"
		git -C "$d" fetch -q --depth 1 "https://github.com/$repo" "$version" && git -C "$d" checkout -q FETCH_HEAD &&
			git -C "$d" submodule -q update --init --recursive --depth 1 || { echo "$name: no source"; bad=1; continue; }
	fi
	cd "$d/$dir" || exit 1
	if [ "$make" = cmake ]; then # mGBA
		cmake -B b -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_C_COMPILER=$X-gcc -DCMAKE_CXX_COMPILER=$X-g++ -DCMAKE_C_FLAGS="$F" \
			-DCMAKE_BUILD_TYPE=Release -DBUILD_LIBRETRO=ON -DSKIP_LIBRARY=ON -DBUILD_{QT,SDL,GL,GLES2,GLES3}=OFF -DUSE_{LUA,FFMPEG,DISCORD_RPC}=OFF \
			-DENABLE_SCRIPTING=OFF && cmake --build b -j"${J:-4}" && patchelf --add-needed libz.so.1 b/mgba_libretro.so
	else
		gl=(); [ "${args%GL}" != "$args" ] && { gl=(GL_LIB="$GL" INCFLAGS_PLATFORM="-I/usr/include"); args=${args%GL}; }
		# shellcheck disable=SC2086
		make -f "$make" CC="$X-gcc $F" CXX="$X-g++ $F" AR=$X-ar $args "${gl[@]}" -j"${J:-4}"
	fi > "$work/$name.log" 2>&1 && so=$(find . -name "*_libretro*.so" | head -1) && $X-strip -s -o "$out/${name}_libretro.so" "$so" && echo "$name: ok" ||
		{ echo "$name: failed, see $work/$name.log"; bad=1; }
done < "$list"
exit $bad
