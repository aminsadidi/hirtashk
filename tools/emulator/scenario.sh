# Played by run.sh. Coordinates are in the game's own 720x1600 space.
back() { adb shell input keyevent KEYCODE_BACK; sleep "${1:-2}"; }
save() { adb shell cat /data/data/$pkg/files/save.json 2>/dev/null; } # google_apis images allow adb root
note() { echo "save $1: $(save | python3 -c 'import json,sys
try:
	d=json.load(sys.stdin); p=d["profile"]; c=p["collection"]
	print("coins",c["coins"],"gems",p["gems"],"cards",len(c["cards"]),"khan",d.get("story_khan"),"packs",[x and x["type"] for x in p["chests"]["slots"]])
except Exception as e: print("NONE",e)')"; }
# every hand card is dragged to a rampart, then the turn ends
turns() {
	for t in $(seq 1 "$1"); do
		drag 131 1310 130 780 400; sleep 1; drag 283 1290 360 780 400; sleep 1
		drag 435 1290 590 780 400; sleep 1; drag 588 1300 130 780 400; sleep 1
		shot "$2_turn$t"; tap 127 1500; sleep "${3:-13}"
	done
}
# first gift, then whatever cards it opens
claim() { tap 360 1165; sleep 8; shot gift; for i in 1 2 3 4 5 6; do tap 360 900; sleep 2; done; back 4; }
skip_intro() { sleep 25; shot intro; back 14; shot tutorial; back 26; shot home; claim; }

echo "## first start"; start; skip_intro; shot home_free; note first

echo "## pages"
tap 120 1538; sleep 8; shot cards; tap 360 144; sleep 5; shot deck; tap 142 144; sleep 5; shot commander; back 6
tap 600 1538; sleep 8; shot shop; back 6; tap 360 1538; sleep 2
tap 571 150; sleep 8; shot missions; back 6; tap 92 615; sleep 9; shot puzzle; back 4; tap 239 863; sleep 12; shot home_again

echo "## change a card of the deck (the test player first gets three more cards)"
deck() { save | python3 -c 'import json,sys; print(",".join(json.load(sys.stdin)["deck"]))'; }
adb shell input keyevent KEYCODE_HOME; sleep 3 # left properly, so no "something went wrong" window next time
adb shell am force-stop $pkg; sleep 2
save | python3 -c 'import json,sys
d=json.load(sys.stdin)
for c in ("simorgh","takhti","arash"): d["profile"]["collection"]["cards"].setdefault(c,{"copies":0,"level":1})
print(json.dumps(d))' > "$out/save_more.json"
adb shell "cat > /data/data/$pkg/files/save.json" < "$out/save_more.json"
start; sleep 25; before=$(deck); tap 120 1538; sleep 6; tap 360 144; sleep 4; tap 360 1327; sleep 5; shot deck_edit
tap 585 765; sleep 3; shot deck_chosen; tap 585 864; sleep 3; tap 517 322; sleep 4; shot deck_changed; after=$(deck)
echo "deck before $before"; echo "deck after  $after"
[ -n "$after" ] && [ "$before" != "$after" ] || { echo "::error::a touch did not change the deck"; fail=1; }
back 3; back 3; tap 360 1538; sleep 3

echo "## match against the phone"
tap 360 1224; sleep 1; tap 360 1102; sleep 16; shot offline; turns 2 offline
echo "home button, screen lock and a phone call in the middle of the match"
adb shell input keyevent KEYCODE_HOME; sleep 6; start; sleep 4; shot after_home
adb shell input keyevent KEYCODE_SLEEP; sleep 5; adb shell input keyevent KEYCODE_WAKEUP; adb shell wm dismiss-keyguard; sleep 4; shot after_lock
adb emu gsm call 5551234 > /dev/null; sleep 5; adb emu gsm cancel 5551234 > /dev/null; sleep 3; shot after_call
turns 4 offline2; sleep 14; shot offline_result; note match; back 12; shot after_result

echo "## killed and opened again"
adb shell am force-stop $pkg; sleep 2; start; sleep 25; shot reopened; note reopened
claim

echo "## online, with the network cut for 8 seconds"
tap 136 1224; sleep 1; tap 360 1102; sleep 5; shot searching; sleep 22; shot online; turns 1 online
adb shell svc wifi disable; adb shell svc data disable; sleep 8; shot cut; adb shell svc wifi enable; adb shell svc data enable; sleep 12; shot reconnected
turns 5 online2 14; sleep 5; shot online_result; note online

echo "## small phone"
adb shell am force-stop $pkg; adb shell wm size 720x1280; adb shell wm density 320; start; sleep 25; shot small_phone
adb shell wm size 1080x2400; adb shell wm density 420

if [ -f "${OLD_APK:-}" ]; then
	echo "## update over the last version"
	adb uninstall $pkg; command adb install "$OLD_APK"; start; skip_intro; note old
	adb shell input keyevent KEYCODE_HOME; sleep 3 # like a player who opens the store to update
	command adb install -r "$apk"; start; sleep 25; shot updated; note updated
fi
