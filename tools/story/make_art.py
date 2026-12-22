"""Builds the prologue images from the game's own art: hero pages, tiling smoke and the book page textures.
usage: make_art.py <repo> <work_dir>   (pillow + numpy; then book.py renders the book from <work_dir>)"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
REPO, WORK = sys.argv[1], sys.argv[2]
CARDS, OUT = REPO + "/assets/art/cards/", REPO + "/assets/art/prologue/"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
HEROES = ["rostam", "arash", "kourosh", "amir_kabir", "sohrab", "mirza_kuchak_khan", "tahmineh", "bibi_maryam"]


def tile_noise(n, octaves, base):
    """fbm tiling: noise white-filtered in the frequency domain"""
    f = np.fft.fftfreq(n) * n
    r = np.hypot(*np.meshgrid(f, f))
    s = np.where((r >= base) & (r < base * 2 ** octaves), 1.0 / np.maximum(r, 1) ** 1.75, 0)
    x = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * s).real
    x = (x - x.mean()) / x.std()
    return np.clip(0.5 + x * 0.19, 0, 1)


def parchment(w, h):
    a = np.array(Image.fromarray((tile_noise(256, 6, 1) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)) / 255.0
    c = np.array([236, 208, 156])[None, None] * (0.8 + 0.32 * a[..., None])
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / (min(w, h) * 0.13)
    c = c * (0.62 + 0.38 * np.clip(edge, 0, 1) ** 0.6)[..., None]
    return Image.fromarray(np.clip(c, 0, 255).astype("uint8"))


def star(cx, cy, R, r, n=8, turn=0.0):
    return [(cx + (R if i % 2 == 0 else r) * math.sin(math.pi * i / n + turn), cy - (R if i % 2 == 0 else r) * math.cos(math.pi * i / n + turn)) for i in range(2 * n)]


GOLD, GOLD_D, LAPIS, TEAL = (222, 170, 62), (128, 84, 24), (24, 42, 116), (22, 140, 130)


def frame(d, box, s):
    """tazhib border: gold rules, a lapis band with stars"""
    x0, y0, x1, y1 = box
    d.rectangle((x0 - 17 * s, y0 - 17 * s, x1 + 17 * s, y1 + 17 * s), fill=GOLD_D)
    d.rectangle((x0 - 15 * s, y0 - 15 * s, x1 + 15 * s, y1 + 15 * s), fill=GOLD)
    d.rectangle((x0 - 12 * s, y0 - 12 * s, x1 + 12 * s, y1 + 12 * s), fill=LAPIS)
    step = 15 * s
    for a, b, horiz in ((x0, x1, True), (y0, y1, False)):
        k = max(1, round((b - a) / step))
        for i in range(k + 1):
            p = a + (b - a) * i / k
            for q in ((y0 - 7.5 * s, y1 + 7.5 * s) if horiz else (x0 - 7.5 * s, x1 + 7.5 * s)):
                c = (p, q) if horiz else (q, p)
                d.polygon(star(*c, 4.6 * s, 2.6 * s), fill=GOLD if i % 2 else (90, 214, 200))
    d.rectangle((x0 - 3.4 * s, y0 - 3.4 * s, x1 + 3.4 * s, y1 + 3.4 * s), fill=GOLD)


def hero(name, w, h):
    bg = Image.open(CARDS + name + "_bg.jpg").convert("RGBA")
    bg.alpha_composite(Image.open(CARDS + name + "_fg.webp").convert("RGBA").resize(bg.size))
    k = max(w / bg.width, h / bg.height)
    bg = bg.resize((round(bg.width * k), round(bg.height * k)), Image.LANCZOS)
    x = (bg.width - w) // 2
    return bg.crop((x, 0, x + w, h)).convert("RGB")


def page(name, w=260, h=390):
    S = 2
    im = parchment(w * S, h * S)
    d = ImageDraw.Draw(im)
    b = (34 * S, 34 * S, (w - 34) * S, (h - 34) * S)
    frame(d, b, S)
    im.paste(hero(name, b[2] - b[0], b[3] - b[1]), b[:2])
    # torn, slightly burnt edges
    n = np.array(Image.fromarray((tile_noise(256, 6, 3) * 255).astype("uint8")).resize(im.size, Image.BICUBIC)) / 255.0
    y, x = np.mgrid[0:im.height, 0:im.width]
    e = np.minimum(np.minimum(x, im.width - 1 - x), np.minimum(y, im.height - 1 - y)) / S - n * 13
    out = np.dstack([np.array(im) * np.clip(0.35 + e / 7, 0.25, 1)[..., None], np.clip(e + 0.5, 0, 1) * 255]).astype("uint8")
    Image.fromarray(out, "RGBA").resize((w, h), Image.LANCZOS).save(OUT + "page_%s.webp" % name, quality=88)


for name in HEROES: page(name)
Image.merge("RGB", [Image.fromarray((tile_noise(256, 6, b) * 255).astype("uint8")) for b in (1, 2, 5)]).save(OUT + "smoke.png")
# open-book spread for Blender
L = parchment(800, 1120); d = ImageDraw.Draw(L); b = (110, 120, 690, 1000); frame(d, b, 3); L.paste(hero("rostam", b[2] - b[0], b[3] - b[1]), b[:2]); L.save(WORK + "/left.png")
R = parchment(800, 1120); d = ImageDraw.Draw(R); frame(d, (110, 120, 690, 1000), 3); d.rectangle((110, 120, 690, 1000), fill=(243, 220, 172))
for r_, c in ((230, GOLD_D), (224, GOLD), (208, LAPIS), (150, GOLD), (143, TEAL), (92, GOLD), (84, LAPIS), (40, GOLD)):
    d.polygon(star(400, 560, r_, r_ * 0.74), fill=c)
for y in (200, 250, 870, 920):
    for x in range(180, 640, 40): d.polygon(star(x, y, 9, 5), fill=GOLD if (x // 40) % 2 else LAPIS)
R.save(WORK + "/right.png")

