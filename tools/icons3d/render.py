"""Renders the 3D reward and navigation icons to transparent PNGs (Blender as a module: pip install bpy).
usage: render.py <repo> <tex_dir> <out_dir> <size> <samples> <name...>"""
import math
import random
import sys
import bpy

REPO, TEX, OUT, SIZE, SAMPLES, NAMES = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]), sys.argv[6:]


def reset(cam_z=0.0, scale=2.4, tilt=12.0, aspect=1.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = SAMPLES
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.render.film_transparent = True
    s.render.resolution_x = int(SIZE * aspect)
    s.render.resolution_y = SIZE
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale
    a = math.radians(tilt)
    cam.location = (0, -10 * math.cos(a), cam_z + 10 * math.sin(a))
    cam.rotation_euler = (math.pi / 2 - a, 0, 0)
    s.collection.objects.link(cam)
    s.camera = cam
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    n, l = w.node_tree.nodes, w.node_tree.links
    # آسمان گرم بالا، بنفش پایین: تا فلز چیزی برای بازتاب داشته باشد
    coord, sep, ramp = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeValToRGB")
    l.new(coord.outputs["Generated"], sep.inputs[0])
    m = n.new("ShaderNodeMapRange")
    m.inputs[1].default_value = -1
    l.new(sep.outputs["Z"], m.inputs[0])
    l.new(m.outputs[0], ramp.inputs[0])
    e = ramp.color_ramp.elements
    e[0].color, e[1].color = (0.10, 0.07, 0.22, 1), (1.0, 0.93, 0.8, 1)
    mid = e.new(0.5)
    mid.color = (0.42, 0.3, 0.36, 1)
    bg = n.get("Background") or n.new("ShaderNodeBackground")
    l.new(ramp.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 0.5
    light((-3, -4, 5), 300, (1, 0.93, 0.8), 2.2)
    light((4, -2, 2.5), 110, (0.6, 0.72, 1), 2.0)
    light((1.5, 4, 4), 420, (1, 0.8, 0.5), 2.0)
    return s


def light(at, power, color, size):
    o = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA"))
    o.data.energy, o.data.color, o.data.size = power, color, size
    o.location = at
    from mathutils import Vector
    o.rotation_euler = (-Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def mat(color, rough=0.5, metal=0.0, sheen=0.0, coat=0.0, bump=0.0, bump_scale=60.0, image=None, emit=0.0):
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Sheen Weight"].default_value = sheen
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.12
    if emit:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = emit
    if image:
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(image)
        l.new(t.outputs[0], b.inputs["Base Color"])
    if bump:
        noise, bn = n.new("ShaderNodeTexNoise"), n.new("ShaderNodeBump")
        noise.inputs["Scale"].default_value = bump_scale
        noise.inputs["Detail"].default_value = 6
        bn.inputs["Strength"].default_value = bump
        bn.inputs["Distance"].default_value = 0.02
        l.new(noise.outputs[0], bn.inputs["Height"])
        l.new(bn.outputs[0], b.inputs["Normal"])
    return m


def gold(rough=0.24):
    return mat((1.0, 0.62, 0.16), rough, 1.0)


def mesh(name, verts, faces, material, uvs=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    if uvs:
        layer = me.uv_layers.new()
        for loop in me.loops:
            layer.data[loop.index].uv = uvs[loop.vertex_index]
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(material)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def grid(nu, nv, fn, material, wrap=False, uv=False):
    verts = [fn(i / (nu if wrap else nu - 1), j / (nv - 1)) for j in range(nv) for i in range(nu)]
    faces = [(j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu if wrap else nu - 1)]
    uvs = [(i / (nu - 1), j / (nv - 1)) for j in range(nv) for i in range(nu)] if uv else None
    return mesh("g", verts, faces, material, uvs)


def lathe(profile, material, folds=0, seg=192):
    """profile: [(r, z, fold_amount)], smoothed with Catmull-Rom."""
    pts = []
    for i in range(len(profile) - 1):
        a, b, c, d = profile[max(i - 1, 0)], profile[i], profile[i + 1], profile[min(i + 2, len(profile) - 1)]
        for k in range(14):
            t = k / 14
            pts.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    pts.append(profile[-1])

    def at(u, v):
        r, z, f = pts[min(int(round(v * (len(pts) - 1))), len(pts) - 1)]
        th = u * math.tau
        wave = math.cos(folds * th + 0.6 * math.sin(3 * th)) + 0.45 * math.cos((folds * 2 - 3) * th + 1.3)
        r = max(r, 0.0) * (1 + f * wave)
        return (r * math.cos(th), r * math.sin(th), z + f * 0.12 * wave)
    return grid(seg, len(pts), at, material, wrap=True)


def put(o, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    o.scale = (scale,) * 3 if not isinstance(scale, tuple) else scale
    return o


def bevel(o, w, seg=3):
    b = o.modifiers.new("b", "BEVEL")
    b.width, b.segments = w, seg
    return o


def box(size, loc, material, w=0.02, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(material)
    put(o, loc, rot)
    return bevel(o, w)


def torus(R, r, loc, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=96, minor_segments=20)
    o = bpy.context.object
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return put(o, loc, rot)


def ball(r, loc, material):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=48, ring_count=24)
    o = bpy.context.object
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return put(o, loc)


def coin(loc, rot, r=0.17, m=None):
    """سکه با لبه‌ی برجسته و ستاره‌ی هشت‌پر."""
    m = m or gold(0.22)
    def at(u, v):
        th = u * math.tau
        prof = [(0, 0.022), (0.35, 0.022), (0.8, 0.022), (0.84, 0.034), (0.95, 0.034), (1.0, 0.024), (1.0, -0.024), (0.95, -0.034), (0, -0.034)]
        R, z = prof[int(round(v * 8))]
        return (R * r * math.cos(th), R * r * math.sin(th), z * r / 0.17)
    c = grid(64, 9, at, m, wrap=True)
    pts = [(math.cos(i * math.pi / 8) * (0.62 if i % 2 == 0 else 0.44) * r, math.sin(i * math.pi / 8) * (0.62 if i % 2 == 0 else 0.44) * r) for i in range(16)]
    h = r / 0.17
    star = mesh("s", [(x, y, 0.02 * h) for x, y in pts] + [(0, 0, 0.055 * h)], [(i, (i + 1) % 16, 16) for i in range(16)], m, smooth=False)
    for o in (c, star):
        put(o, loc, rot)
    return c


def pouch(cloth, trim, open_=False, coins=5, seed=3):
    rng = random.Random(seed)
    if open_:
        prof = [(0.0, 0.02, 0), (0.45, 0.0, 0.005), (0.78, 0.22, 0.012), (0.84, 0.55, 0.018), (0.7, 0.9, 0.03), (0.6, 1.05, 0.04), (0.72, 1.2, 0.05), (0.8, 1.24, 0.05)]
        lathe(prof, cloth, 13)
        torus(0.61, 0.035, (0, 0, 1.03), trim)
        m = gold(0.2)
        for i in range(46):
            a, q = rng.random() * math.tau, math.sqrt(rng.random())
            coin((q * 0.6 * math.cos(a), q * 0.6 * math.sin(a), 1.05 + 0.42 * (1 - q * q) + rng.random() * 0.06),
                 (rng.uniform(-50, 70), rng.uniform(-45, 45), rng.uniform(0, 360)), 0.17, m)
    else:
        prof = [(0.0, 0.02, 0), (0.48, 0.0, 0.005), (0.82, 0.22, 0.01), (0.88, 0.52, 0.014), (0.72, 0.88, 0.035), (0.4, 1.12, 0.09), (0.24, 1.23, 0.12),
                (0.27, 1.31, 0.13), (0.46, 1.48, 0.15), (0.6, 1.62, 0.17)]
        lathe(prof, cloth, 13)
        for z, r in [(1.2, 0.045), (1.265, 0.04)]:
            torus(0.27, r, (0, 0, z), trim, (4, 3, 0))
        for side, ln in [(-1, 0.42), (1, 0.34)]:  # دو سر بند با منگوله
            curve = bpy.data.curves.new("c", "CURVE")
            curve.dimensions = "3D"
            curve.bevel_depth = 0.028
            sp = curve.splines.new("BEZIER")
            sp.bezier_points.add(2)
            ys = [(side * 0.1, -0.29, 1.21), (side * 0.22, -0.56, 1.1), (side * 0.27, -0.8, 1.1 - ln)]
            for bp, co in zip(sp.bezier_points, ys):
                bp.co, bp.handle_left_type, bp.handle_right_type = co, "AUTO", "AUTO"
            curve.materials.append(trim)
            bpy.context.scene.collection.objects.link(bpy.data.objects.new("cord", curve))
            ball(0.07, (side * 0.27, -0.81, 1.08 - ln), trim)
        # مهر ستاره روی شکم کیسه
        coin((0, -0.875, 0.5), (84, 0, 0), 0.27, trim)
    m = gold(0.2)
    for i in range(coins):
        a = math.radians(-150 + 120 * i / max(coins - 1, 1))
        coin((1.02 * math.cos(a), 0.92 * math.sin(a), 0.05 + 0.05 * (i % 2)), (rng.uniform(-6, 14), rng.uniform(-10, 10), rng.uniform(0, 360)), 0.19, m)
    if coins:
        coin((0.86, -0.62, 0.2), (70, 12, 18), 0.19, m)


def pack(name, foil):
    w, h, seal = 1.0, 1.46, 0.085
    def surf(side):
        def at(u, v):
            x, y = (u - 0.5) * w, (v - 0.5) * h
            edge = min(v, 1 - v) * h
            t = min(max((edge - seal) / 0.34, 0), 1)
            puff = 0.105 * (1 - abs(2 * u - 1) ** 3.2) * (t * t * (3 - 2 * t))
            wr = 0.0
            if 0 < t < 1:  # چین‌های کنار دوخت
                wr = 0.013 * (1 - t) * math.sin(u * 44 + 1.5 * math.sin(u * 9)) * (0.4 + 0.6 * math.sin(math.pi * u))
            crimp = 0.0075 * math.sin(edge * 260) if edge < seal else 0.0
            zig = 0.011 * (1 if int(u * 60) % 2 else -1) if v in (0.0, 1.0) else 0
            return (x, -side * (puff + wr + 0.006) - crimp, y + zig)
        return at
    front = mat((1, 1, 1), 0.33, 0.1, coat=0.55, image=f"{TEX}/{name}_print.png")
    grid(241, 420, surf(1), front, uv=True)
    grid(121, 200, surf(-1), mat(foil, 0.3, 0.8))


def card_box(image, loc, rot, s=1.0):
    w, h = 0.86, 1.2
    b = box((w, 0.035, h), (0, 0, 0), gold(0.3), 0.03)
    face = mesh("f", [(-w / 2 + .05, -0.022, -h / 2 + .05), (w / 2 - .05, -0.022, -h / 2 + .05), (w / 2 - .05, -0.022, h / 2 - .05), (-w / 2 + .05, -0.022, h / 2 - .05)],
                [(0, 1, 2, 3)], mat((1, 1, 1), 0.35, 0, coat=0.6, image=image), [(0.02, 0.05), (0.98, 0.05), (0.98, 0.98), (0.02, 0.98)], smooth=False)
    for o in (b, face):
        put(o, loc, rot, s)


def arch_shape(w, h, spring, y, material, depth=0.05, z0=0.0):
    pts = [(-w, z0), (-w, z0 + spring)]
    pts += [(-w * math.cos(t / 12 * math.pi / 2) ** 0.8 if t < 12 else 0, z0 + spring + (h - spring) * math.sin(t / 12 * math.pi / 2)) for t in range(1, 13)]
    pts += [(-x, z) for x, z in reversed(pts[:-1])]
    n = len(pts)
    v = [(x, y, z) for x, z in pts] + [(x, y + depth, z) for x, z in pts]
    return mesh("a", v, [tuple(range(n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], material, smooth=False)


def home():
    tile, wall, cream = mat((0.005, 0.27, 0.28), 0.22, coat=0.9), mat((0.62, 0.3, 0.09), 0.55, bump=0.25, bump_scale=9), mat((0.86, 0.6, 0.3), 0.5)
    lapis = mat((0.012, 0.03, 0.3), 0.25, coat=0.8)
    box((2.0, 1.0, 0.12), (0, 0, 0.06), cream, 0.03)
    box((1.8, 0.85, 0.85), (0, 0, 0.54), wall, 0.03)
    box((1.92, 0.95, 0.1), (0, 0, 1.0), cream, 0.03)
    box((0.92, 0.3, 1.16), (0, -0.4, 0.7), lapis, 0.03)
    torus_m = gold(0.25)
    arch_shape(0.37, 1.02, 0.55, -0.57, torus_m, z0=0.12)
    arch_shape(0.3, 0.93, 0.5, -0.585, mat((1.0, 0.36, 0.05), 0.6, emit=0.55), z0=0.12)
    for x in (-0.68, 0.68):
        arch_shape(0.15, 0.55, 0.3, -0.44, torus_m, z0=0.24).location.x = x
        arch_shape(0.11, 0.48, 0.27, -0.452, lapis, z0=0.24).location.x = x
        for dx in (-0.2, 0.0, 0.2):  # کنگره‌ی پلکانی
            box((0.15, 0.3, 0.1), (x * 1.06 + dx, -0.25, 1.09), cream, 0.012)
            box((0.07, 0.3, 0.09), (x * 1.06 + dx, -0.25, 1.17), cream, 0.012)
    lathe([(0.42, 1.02, 0), (0.42, 1.22, 0)], cream, 0)
    torus(0.43, 0.035, (0, 0, 1.22), torus_m)
    lathe([(0.42, 1.22, 0), (0.53, 1.42, 0.012), (0.5, 1.64, 0.012), (0.27, 1.88, 0.01), (0.07, 2.02, 0), (0.0, 2.1, 0)], tile, 20)
    ball(0.075, (0, 0, 2.12), torus_m)
    ball(0.045, (0, 0, 2.23), torus_m)


def shop():
    wood, dark = mat((0.42, 0.19, 0.07), 0.55, bump=0.3, bump_scale=14), mat((0.2, 0.08, 0.03), 0.6)
    red, cream, g = mat((0.42, 0.012, 0.03), 0.6), mat((0.86, 0.66, 0.38), 0.6), gold(0.22)
    box((1.9, 0.75, 0.72), (0, 0, 0.36), wood, 0.03)
    for x in (-0.6, 0, 0.6):
        box((0.52, 0.05, 0.5), (x, -0.38, 0.36), dark, 0.02)
        coin((x, -0.42, 0.36), (90, 0, 0), 0.15, g)
    box((2.05, 0.9, 0.09), (0, -0.03, 0.76), cream, 0.03)
    for x in (-0.9, 0.9):
        box((0.09, 0.09, 1.1), (x, -0.3, 1.25), g, 0.02)
    n = 7
    for i in range(n):  # سایه‌بان راه‌راه با لبه‌ی گرد
        x0, x1 = -1.15 + 2.3 * i / n, -1.15 + 2.3 * (i + 1) / n
        def at(u, v, x0=x0, x1=x1):
            x = x0 + (x1 - x0) * u
            if v < 0.7:
                t = v / 0.7
                return (x, 0.35 - 1.05 * t, 2.22 - 0.42 * t * t - 0.08 * t)
            t = (v - 0.7) / 0.3
            return (x, -0.7, 1.72 - t * (0.13 + 0.15 * math.sin(math.pi * u)))
        o = grid(17, 41, at, red if i % 2 == 0 else cream)
        sol = o.modifiers.new("s", "SOLIDIFY")
        sol.thickness = 0.03
    rng = random.Random(5)
    for i in range(30):
        a, q = rng.random() * math.tau, math.sqrt(rng.random())
        coin((q * 0.52 * math.cos(a), -0.12 + q * 0.26 * math.sin(a), 0.84 + 0.4 * (1 - q)), (rng.uniform(-35, 50), rng.uniform(-35, 35), rng.uniform(0, 360)), 0.17, g)


def cards():
    t = f"{TEX}/"
    card_box(t + "pack_s_card.png", (-0.5, 0.12, 0.6), (0, -20, 0), 1.05)
    card_box(t + "pack_l_card.png", (0.5, 0.06, 0.6), (0, 20, 0), 1.05)
    card_box(t + "pack_m_card.png", (0, -0.06, 0.68), (0, 0, 0), 1.14)


def missions():
    paper, g = mat((0.82, 0.55, 0.27), 0.7, bump=0.15, bump_scale=8), gold(0.25)
    lapis = mat((0.02, 0.05, 0.4), 0.3, coat=0.7)
    grid(40, 60, lambda u, v: ((u - 0.5) * 1.15, -0.05 * math.sin(math.pi * v) - 0.02 * math.sin(v * 9), 0.25 + 1.3 * v), paper)
    for z in (0.2, 1.6):
        roll = lathe([(0.001, -0.6, 0), (0.15, -0.6, 0), (0.15, 0.6, 0), (0.001, 0.6, 0)], paper, 0, 48)
        put(roll, (0, 0.02, z), (0, 90, 0))
        for x in (-0.64, 0.64):
            put(lathe([(0.17, -0.06, 0), (0.19, 0, 0), (0.17, 0.06, 0), (0.001, 0.06, 0)], lapis, 0, 48), (x, 0.02, z), (0, 90, 0))
            ball(0.085, (x * 1.18, 0.02, z), g)
    ink = mat((0.12, 0.04, 0.02), 0.7)
    for i, w in enumerate((0.7, 0.55, 0.7)):
        box((w, 0.02, 0.05), ((0.7 - w) / 2, -0.085, 1.26 - i * 0.2), ink, 0.008)
    seal = mat((0.45, 0.01, 0.02), 0.35, coat=0.5)
    put(lathe([(0.001, 0.05, 0), (0.17, 0.05, 0), (0.24, 0.02, 0.02), (0.24, -0.03, 0.02)], seal, 9, 96), (0.3, -0.13, 0.5), (90, 0, 0))
    coin((0.3, -0.18, 0.5), (90, 0, 0), 0.14, g)


for name in NAMES:
    kind = name.split("_")[0]
    if kind == "pack":
        s = reset(0, 1.62, 0, 0.72)
        pack(name, {"pack_s": (0.03, 0.3, 0.3), "pack_m": (0.07, 0.07, 0.5), "pack_l": (0.45, 0.03, 0.08)}[name])
    elif kind == "pouch":
        s = reset(0.78, 2.42, 16)
        leather = name.startswith("pouch_s")
        cloth = mat((0.2, 0.07, 0.02), 0.5, bump=0.4, bump_scale=26) if leather else mat((0.3, 0.004, 0.022), 0.62, sheen=0.12, bump=0.15, bump_scale=70)
        pouch(cloth, gold(0.3), name.endswith("open"), 3 if leather else 6)
    elif kind == "home":
        s = reset(1.12, 2.65, 12)
        home()
    elif kind == "shop":
        s = reset(1.08, 2.75, 14)
        shop()
    elif kind == "missions":
        s = reset(0.9, 2.1, 6)
        missions()
    elif kind == "cards":
        s = reset(0.62, 2.35, 4)
        cards()
    s.render.filepath = f"{OUT}/{name}.png"
    bpy.ops.render.render(write_still=True)
    print("rendered", name)
