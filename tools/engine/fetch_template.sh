#!/usr/bin/env bash
# Usage: fetch_template.sh <godot-version e.g. 4.8> <export-templates-dir>
# Replaces android_source.zip in the export templates dir with the slim engine build, if its release exists.
# Never fails the job: on any problem the stock template stays in place.
set -u
VER="$1"; DEST="$2"
HASH="$(sha256sum "$(dirname "$0")/scons_args.txt" | cut -c1-8)"
TAG="engine-${VER}-slim-${HASH}"
TMP="$(mktemp -d)"
URL="https://github.com/${GITHUB_REPOSITORY:-aminsadidi/hirtashk}/releases/download/${TAG}/android_source.zip"
if curl -fsSL --retry 3 -o "$TMP/android_source.zip" "$URL" && unzip -tq "$TMP/android_source.zip" >/dev/null 2>&1; then
  cp "$TMP/android_source.zip" "$DEST/android_source.zip"
  echo "slim engine template installed: $TAG"
else
  echo "::warning::slim engine release $TAG not found; using the stock Godot template"
fi
rm -rf "$TMP"
exit 0
