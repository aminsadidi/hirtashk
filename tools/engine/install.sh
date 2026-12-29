#!/usr/bin/env sh
# CI only: puts the small engine libraries (tools/engine/build.sh) into the installed Godot Android template, before the export.
# Usage: tools/engine/install.sh LIB_DIR [TEMPLATES_DIR]    (LIB_DIR/<abi>/libgodot_android.so)
# Only unzip and the JDK: the Godot container has no python and no zip.
set -eu
libs="$(cd "$1" && pwd)"
templates="${2:-$HOME/.local/share/godot/export_templates/${GODOT_VERSION:-4.8}.stable}"
zip="$templates/android_source.zip"
jar="$(command -v jar || echo "${JAVA_HOME:?no jar tool}/bin/jar")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
aar="$(unzip -Z1 "$zip" | grep 'release/godot-lib.template_release.aar$')"
unzip -q "$zip" "$aar" -d "$work"
count=0
for lib in "$libs"/*/libgodot_android.so; do
	abi="$(basename "$(dirname "$lib")")"
	unzip -Z1 "$work/$aar" | grep -qx "jni/$abi/libgodot_android.so" || { echo "the template has no $abi engine"; exit 1; }
	mkdir -p "$work/new/jni/$abi"
	cp "$lib" "$work/new/jni/$abi/"
	count=$((count + 1))
done
[ "$count" -gt 0 ] || { echo "no small engine in $libs"; exit 1; }
"$jar" ufM "$work/$aar" -C "$work/new" jni
"${jar%jar}java" "$(dirname "$0")/PutInZip.java" "$zip" "$aar" "$work/$aar"
unzip -Z "$zip" gradlew | grep -q "^.rwx" || { echo "gradlew in the template lost its run permission"; exit 1; }
# what is really inside now
unzip -qo "$zip" "$aar" -d "$work/check"
for lib in "$libs"/*/libgodot_android.so; do
	abi="$(basename "$(dirname "$lib")")"
	unzip -p "$work/check/$aar" "jni/$abi/libgodot_android.so" | cmp - "$lib"
	echo "engine $abi: $(wc -c < "$lib") bytes"
done
