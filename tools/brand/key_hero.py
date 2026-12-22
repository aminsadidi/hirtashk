"""Cuts Rostam's head and shoulders out of the 1024x1536 green-screen painting (Drive: hirtashk-art, rostam_fg.png).
Usage: python key_hero.py rostam_fg.png hero.png"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

im = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
over = g - np.maximum(r, b)
alpha = np.clip(1.0 - (over - 20.0) / 150.0, 0.0, 1.0)
im[..., 1] = np.minimum(g, np.maximum(r, b) + 4.0)  # green spill
# the mace and the hands would be unreadable scraps at icon size
keep = Image.new("L", (1024, 1536), 255)
ImageDraw.Draw(keep).polygon([(0, 0), (640, 0), (640, 335), (520, 338), (468, 352), (434, 352), (436, 440), (398, 525), (345, 610), (308, 660), (300, 1536), (0, 1536)], fill=0)
keep = np.asarray(keep.filter(ImageFilter.GaussianBlur(1.5))).astype(np.float32) / 255.0
out = np.dstack([im, alpha * keep * 255.0]).clip(0, 255).astype(np.uint8)
Image.fromarray(out, "RGBA").crop((180, 180, 980, 980)).resize((1600, 1600), Image.LANCZOS).save(sys.argv[2])
