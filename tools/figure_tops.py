#!/usr/bin/env python3
"""Where each hero's head starts inside its picture (share of the height), so every hero breaks out of the frame by the same amount.
Run after adding figures (needs Pillow): python3 tools/figure_tops.py   -> src/game/board/figure_tops.gd"""
import glob, os
from PIL import Image

DEFAULT = 0.07
rows = []
for f in sorted(glob.glob("assets/art/cards/*_fg.webp") + glob.glob("assets/art/cards/*_fg.png")):
    alpha = Image.open(f).convert("RGBA").getchannel("A").resize((100, 200)).load()
    # a hero's head, not a thin spear tip or a lone feather
    top = next((y for y in range(200) if sum(alpha[x, y] > 128 for x in range(100)) >= 9), 0) / 200
    if abs(top - DEFAULT) >= 0.01:
        rows.append('\t"%s": %.3f,' % (os.path.splitext(os.path.basename(f))[0], top))
open("src/game/board/figure_tops.gd", "w").write(
    "class_name FigureTops\nextends RefCounted\n"
    "## سر پهلوان در نقاشی‌اش از کجا شروع می‌شود (کسر بلندی)؛ ساخته‌ی tools/figure_tops.py، دستی عوض نشود.\n\n"
    "const DEFAULT: float = %s\nconst TOPS: Dictionary = {\n%s\n}\n\n\n"
    "static func of(path: String) -> float:\n\treturn TOPS.get(path.get_file().get_basename(), DEFAULT)\n" % (DEFAULT, "\n".join(rows)))
print(len(rows), "figures")
