#!/usr/bin/env sh
# CI only (never committed back): imports every lossless texture as lossy WebP so the APK is several times
# smaller. Run before `godot --import`. The art files and their .import files in the repo stay untouched.
# Quality 0.85 is visually indistinguishable on a phone screen for painted art.
set -eu
QUALITY="${TEXTURE_QUALITY:-0.85}"
BACKGROUND="${BACKGROUND_QUALITY:-0.80}"
n=0
for f in $(grep -rl --include='*.import' '^importer="texture"' . 2>/dev/null | grep -v '^./.godot/' | grep -v '^./addons/'); do
	if grep -q '^compress/mode=0' "$f"; then
		# scenery behind a hero and the small location tiles are drawn far below their own size: a little lower quality is not visible
		case "$f" in ./assets/art/cards/*_bg.*|./assets/art/locations/*) q="$BACKGROUND" ;; *) q="$QUALITY" ;; esac
		sed -i "s/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=$q/" "$f"
		n=$((n + 1))
	fi
done
# Phone performance: the art is drawn 3-6x smaller than its source (512x768 card art in a ~100x140 card, 1280x720 location art in a
# ~208x132 tile) and the shaders already ask for filter_linear_mipmap, but the .import files have mipmaps/generate=false, so every
# sample hit the full-size texture (cache misses + shimmering). Mipmaps cost +33% texture memory, but the GPU then samples the small
# level. The tale paintings and the occasion posters fill the screen at about their own size, so they need none (mipmaps also make the
# file a third bigger). Only painted art; UI icons and fonts stay as they are.
m=0
for f in $(grep -rl --include='*.import' '^importer="texture"' ./assets/art 2>/dev/null | grep -vE '^./assets/art/(tales/|occasion/.*_(back|front)\.)'); do
	if grep -q '^mipmaps/generate=false' "$f"; then
		sed -i 's/^mipmaps\/generate=false/mipmaps\/generate=true/' "$f"
		m=$((m + 1))
	fi
done
echo "compress_textures: $m art textures got mipmaps"
echo "compress_textures: $n textures switched to lossy WebP (quality $QUALITY)"
# Smallest WebP files at the same quality setting (default effort is 2 of 6): slower import, same picture.
if ! grep -q '^textures/webp_compression/compression_method=' project.godot; then
	sed -i 's/^\[rendering\]$/[rendering]\n\ntextures\/webp_compression\/compression_method=6/' project.godot
fi
grep '^textures/webp_compression/compression_method=6' project.godot
