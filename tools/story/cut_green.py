"""Cuts a green-screen painting out and saves a transparent webp. usage: cut_green.py <in.png> <out.webp> <width> [feather]
feather: pixels to fade at the left and right ends, for figures the painter cut with a straight edge"""
import sys
import numpy as np
from PIL import Image, ImageFilter
im = np.array(Image.open(sys.argv[1]).convert("RGB")).astype(float)
other = np.maximum(im[..., 0], im[..., 2])
spill = np.clip(im[..., 1] - other, 0, 255)
a = 1 - np.clip((spill - 45) / 130, 0, 1)
im[..., 1] = np.where(spill > 45, np.minimum(im[..., 1], other), im[..., 1])
alpha = Image.fromarray((a * 255).astype("uint8")).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
al = np.array(alpha).astype(float)
if len(sys.argv) > 4:
    cols = np.where(al.max(axis=0) > 128)[0]
    n = float(sys.argv[4])
    x = np.arange(al.shape[1])
    ramp = np.clip(np.minimum(x - cols[0], cols[-1] - x) / n, 0, 1)
    al *= ramp * ramp * (3 - 2 * ramp)
out = Image.fromarray(np.dstack([im, al]).clip(0, 255).astype("uint8"), "RGBA")
w = int(sys.argv[3])
out.resize((w, round(w * out.height / out.width)), Image.LANCZOS).save(sys.argv[2], quality=88)
