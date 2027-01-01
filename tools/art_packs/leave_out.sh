#!/usr/bin/env sh
# CI only (never committed back): keeps the paintings of assets/art_packs.json out of the APK; the game downloads them from
# the server (src/game/art). Run before the export. Refuses when the server does not have a part yet.
# Env: SERVER_URL (wss://host). SKIP_SERVER_CHECK=1 for a local try.
set -eu
list="$(sed -n 's/^\t\t"\(assets\/art\/[^"]*\)": .*/\1/p' assets/art_packs.json | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
[ -n "$list" ] || { echo "leave_out: no files in assets/art_packs.json" >&2; exit 1; }
# The release container has wget but no curl.
is_there() {
	if command -v curl > /dev/null; then curl -sfI --retry 3 -o /dev/null "$1"; else wget -q --spider --tries=3 --timeout=20 "$1"; fi
}
if [ -z "${SKIP_SERVER_CHECK:-}" ]; then
	host="$(echo "$SERVER_URL" | sed 's/^ws/http/; s/\/ws$//; s/\/$//')"
	for part in $(sed -n 's/.*"file": "\([^"]*\)".*/\1/p' assets/art_packs.json); do
		is_there "$host/art/$part" || { echo "leave_out: $part is not on the server" >&2; exit 1; }
	done
fi
sed -i "s#^exclude_filter=\"#exclude_filter=\"$list, #" export_presets.cfg
echo "leave_out: $(echo "$list" | tr ',' '\n' | wc -l) paintings left out"
