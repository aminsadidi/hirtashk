#!/usr/bin/env bash
# Fails if the APK still requests the AD_ID permission (docs/privacy-fa.md says we only use
# internet, vibrate and Myket billing). Needs aapt2 from the Android SDK build-tools (present in CI).
# Usage: tools/check_no_ad_id.sh path/to/app.apk
set -euo pipefail

apk="${1:?usage: check_no_ad_id.sh app.apk}"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/lib/android-sdk}}"
aapt2="$(ls "$sdk"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -n 1 || true)"
[ -n "$aapt2" ] || aapt2="$(command -v aapt2 || true)"
[ -n "$aapt2" ] || { echo "check_no_ad_id: aapt2 not found (looked in $sdk/build-tools and PATH)" >&2; exit 1; }

perms="$("$aapt2" dump permissions "$apk")"
echo "$perms"
if echo "$perms" | grep -q "permission.AD_ID"; then
	echo "::error::$apk still requests com.google.android.gms.permission.AD_ID" >&2
	exit 1
fi
echo "check_no_ad_id: ok, no AD_ID in $apk"
