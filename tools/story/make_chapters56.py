"""Khan pictures of chapters 5 and 6, composed from the game's own card and place paintings:
the forgotten hero is still an ash grey shadow in a living place. usage: make_chapters56.py <repo>"""
import sys
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
R = sys.argv[1] + "/assets/art/"
W, H = 512, 768
FACE_Y = .36
KHANS = [  # hero, place, place focus, where the face was when the whole figure stood on the lower edge
    ("persepolis_architect", "takht_jamshid", .5, (0.54, 0.5)),
    ("chapar", "kavir_lut", .5, (0.44, 0.35)),
    ("ariobarzan", "tange_pars", .5, (0.56, 0.585)),
    ("shapur", "shushtar_mills", .5, (0.57, 0.56)),
    ("anushirvan", "ivan_madain", .45, (0.54, 0.42)),
    ("yaqub_leys", "narin_castle", .5, (0.44, 0.48)),
    ("nader_shah", "sahand", .5, (0.465, 0.55)),
    ("amir_kabir", "tabriz", .4, (0.56, 0.42)),
    ("mashruteh_fadai", "tabriz", .8, (0.52, 0.355)),
    ("sattar_khan", "sahand", .3, (0.52, 0.54)),
    ("bibi_maryam", "tange_pars", .8, (0.53, 0.55)),
    ("raisali_delvari", "persian_gulf", .4, (0.53, 0.52)),
    ("jangali_fighter", "gilan_forest", .5, (0.475, 0.36)),
    ("hirtashk", "zurkhaneh", .5, (0.6, 0.585)),
]


def figure(hero):
    if hero == "hirtashk":
        return Image.open(R + "prologue/hirtashk_fg.webp").convert("RGBA")
    return Image.open(R + "cards/%s_fg.webp" % hero).convert("RGBA")


rng = np.random.default_rng(7)
for i, (hero, place, focus, face) in enumerate(KHANS):
    im = Image.open(R + "locations/%s.jpg" % place).convert("RGB")
    k = max(W / im.width, H / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    x = round((im.width - W) * focus)
    im = im.crop((x, 0, x + W, H))
    im = ImageEnhance.Brightness(im.filter(ImageFilter.GaussianBlur(1.6))).enhance(.72)
    f = figure(hero)
    f = f.crop(f.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    k = min(W * 1.0 / f.width, H * .74 / f.height)
    top = H - f.height * k + (0 if f.height * k > H * .6 else -40)
    fx, fy = (face[0] * W - (W - f.width * k) / 2) / k, (face[1] * H - top) / k  # the face in the figure's own pixels
    # the story map shows a strip a third from the top: the face goes there and the figure still reaches the lower edge
    k = max(k, min(k * 1.45, (H - H * FACE_Y) / (f.height - fy)))
    f = f.resize((round(f.width * k), round(f.height * k)), Image.LANCZOS)
    at = [round(W * .52 - fx * k), round(H * FACE_Y - fy * k)]
    at[1] = max(at[1], H - f.height)
    full = Image.new("RGBA", (W, H))
    whole = f.copy()
    full.paste(whole, tuple(at))
    a = np.asarray(full.getchannel("A")).astype(float) / 255
    c = np.asarray(ImageEnhance.Color(full.convert("RGB")).enhance(.12)).astype(float) * np.array([.74, .82, 1.05])
    out = np.asarray(im).astype(float)
    # a pale rim of ash light around the shadow
    big = a
    rim = np.asarray(Image.fromarray((big * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(16))).astype(float) / 255
    out = out * (1 - .45 * rim[..., None]) + np.array([120, 150, 215]) * (.42 * rim * (1 - big))[..., None]
    layer = c
    # the shadow crumbles into ash at the bottom
    y = np.linspace(0, 1, H)[:, None]
    crumble = np.clip((y - .8) / .2, 0, 1)
    big = big * (1 - crumble * .75)
    out = out * (1 - big[..., None]) + layer * big[..., None]
    ash = np.zeros((H, W))
    for _ in range(150):
        px, py, r = rng.integers(8, W - 8), rng.integers(8, H - 8), rng.uniform(.7, 2.6)
        yy, xx = np.ogrid[max(py - 6, 0):py + 7, max(px - 6, 0):px + 7]
        ash[max(py - 6, 0):py + 7, max(px - 6, 0):px + 7] += (np.clip(1.2 - np.hypot(yy - py, xx - px) / r, 0, 1) * rng.uniform(.25, .8))[:H, :W]
    out = out + np.array([210, 220, 245]) * np.clip(ash, 0, 1)[..., None] * .7
    k = np.clip((y - .66) / .34, 0, 1)[..., None] * .55
    out = out * (1 - k) + np.array([30, 20, 70]) * k
    pic = Image.fromarray(out.clip(0, 255).astype("uint8"))
    name = "%d_khan_%d" % (5 + i // 7, i % 7 + 1)
    pic.save(R + "story/c%s.jpg" % name, quality=80, optimize=True)
