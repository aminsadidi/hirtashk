#!/usr/bin/env sh
# Writes release values into the CI checkout only (never committed): Myket public key and server URL into
# project.godot, version code/name into export_presets.cfg and application/config/version.
# POSIX sh + awk only (the godot-ci image has no python).
# RELEASE_VERSION (like 1.0.0, optional) wins over both: the "version" box of a run by hand.
# Env: MYKET_PUBLIC_KEY, SERVER_URL, GITHUB_RUN_NUMBER (required), GITHUB_REF_NAME (tag like v0.2.0, optional;
# without it the last number of version/name becomes the run number: 1.0.0 -> 1.0.17, so error reports tell builds apart).
set -eu

# set_key FILE KEY VALUE: replace the line KEY=... with KEY="VALUE" (value escaped for Godot strings); fail if absent.
set_key() {
	VAL="$3" awk -v key="$2" '
		BEGIN { v = ENVIRON["VAL"]; gsub(/\\/, "\\\\", v); gsub(/"/, "\\\"", v); n = 0 }
		index($0, key "=") == 1 { print key "=\"" v "\""; n++; next }
		{ print }
		END { if (n != 1) { print "prepare_release: " key " missing" > "/dev/stderr"; exit 1 } }
	' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

set_key project.godot myket_public_key "${MYKET_PUBLIC_KEY:-}"
set_key project.godot server_url "${SERVER_URL:-}"

code=$(((100 + ${GITHUB_RUN_NUMBER:?GITHUB_RUN_NUMBER missing}) * 10)) # gap for the per-CPU APKs (export_apks.sh)
sed -i "s/^version\/code=.*/version\/code=$code/" export_presets.cfg
name=""
case "${GITHUB_REF_NAME:-}" in
	v[0-9]*.[0-9]*.[0-9]*)
		name="${GITHUB_REF_NAME#v}"
		echo "$name" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || name=""
		;;
esac
if [ -n "${RELEASE_VERSION:-}" ]; then
	name="$RELEASE_VERSION" # a wrong form is refused below
fi
if [ -z "$name" ]; then
	name="$(sed -n 's/^version\/name="\([0-9]*\.[0-9]*\)\..*/\1/p' export_presets.cfg).$GITHUB_RUN_NUMBER"
fi
if echo "$name" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
	sed -i "s/^version\/name=.*/version\/name=\"$name\"/" export_presets.cfg
	set_key project.godot config/version "$name"
else
	echo "prepare_release: bad version name $name" >&2
	exit 1
fi
echo "version code $code name $name"
