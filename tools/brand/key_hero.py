"""Cuts a figure out of its green-screen painting, optionally as a square for the icon.
Usage: python key_hero.py IN.png OUT.png [LEFT TOP SIDE]   (Drive: hirtashk-art; the icon is hirtashk_angry_v02.png 95 120 820)"""
import sys
import numpy as np
from PIL import Image

im = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
over = g - np.maximum(r, b)
alpha = np.clip(1.0 - (over - 20.0) / 150.0, 0.0, 1.0)
im[..., 1] = np.minimum(g, np.maximum(r, b) + 4.0)  # green spill
out = Image.fromarray(np.dstack([im, alpha * 255.0]).clip(0, 255).astype(np.uint8), "RGBA")
if len(sys.argv) > 3:
    x, y, side = map(int, sys.argv[3:6])
    out = out.crop((x, y, x + side, y + side)).resize((1600, 1600), Image.LANCZOS)
out.save(sys.argv[2])
