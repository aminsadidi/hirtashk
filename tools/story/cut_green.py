"""Cuts a green-screen painting out and saves a transparent webp. usage: cut_green.py <in.png> <out.webp> <width>"""
import sys
import numpy as np
from PIL import Image, ImageFilter
im = np.array(Image.open(sys.argv[1]).convert("RGB")).astype(float)
other = np.maximum(im[..., 0], im[..., 2])
spill = np.clip(im[..., 1] - other, 0, 255)
a = 1 - np.clip((spill - 45) / 130, 0, 1)
im[..., 1] = np.where(spill > 45, np.minimum(im[..., 1], other), im[..., 1])
alpha = Image.fromarray((a * 255).astype("uint8")).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
out = Image.fromarray(np.dstack([im, np.array(alpha)]).clip(0, 255).astype("uint8"), "RGBA")
w = int(sys.argv[3])
out.resize((w, round(w * out.height / out.width)), Image.LANCZOS).save(sys.argv[2], quality=88)
