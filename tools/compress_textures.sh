#!/usr/bin/env sh
# CI only (never committed back): imports every lossless texture as lossy WebP so the APK is several times
# smaller. Run before `godot --import`. The art files and their .import files in the repo stay untouched.
# Quality 0.85 is visually indistinguishable on a phone screen for painted art.
set -eu
QUALITY="${TEXTURE_QUALITY:-0.85}"
n=0
for f in $(grep -rl --include='*.import' '^importer="texture"' . 2>/dev/null | grep -v '^./.godot/' | grep -v '^./addons/'); do
	if grep -q '^compress/mode=0' "$f"; then
		sed -i "s/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=$QUALITY/" "$f"
		n=$((n + 1))
	fi
done
echo "compress_textures: $n textures switched to lossy WebP (quality $QUALITY)"
