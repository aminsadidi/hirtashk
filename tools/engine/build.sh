#!/usr/bin/env bash
# Builds the Android engine library with only what this 2D game uses (docs/engine.md).
# Same Godot version and same speed settings as the official one; 3D, VR, Vulkan and unused file formats are left out.
# Usage: tools/engine/build.sh arm64|arm32|x86_64|linux OUT_DIR     (needs scons, and ANDROID_HOME except for linux)
# linux = the same small engine for a PC: tools/release_check.sh loads every script and scene of the APK with it,
# so a class that was left out fails in CI and not on a phone.
set -euo pipefail
arch="$1"; out="$(mkdir -p "$2" && cd "$2" && pwd)"
version="${GODOT_VERSION:-4.8}"
# SHA-256 of the official source archive: a changed download must never end up in the players' game
sum=c2686fa37cee39830d25424722d9d17a2c942e062efab5792cc0faeae43303d4
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 -o "$work/src.tar.xz" "https://github.com/godotengine/godot/releases/download/$version-stable/godot-$version-stable.tar.xz"
echo "$sum  $work/src.tar.xz" | sha256sum -c -
tar xJf "$work/src.tar.xz" -C "$work"
cd "$work/godot-$version-stable"

# Never used by the game. A module is safe to drop only if tools/release_check.sh passes with the linux build of this script.
off="astcenc basis_universal bcdec bmp camera dds enet etcpak hdr jsonrpc ktx mp3 multiplayer noise objectdb_profiler
	text_server_fb tga theora tilemap tinyexr upnp visual_shader webrtc zip"
flags=()
for m in $off; do flags+=("module_${m}_enabled=no"); done

export GODOT_VERSION_STATUS=stable BUILD_NAME=hirtashk
if [ "$arch" = linux ]; then
	target=(platform=linuxbsd arch=x86_64 wayland=no lto=none)
else
	target=(platform=android arch="$arch" generate_android_binaries=no swappy=no) # Swappy only paces Vulkan; the game draws with OpenGL
fi
scons "${target[@]}" target=template_release production=yes \
	rendering_device=no vulkan=no forward_plus_renderer=no forward_mobile_renderer=no accesskit=no \
	disable_3d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes \
	progress=no warnings=no "${flags[@]}" -j"$(nproc)"

if [ "$arch" = linux ]; then
	mkdir -p "$out/linux"
	strip -o "$out/linux/game" bin/godot.linuxbsd.template_release.x86_64
	exit 0
fi

lib="$(find platform/android/java/lib/libs/release -name libgodot_android.so)"
strip="$(ls -d "$ANDROID_HOME"/ndk/*/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip | tail -1)"
"$strip" --strip-unneeded "$lib"
abi="$(basename "$(dirname "$lib")")"
mkdir -p "$out/$abi"
cp "$lib" "$out/$abi/"
echo "engine $abi: $(wc -c < "$lib") bytes, $(gzip -9 -c "$lib" | wc -c) compressed"
