#!/usr/bin/env sh
# Builds the downloadable art parts from the committed state: sh tools/art_packs/build.sh OUT_DIR
# Needed only when a painting listed in assets/art_packs.json (or tools/art_packs/packs.json) changes. Takes ~15 minutes (small WebP).
# Afterwards: copy OUT_DIR/art_packs.json to assets/, put OUT_DIR/*.pck on the server next to the old parts (older game versions
# still ask for those), publish the server, and only then release the game.
set -eu
out="$1"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git archive HEAD | tar x -C "$work"
cd "$work"
sh tools/compress_textures.sh
godot --headless --import --path . > /dev/null 2>&1 || true
godot --headless --path . -s tools/art_packs/build.gd -- "$out"
