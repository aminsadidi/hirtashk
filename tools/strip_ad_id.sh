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
	python3 - "$f" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
PERM = '<uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>'
TOOLS = 'xmlns:tools="http://schemas.android.com/tools"'

m = re.search(r"<manifest\b[^>]*>", text, re.S)
if not m:
	sys.exit("strip_ad_id: %s has no <manifest> element" % path)
if "xmlns:tools=" not in m.group(0):
	text = text[: m.start() + len("<manifest")] + " " + TOOLS + text[m.start() + len("<manifest"):]

# Comments are masked (same length) so a commented-out tag is never mistaken for the real one.
masked = re.sub(r"<!--.*?-->", lambda c: " " * len(c.group(0)), text, flags=re.S)
if not re.search(r'permission\.AD_ID"[^>]*tools:node="remove"', masked):
	at = masked.find("<application")
	if at < 0:
		at = masked.rfind("</manifest>")
	if at < 0:
		sys.exit("strip_ad_id: %s has neither <application> nor </manifest>" % path)
	text = text[:at] + PERM + "\n    " + text[at:]

if text != open(path, encoding="utf-8").read():
	open(path, "w", encoding="utf-8").write(text)
	print("strip_ad_id: patched", path)
else:
	print("strip_ad_id: already patched", path)
PY
done
