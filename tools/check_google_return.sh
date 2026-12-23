#!/usr/bin/env bash
# Fails if the APK cannot be opened by hirtashk://google/... (the way back from "sign in with Google").
# Usage: tools/check_google_return.sh path/to/app.apk   (needs aapt2, present in CI)
set -euo pipefail
apk="${1:?usage: check_google_return.sh app.apk}"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/lib/android-sdk}}"
aapt2="$(ls "$sdk"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -n 1 || true)"
[ -n "$aapt2" ] || { echo "check_google_return: aapt2 not found" >&2; exit 1; }
tree="$("$aapt2" dump xmltree --file AndroidManifest.xml "$apk")"
part="$(grep -A 30 'HirtashkReturn' <<<"$tree" || true)"
if grep -q 'BROWSABLE' <<<"$part" && grep -q '"hirtashk"' <<<"$part"; then
	echo "check_google_return: ok in $apk"
else
	echo "::error::$apk has no hirtashk:// entry for the browser" >&2
	exit 1
fi
