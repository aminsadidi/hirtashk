"""Card back «سفره‌ی نوروز», cut from the game's own Nowruz painting. usage: nowruz_back.py <repo>"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
R = sys.argv[1] + "/assets/art/"
W, H, K = 200, 280, 4
w, h = W * K, H * K
src = Image.open(R + "festival/nowruz.jpg").convert("RGB").crop((158, 60, 158 + 300, 480))
art = ImageEnhance.Color(src.resize((w, h), Image.LANCZOS)).enhance(1.12)
back = Image.new("RGB", (w, h), (18, 84, 92))
d = ImageDraw.Draw(back)
gold, dark = (240, 196, 98), (9, 46, 56)
for y in range(0, h + 80, 80):  # tile lattice of eight pointed stars behind the arch
    for x in range(0, w + 80, 80):
        for turn in (0, np.pi / 4):
            d.polygon([(x + 27 * np.cos(turn + a * np.pi / 2), y + 27 * np.sin(turn + a * np.pi / 2)) for a in range(4)], outline=(66, 156, 158), width=3)
mask = Image.new("L", (w, h), 0)
m = ImageDraw.Draw(mask)
arch = [(92, h - 92), (92, 330)]
for t in np.linspace(0, 1, 40):  # pointed Persian arch
    arch.append((92 + (w / 2 - 92) * t, 330 - 225 * np.sin(t * np.pi / 2) ** .8 * (.82 + .18 * t)))
arch += [(w - x, y) for x, y in reversed(arch)]
m.polygon(arch, fill=255)
edge = Image.new("L", (w, h), 0)
ImageDraw.Draw(edge).line(arch + [arch[0]], fill=255, width=20, joint="curve")
shadow = edge.filter(ImageFilter.GaussianBlur(16))
back.paste(dark, (0, 0), shadow)
back.paste(art, (0, 0), mask)
back.paste(gold, (0, 0), edge)
d = ImageDraw.Draw(back)
d.rounded_rectangle((20, 20, w - 20, h - 20), 44, outline=gold, width=14)
d.rounded_rectangle((44, 44, w - 44, h - 44), 32, outline=(250, 226, 160), width=4)
back.resize((W, H), Image.LANCZOS).save(R + "looks/back_nowruz.webp", quality=90, method=6)
