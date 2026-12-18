#!/usr/bin/env bash
# Removes the AD_ID permission that the MyketInAppBilling plugin drags in
# (play-services-ads-identifier) from the Android build manifest, so the APK matches docs/privacy-fa.md.
# Run in CI after the Android build template is installed and before Gradle builds.
# Idempotent: running it twice changes nothing the second time.
#
# Usage: tools/strip_ad_id.sh [manifest ...]
#   default manifests: android/build/AndroidManifest.xml and android/build/src/main/AndroidManifest.xml
#   (each one that exists is patched; fails if none exists)
set -euo pipefail

if [ "$#" -gt 0 ]; then
	files=("$@")
else
	files=()
	for f in android/build/AndroidManifest.xml android/build/src/main/AndroidManifest.xml; do
		[ -f "$f" ] && files+=("$f")
	done
fi
if [ "${#files[@]}" -eq 0 ]; then
	echo "strip_ad_id: no AndroidManifest.xml found (is the Android build template installed?)" >&2
	exit 1
fi

for f in "${files[@]}"; do
	[ -f "$f" ] || { echo "strip_ad_id: $f not found" >&2; exit 1; }
	grep -q "<manifest" "$f" || { echo "strip_ad_id: $f has no <manifest> element" >&2; exit 1; }
	before="$(cat "$f")"
	# xmlns:tools on the <manifest> tag (POSIX sed only: the CI image has no python/perl guarantee)
	if ! grep -q 'xmlns:tools=' "$f"; then
		sed -i '0,/<manifest/s|<manifest|<manifest xmlns:tools="http://schemas.android.com/tools"|' "$f"
	fi
	if ! grep -q 'permission\.AD_ID"[^>]*tools:node="remove"' "$f"; then
		if grep -q '<application' "$f"; then
			sed -i '0,/<application/s|<application|<uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>\n    <application|' "$f"
		elif grep -q '</manifest>' "$f"; then
			sed -i 's|</manifest>|    <uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>\n</manifest>|' "$f"
		else
			echo "strip_ad_id: $f has neither <application> nor </manifest>" >&2; exit 1
		fi
	fi
	if [ "$(cat "$f")" != "$before" ]; then echo "strip_ad_id: patched $f"; else echo "strip_ad_id: already patched $f"; fi
done
