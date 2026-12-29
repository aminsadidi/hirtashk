"""Opponent faces for the story battles, cut from the khan pictures. usage: make_faces.py <repo>
Each entry: khan -> (picture, centre x, centre y, width), as fractions of the picture."""
import os
import sys
from PIL import Image
R = sys.argv[1] + "/assets/art/"
F = {
    "c1_1": ("c1_khan_1", .69, .54, .34), "c1_2": ("c1_khan_2", .74, .13, .38), "c1_3": ("c1_khan_3", .77, .13, .42),
    "c1_4": ("c1_khan_4", .79, .37, .27), "c1_5": ("c1_khan_5", .78, .13, .36), "c1_6": ("c1_khan_6", .76, .15, .44),
    "c1_7": ("c4_khan_3", .5, .49, .5),
    "c2_1": ("c2_khan_1", .18, .42, .32), "c2_2": ("c2_khan_2", .85, .43, .28), "c2_3": ("c2_khan_1", .42, .43, .28),
    "c2_4": ("c2_khan_4", .8, .21, .4), "c2_5": ("c2_khan_5", .74, .37, .36), "c2_6": ("c4_khan_4", .52, .4, .48),
    "c2_7": ("c4_khan_4", .52, .34, .75),
    "c3_1": ("c3_khan_3", .67, .39, .36), "c3_2": ("c3_khan_2", .36, .2, .36), "c3_3": ("c3_khan_3", .42, .39, .34),
    "c3_4": ("c3_khan_4", .89, .13, .22), "c3_5": ("c3_khan_5", .31, .3, .32), "c3_6": ("c3_khan_6", .45, .37, .28),
    "c3_7": ("c3_khan_7", .24, .29, .36),
    "c4_1": ("c4_khan_6", .5, .3, .6), "c4_2": ("c4_khan_6", .5, .3, .6), "c4_3": ("c4_khan_3", .5, .49, .5),
    "c4_4": ("c4_khan_4", .52, .4, .48), "c4_5": ("c4_khan_5", .57, .36, .46), "c4_6": ("c4_khan_6", .5, .3, .6),
    "c4_7": ("c4_khan_7", .6, .5, .46),
    "c5_1": ("c5_khan_1", 0.52, 0.385, 0.46),
    "c5_2": ("c5_khan_2", 0.565, 0.37, 0.36),
    "c5_3": ("c5_khan_3", 0.52, 0.39, 0.46),
    "c5_4": ("c5_khan_4", 0.52, 0.37, 0.48),
    "c5_5": ("c5_khan_5", 0.52, 0.37, 0.44),
    "c5_6": ("c5_khan_6", 0.52, 0.4, 0.42),
    "c5_7": ("c5_khan_7", 0.52, 0.37, 0.5),
    "c6_1": ("c6_khan_1", 0.52, 0.37, 0.5),
    "c6_2": ("c6_khan_2", 0.52, 0.37, 0.4),
    "c6_3": ("c6_khan_3", 0.52, 0.35, 0.46),
    "c6_4": ("c6_khan_4", 0.53, 0.35, 0.5),
    "c6_5": ("c6_khan_5", 0.52, 0.375, 0.46),
    "c6_6": ("c6_khan_6", 0.51, 0.36, 0.38),
    "c6_7": ("c6_khan_7", 0.55, 0.35, 0.56),
}
os.makedirs(R + "faces", exist_ok=True)
for name, (src, x, y, w) in F.items():
    im = Image.open(R + "story/%s.jpg" % src)
    half = w * im.width / 2
    cx = min(max(x * im.width, half), im.width - half)
    cy = min(max(y * im.height, half), im.height - half)
    im.crop((round(cx - half), round(cy - half), round(cx + half), round(cy + half))).resize((192, 192), Image.LANCZOS).save(R + "faces/%s.webp" % name, quality=88)
