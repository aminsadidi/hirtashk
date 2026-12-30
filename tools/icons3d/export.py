"""Shrinks the renders into the game's WebP files. usage: export.py <repo> <render_dir>"""
import os
import sys
from PIL import Image, ImageEnhance

REPO, SRC = sys.argv[1], sys.argv[2]
for folder, height, names in [("rewards", 600, ["pack_s", "pack_m", "pack_l", "pouch_s", "pouch_m", "pouch_s_open", "pouch_m_open", "pouch_s_gems", "pouch_m_gems"]), ("rewards", 340, ["armband"]), ("nav", 208, ["home", "shop", "cards", "missions", "gem"]), ("league", 256, ["league_clay", "league_copper", "league_silver", "league_gold", "league_lapis", "league_simorgh"])]:
    os.makedirs(f"{REPO}/assets/ui/{folder}", exist_ok=True)
    for name in names:
        path = f"{SRC}/{name}.png"
        if not os.path.exists(path):
            print("missing", name)
            continue
        im = Image.open(path).convert("RGBA")
        if name == "armband":
            im = im.crop(im.getbbox())
        if folder in ("nav", "league"):  # قاب تنگ مربعی تا نمادها هم‌اندازه دیده شوند
            im = im.crop(im.getbbox())
            side = max(im.size)
            square = Image.new("RGBA", (side, side))
            square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
            im = square
        if folder == "league":  # رنگ مدال‌ها سیرتر
            im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.35)).enhance(1.18)
        im.resize((round(im.width * height / im.height), height), Image.LANCZOS).save(f"{REPO}/assets/ui/{folder}/{name}.webp", quality=90, method=6)
