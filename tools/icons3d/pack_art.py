"""Printed front of the card packs (flat texture for render.py). Run with a Python that has Pillow + libraqm.
usage: pack_art.py <repo> <out_dir>"""
import math
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

REPO, OUT = sys.argv[1], sys.argv[2]
W, H = 1000, 1460
PACKS = {
    "pack_s": ("sasanian_rider", (24, 150, 142), (4, 62, 74), "پهلوان"),
    "pack_m": ("dariush", (64, 70, 205), (20, 16, 84), "شاهان"),
    "pack_l": ("simorgh", (196, 40, 58), (74, 6, 38), "سیمرغ"),
}
GOLD, GOLD_DARK = (255, 214, 120), (176, 108, 30)


def star(cx, cy, r):
    return [(cx + (r if i % 2 == 0 else r * 0.76) * math.cos(math.pi * i / 8), cy + (r if i % 2 == 0 else r * 0.76) * math.sin(math.pi * i / 8)) for i in range(16)]


def arch(d, box, fill, width=0):
    x0, y0, x1, y1 = box
    w, cx = x1 - x0, (x0 + x1) / 2
    pts = [(x0, y1)]
    for i in range(41):  # تیزه‌دار: دو کمان
        t = i / 40
        pts.append((x0 + w / 2 * (1 - math.cos(t * math.pi / 2)) ** 0.9, y0 + w * 0.42 * (1 - math.sin(t * math.pi / 2))))
    pts += [(2 * cx - x, y) for x, y in reversed(pts)]
    if width:
        d.line(pts + [pts[0]], fill=fill, width=width, joint="curve")
    else:
        d.polygon(pts, fill=fill)


for name, (card, top, bottom, title) in PACKS.items():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    pattern = Image.new("L", (W, H), 0)
    p = ImageDraw.Draw(pattern)
    for j in range(-1, 14):
        for i in range(-1, 10):
            p.line(star(i * 125, j * 125, 56) + [star(i * 125, j * 125, 56)[0]], fill=80, width=5)
            p.line(star(i * 125 + 62, j * 125 + 62, 20) + [star(i * 125 + 62, j * 125 + 62, 20)[0]], fill=60, width=4)
    img.paste(Image.new("RGB", (W, H), GOLD), (0, 0), pattern)
    fg = Image.open(f"{REPO}/assets/art/cards/{card}_fg.webp").convert("RGBA")
    art = Image.open(f"{REPO}/assets/art/cards/{card}_bg.jpg").convert("RGB").resize(fg.size, Image.LANCZOS)
    box = (130, 215, 870, 1105)
    bw, bh = box[2] - box[0], box[3] - box[1]
    k = max(bw / art.width, bh / art.height)
    size = (int(art.width * k) + 1, int(art.height * k) + 1)
    art, fg = art.resize(size, Image.LANCZOS), fg.resize(size, Image.LANCZOS)
    left = (art.width - bw) // 2
    art = art.crop((left, 0, left + bw, bh))
    layer = Image.new("RGB", (W, H))
    layer.paste(art, box[:2])
    mask = Image.new("L", (W, H), 0)
    arch(ImageDraw.Draw(mask), box, 255)
    shadow = mask.filter(ImageFilter.GaussianBlur(26)).point(lambda v: int(v * 0.7))
    img.paste(Image.new("RGB", (W, H), (6, 4, 20)), (0, 12), shadow)
    img.paste(layer, (0, 0), mask)
    d = ImageDraw.Draw(img)
    arch(d, box, GOLD_DARK, 26)
    arch(d, box, GOLD, 14)
    # پهلوان جلوتر از قاب: سرش از تاق بیرون می‌زند
    hero = Image.new("RGBA", (W, H))
    hero.paste(fg, (box[0] - left, box[1]))
    keep = Image.new("L", (W, H), 0)
    ImageDraw.Draw(keep).rectangle((box[0] + 12, 0, box[2] - 12, box[3]), fill=255)
    hero.putalpha(ImageChops.multiply(hero.getchannel("A"), keep))
    img.paste(hero, (0, 0), hero)
    d = ImageDraw.Draw(img)
    # نوار نام
    d.polygon([(70, 1180), (120, 1095), (880, 1095), (930, 1180), (880, 1265), (120, 1265)], fill=(12, 10, 42), outline=GOLD, width=9)
    font = ImageFont.truetype(f"{REPO}/assets/fonts/lalezar/Lalezar-Regular.ttf", 142)
    d.text((W / 2, 1172), title, font=font, fill=(255, 232, 160), anchor="mm", direction="rtl", language="fa")
    img.save(f"{OUT}/{name}_print.png")
    face = Image.open(f"{REPO}/assets/art/cards/{card}_bg.jpg").convert("RGB").resize(fg.size, Image.LANCZOS)
    face.paste(fg, (0, 0), fg)
    face.save(f"{OUT}/{name}_card.png")
