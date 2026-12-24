# Played by run.sh. Coordinates are in the game's own 720x1600 space.
start
for i in 1 2 3 4 5 6; do sleep 4; shot start; done
for i in $(seq 1 12); do tap 360 1300; sleep 2; tap 360 1300; sleep 2; shot intro; done
adb shell input keyevent KEYCODE_HOME; sleep 4; start; sleep 4; shot resumed
adb shell input keyevent KEYCODE_BACK; sleep 2; shot back
