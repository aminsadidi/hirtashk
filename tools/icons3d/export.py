"""Shrinks the renders into the game's WebP files. usage: export.py <repo> <render_dir>"""
import os
import sys
from PIL import Image

REPO, SRC = sys.argv[1], sys.argv[2]
for folder, height, names in [("rewards", 600, ["pack_s", "pack_m", "pack_l", "pouch_s", "pouch_m", "pouch_s_open", "pouch_m_open", "pouch_s_gems", "pouch_m_gems"]), ("nav", 208, ["home", "shop", "cards", "missions", "gem"])]:
    os.makedirs(f"{REPO}/assets/ui/{folder}", exist_ok=True)
    for name in names:
        path = f"{SRC}/{name}.png"
        if not os.path.exists(path):
            print("missing", name)
            continue
        im = Image.open(path).convert("RGBA")
        if folder == "nav":  # قاب تنگ مربعی تا نمادها هم‌اندازه دیده شوند
            im = im.crop(im.getbbox())
            side = max(im.size)
            square = Image.new("RGBA", (side, side))
            square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
            im = square
        im.resize((round(im.width * height / im.height), height), Image.LANCZOS).save(f"{REPO}/assets/ui/{folder}/{name}.webp", quality=90, method=6)
