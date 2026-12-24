#!/usr/bin/env sh
# Puts probe.gd into this checkout as an autoload. Only for the emulator's test APK: never commit the result.
set -eu
cp tools/emulator/probe.gd src/probe.gd
sed -i 's|^\[autoload\]$|[autoload]\n\nProbe="*res://src/probe.gd"|' project.godot
grep -q '^Probe=' project.godot
