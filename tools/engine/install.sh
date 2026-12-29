#!/usr/bin/env sh
# CI only: puts the small engine libraries (tools/engine/build.sh) into the installed Godot Android template, before the export.
# Usage: tools/engine/install.sh LIB_DIR     (LIB_DIR/<abi>/libgodot_android.so)
set -eu
libs="$(cd "$1" && pwd)"
templates="${2:-$HOME/.local/share/godot/export_templates/${GODOT_VERSION:-4.8}.stable}"
zip="$templates/android_source.zip"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
python3 - "$zip" "$libs" "$work/new.zip" <<'P'
import io, os, sys, zipfile
src, libs, out = sys.argv[1:]
swapped = []
abis = [d for d in os.listdir(libs) if d != "linux"]
def copy(zin, zout):
    for i in zin.infolist():
        data = zin.read(i)
        if i.filename.endswith("release/godot-lib.template_release.aar"):
            buf = io.BytesIO()
            with zipfile.ZipFile(io.BytesIO(data)) as a, zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as b:
                copy(a, b)
            data = buf.getvalue()
        elif i.filename.endswith("/libgodot_android.so"):
            new = os.path.join(libs, i.filename.split("/")[-2], "libgodot_android.so")
            if os.path.exists(new):
                print("engine", i.filename, len(data), "->", os.path.getsize(new))
                data = open(new, "rb").read()
                swapped.append(new)
        zout.writestr(i, data, i.compress_type)
with zipfile.ZipFile(src) as a, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as b:
    copy(a, b)
want = len(abis)
if not swapped or len(swapped) != want:
    sys.exit("small engine was not installed: %s" % swapped)
P
mv "$work/new.zip" "$zip"
