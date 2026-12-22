"""Khan pictures of chapter 4 («دزدِ نام‌ها»), composed from the game's own paintings. usage: make_chapter4.py <repo>"""
import sys
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
R = sys.argv[1] + "/assets/art/"
W, H = 512, 768


def bg(path, grey=0.0, dark=1.0, focus=0.5, zoom=1.0):
    im = Image.open(R + path).convert("RGB")
    k = max(W / im.width, H / im.height) * zoom
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    x = round((im.width - W) * focus)
    y = (im.height - H) // 2
    im = im.crop((x, y, x + W, y + H))
    return ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(1 - grey)).enhance(dark)


def put(im, path, cx, cy, width, tint=(1, 1, 1), grey=0.0, alpha=1.0):
    f = Image.open(R + path).convert("RGBA")
    w = round(W * width)
    f = f.resize((w, round(w * f.height / f.width)), Image.LANCZOS)
    a = f.getchannel("A")
    c = np.array(ImageEnhance.Color(f.convert("RGB")).enhance(1 - grey)).astype(float) * np.array(tint)
    f = Image.fromarray(c.clip(0, 255).astype("uint8"))
    at = (round(W * cx - w / 2), round(H * cy - f.height / 2))
    glow = Image.new("RGB", f.size, (8, 5, 22))
    im.paste(glow, at, a.filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.6)))
    im.paste(f, at, a.point(lambda v: int(v * alpha)))


def finish(im, n, haze=(40, 24, 90), power=0.5):
    y = np.linspace(0, 1, H)[:, None, None]
    a = np.array(im).astype(float)
    k = np.clip((y - 0.62) / 0.38, 0, 1) * power
    a = a * (1 - k) + np.array(haze) * k
    Image.fromarray(a.clip(0, 255).astype("uint8")).save(R + "story/c4_khan_%d.jpg" % n, quality=88)


a = bg("locations/takht_jamshid.jpg", 0.9, 0.7); put(a, "prologue/hirtashk_fg.webp", 0.5, 0.62, 0.8); finish(a, 1)
a = bg("prologue/farr_thief_bg.jpg"); finish(a, 2, power=0.2)
a = bg("locations/white_div_cave.jpg", 0.2, 0.75); put(a, "prologue/white_div_fg.webp", 0.5, 0.52, 0.98); finish(a, 3)
a = bg("locations/damavand.jpg", 0.5, 0.55); put(a, "prologue/zahhak_fg.webp", 0.5, 0.52, 0.98); finish(a, 4)
a = bg("prologue/farr_thief_bg.jpg", 0.6, 0.5); put(a, "cards/rostam_fg.webp", 0.5, 0.52, 1.0, (0.62, 0.7, 1.0), 1.0); finish(a, 5)
a = bg("prologue/farr_thief_bg.jpg", 0.1, 0.85, zoom=1.5); put(a, "prologue/farr_thief_fg.webp", 0.5, 0.56, 0.7, (0.12, 0.1, 0.24)); finish(a, 6)
a = bg("prologue/farr_thief_bg.jpg", 0.0, 0.6); put(a, "prologue/farr_thief_fg.webp", 0.5, 0.5, 1.02); finish(a, 7, power=0.3)
