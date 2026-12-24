#!/bin/sh
# محتوای یک APK (یا بسته‌ی zip بازی) را با موتور نسخه‌ی انتشار باز می‌کند و همه‌ی اسکریپت‌ها و صحنه‌ها را بار می‌کند.
# تست‌ها با موتور آزمایشی اجرا می‌شوند که بعضی خطاهای نسخه‌ی گوشی را نمی‌بیند.
# کاربرد: sh tools/release_check.sh file.apk [linux_release.x86_64]
set -eu
here=$(cd "$(dirname "$0")" && pwd)
engine=${2:-$HOME/.local/share/godot/export_templates/${GODOT_VERSION:-4.8}.stable/linux_release.x86_64}
[ -f "$engine" ] || { echo "release engine not found: $engine"; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -qo "$1" -d "$work/x"
root="$work/x"
[ -d "$work/x/assets" ] && [ -f "$work/x/assets/project.binary" ] && root="$work/x/assets"
cp "$engine" "$root/game"
chmod +x "$root/game"
cp "$here/release/check_scripts.gd" "$root/check_scripts.gd"
printf '[autoload]\nReleaseCheck="*res://check_scripts.gd"\n' > "$root/override.cfg"
code=0
(cd "$root" && XDG_DATA_HOME="$work/data" timeout 300 ./game --headless) > "$work/log" 2>&1 || code=$?
grep -E "RELEASE_|SCRIPT ERROR|Parse Error|GDScript::reload" "$work/log" || true
grep -q "RELEASE_CHECK debug=false .* bad=0" "$work/log" || { echo "release check FAILED ($code)"; tail -20 "$work/log"; exit 1; }
if grep -qE "SCRIPT ERROR|Failed to load script" "$work/log"; then echo "release check FAILED: script errors"; exit 1; fi
