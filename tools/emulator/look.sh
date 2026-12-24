# Only opens the game and the main pages, slowly: does everything appear?
adb shell getprop ro.hardware.egl; adb shell dumpsys SurfaceFlinger | grep -m1 GLES
start
for i in 1 2 3 4; do sleep 5; shot start; done
adb shell input keyevent KEYCODE_BACK; sleep 15; shot tutorial
adb shell input keyevent KEYCODE_BACK; sleep 20; shot home; tap 360 1165; sleep 10; shot daily
adb shell input keyevent KEYCODE_BACK; sleep 6; shot home2; tap 120 1538; sleep 12; shot cards
adb shell cat /proc/$(adb shell pidof $pkg | tr -d '\r')/status | grep -E "VmRSS|Threads"
