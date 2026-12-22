"""Flat textures for render.py: the foil print of the card packs (no text) and the card faces of the "cards" icon.
usage: pack_art.py <repo> <out_dir>"""
import math
import sys
from PIL import Image, ImageDraw, ImageFilter

REPO, OUT = sys.argv[1], sys.argv[2]
W, H = 1000, 1460
PACKS = {
    "pack_s": ("sasanian_rider", (20, 205, 190), (0, 92, 108)),
    "pack_m": ("dariush", (62, 98, 255), (16, 22, 140)),
    "pack_l": ("simorgh", (255, 44, 66), (128, 0, 44)),
}


def star(cx, cy, r):
    return [(cx + (r if i % 2 == 0 else r * 0.76) * math.cos(math.pi * i / 8), cy + (r if i % 2 == 0 else r * 0.76) * math.sin(math.pi * i / 8)) for i in range(16)]


for name, (card, top, bottom) in PACKS.items():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    pattern = Image.new("L", (W, H), 0)  # گره هم‌رنگ فویل، فقط کمی روشن‌تر
    p = ImageDraw.Draw(pattern)
    for j in range(-1, 8):
        for i in range(-1, 6):
            p.line(star(i * 250, j * 250, 112) + [star(i * 250, j * 250, 112)[0]], fill=36, width=11)
            p.line(star(i * 250 + 125, j * 250 + 125, 40) + [star(i * 250 + 125, j * 250 + 125, 40)[0]], fill=28, width=9)
    img.paste(Image.new("RGB", (W, H), (255, 240, 210)), (0, 0), pattern)
    glow = Image.new("L", (W, H), 0)  # هاله‌ی روشن پشت نشان
    ImageDraw.Draw(glow).ellipse((140, 370, 860, 1090), fill=120)
    img.paste(Image.new("RGB", (W, H), tuple(min(255, c + 90) for c in top)), (0, 0), glow.filter(ImageFilter.GaussianBlur(110)))
    img.save(f"{OUT}/{name}_print.png")
    fg = Image.open(f"{REPO}/assets/art/cards/{card}_fg.webp").convert("RGBA")
    face = Image.open(f"{REPO}/assets/art/cards/{card}_bg.jpg").convert("RGB").resize(fg.size, Image.LANCZOS)
    face.paste(fg, (0, 0), fg)
    face.save(f"{OUT}/{name}_card.png")
