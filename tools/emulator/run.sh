#!/usr/bin/env bash
# Boots an Android emulator, installs the APK and plays it with real touches.
# Usage: tools/emulator/run.sh API APK OUT_DIR   (needs KVM and the Android SDK in $ANDROID_HOME)
# With SCENARIO=<name in play.py> the APK is the test build (x86_64, with probe.gd), so every Android version can run it.
# Without it the APK is the signed one players get (arm64, run through the phone's own ARM translation) and scenario.sh plays it.
# SIZE, DENSITY, RAM (MB) and CORES describe the phone; IMAGE is the kind of system image.
set -u
# a stuck phone must not hang the job
adb() { timeout 60 adb "$@"; }
api="$1"; apk="$2"; out="$3"
pkg=ir.hirtashk.game
mkdir -p "$out"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p "$ANDROID_AVD_HOME"
image="system-images;android-$api;${IMAGE:-google_apis};x86_64"
yes | sdkmanager --licenses > /dev/null 2>&1
sdkmanager "$image" emulator platform-tools > /dev/null
echo no | avdmanager create avd -f -n phone -k "$image" -d pixel_4 > /dev/null
# a runner of a private repository has 2 cores, not 4
[ "${CORES:-4}" -le "$(nproc)" ] || CORES=$(nproc)
emulator -avd phone -no-window -no-audio -no-boot-anim -no-snapshot -gpu "${GPU:-swangle_indirect}" -memory "${RAM:-4096}" -cores "${CORES:-4}" > "$out/emulator.txt" 2>&1 &
for i in $(seq 1 100); do
	[ "$(timeout 5 adb shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" = 1 ] && break
	pgrep -f qemu-system > /dev/null || [ "$i" -lt 5 ] || { echo "::error::the emulator stopped"; tail -30 "$out/emulator.txt"; exit 1; }
	sleep 3
done
[ "$i" -lt 100 ] || { echo "::error::no boot"; tail -30 "$out/emulator.txt"; exit 1; }
echo "booted after about $((i * 3)) s"
adb shell getprop ro.product.cpu.abilist
adb shell wm size "${SIZE:-1080x2400}"
adb shell wm density "${DENSITY:-420}"
adb shell settings put global window_animation_scale 0
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1 # "System UI isn't responding" of a slow emulator covers the game
# a phone that has just booted still puts on its wallpaper colours, and Android rebuilds every open window for that:
# the first start would be cut off. A player's phone has long finished booting.
for i in $(seq 1 24); do
	load="$(adb shell cat /proc/loadavg | cut -d. -f1)"
	[ "$i" -gt 4 ] && [ "${load:-99}" -lt "${CORES:-4}" ] && break
	sleep 5
done
echo "settled after about $((i * 5)) s, load ${load:-?}"
adb root > /dev/null; sleep 4; adb wait-for-device # restarts adbd, so before logcat
adb logcat -G 16M; adb logcat -c; command adb logcat -v time > "$out/logcat.txt" &

n=0
shot() { n=$((n + 1)); adb exec-out screencap -p > "$out/$(printf %02d $n)_$1.png"; echo "shot $n $1 pid=$(adb shell pidof $pkg | tr -d '\r')"; }
# the game is designed at 720x1600; the emulated screen is 1.5 times that
tap() { adb shell input tap $(($1 * 3 / 2)) $(($2 * 3 / 2)); }
drag() { adb shell input swipe $(($1 * 3 / 2)) $(($2 * 3 / 2)) $(($3 * 3 / 2)) $(($4 * 3 / 2)) "${5:-500}"; }
start() { adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 2>&1 | tail -1; }
fail=0

command adb install "$apk" || { echo "::error::install failed"; exit 1; }
if [ -n "${SCENARIO:-}" ]; then
	python3 tools/emulator/play.py "$SCENARIO" "$out" || fail=1
else
	# shellcheck source=/dev/null
	. tools/emulator/scenario.sh
fi

# A game that keeps working behind other apps makes the whole phone slow. CPU ticks are 1/100 s.
# A slow phone sometimes answers with nothing; counting that as 0 would report the whole life of the game as background work.
ticks() {
	local t
	for _ in 1 2 3 4 5; do
		t=$(adb shell cat "/proc/$1/stat" 2>/dev/null | tr -d '\r' | awk 'NF > 15 {print $14 + $15}')
		[ -n "$t" ] && { echo "$t"; return; }
		sleep 1
	done
}
adb shell input keyevent KEYCODE_HOME; sleep 6
pid=$(adb shell pidof $pkg | tr -d '\r')
if [ -n "$pid" ]; then
	from=$(ticks "$pid"); sleep 20; to=$(ticks "$pid")
	if [ -z "$from" ] || [ -z "$to" ]; then
		echo "::error::could not read how much the game works in the background ('$from' '$to')"; fail=1
	else
		echo "behind other apps: $(((to - from) / 20))% of one core ($from -> $to)"
		if [ $((to - from)) -gt 100 ]; then echo "::error::the game keeps working in the background"; fail=1; fi
	fi
fi
adb shell dumpsys meminfo $pkg | grep -E "TOTAL|Graphics|Native Heap" | head -4
# only our own process: other apps on the emulator crash now and then
if grep -E "Process: $pkg|Fatal signal.*hirtashk|ANR in $pkg|SCRIPT ERROR" "$out/logcat.txt"; then echo "::error::the game crashed or logged a script error"; fail=1; fi
[ -n "$(adb shell pidof $pkg)" ] || { echo "::error::the game is not running at the end"; fail=1; }
grep -E "godot|Godot" "$out/logcat.txt" | tail -80
adb emu kill > /dev/null 2>&1
pkill -f "adb logcat"; pkill -f qemu-system
exit $fail
