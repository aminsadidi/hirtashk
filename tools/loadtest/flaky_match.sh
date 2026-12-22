#!/usr/bin/env bash
# Two real phones per match on a local server behind a bad network. Usage: tools/loadtest/flaky_match.sh SERVER_REPO [SECONDS] [PAIRS] [MEAN] (PORT=.. for parallel runs)
# SERVER_REPO needs `npm run build` first.
set -u
repo=$1; seconds=${2:-30}; pairs=${3:-8}; mean=${4:-4}; port=${PORT:-18080}
tmp=$(mktemp -d)
here=$(cd "$(dirname "$0")/../.." && pwd)
(cd "$repo" && PORT=$port DATA_FILE=$tmp/store.json MAX_CONNS_PER_IP=1000 NEW_PROFILES_PER_IP=100000 RATE_MAX_MSGS=1000 exec node dist/src/server/main.js > "$tmp/server.log" 2>&1) & server=$!
node "$here/tools/loadtest/flaky_net.mjs" $((port + 1)) $port "$mean" & net=$!
sleep 1
XDG_DATA_HOME=$tmp/xdg godot --headless --path "$here" -s res://tools/loadtest/flaky_match.gd -- ws://127.0.0.1:$((port + 1)) "$seconds" "$pairs" 2>&1 | grep -E "FLAKYMATCH|BAD|SCRIPT ERROR" -A2
kill $net $server; wait 2>/dev/null
grep -iE '"level":"error"|exception|TypeError' "$tmp/server.log" | head -5
rm -r "$tmp"
