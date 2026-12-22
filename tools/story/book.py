"""Renders the open Book of Memory. usage: book.py <icons3d_dir> <work_dir> <out.png> <size> <samples>"""
import math, sys
A = sys.argv[:]
sys.path.insert(0, A[1])
sys.argv = ["render.py", "", "", "", A[4], A[5]]
import render as R
import bpy
WORK, OUT = A[2], A[3]
s = R.reset(cam_z=0.15, scale=4.3, tilt=38, aspect=1.45)
leather = R.mat((0.018, 0.05, 0.24), 0.42, coat=0.5, bump=0.5, bump_scale=30)
g = R.gold(0.22)
W, H = 1.62, 2.3
def leaf(side, lift, inset, image, z0):
    def fn(u, v):
        a = u * W * (1 - inset)
        z = z0 + 0.30 * math.sin(min(1, u * 1.15) * math.pi * 0.5) * math.exp(-u * 1.5) * 2.0 + lift * u * u
        return (side * a, (v - 0.5) * H * (1 - inset * 0.6), z)
    m = R.mat((0.93, 0.8, 0.58), 0.75, image=image)
    o = R.grid(40, 6, fn, m, uv=True)
    if side < 0:
        for l in o.data.uv_layers[0].data: l.uv.x = 1 - l.uv.x
    return o
for side in (-1, 1):
    R.box((W + 0.12, H + 0.2, 0.07), (side * (W + 0.12) / 2, 0, -0.02), leather, 0.03)
    for k in range(9): leaf(side, 0.0, 0.05 - k * 0.003, None, 0.03 + k * 0.014)
    leaf(side, 0.02, 0.02, WORK + ("/left.png" if side < 0 else "/right.png"), 0.17)
    for y in (-1, 1):
        R.box((0.34, 0.34, 0.1), (side * (W - 0.02), y * (H / 2 - 0.02), -0.01), g, 0.04, rot=(0, 0, math.pi / 4))
    R.box((0.05, H + 0.24, 0.1), (side * (W + 0.12), 0, -0.02), g, 0.02)
R.light((0, 0.2, 3.2), 34, (1, 0.8, 0.45), 1.2)
s.view_settings.exposure = -0.75
s.render.filepath = OUT
bpy.ops.render.render(write_still=True)
