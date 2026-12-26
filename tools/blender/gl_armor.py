"""Шлемы, торс, руки, ноги, обувь и то, что носят за спиной."""

import math

from gl_common import (ACCENT, CLOTH, GLOW, HAIR, MATTE, METAL, PAINT, SKIN, WHITE, Geo, Matrix, V, Vector,
                       circle2d, clamp, cone, ellipsoid, lathe, lerp, loft, merge, plate, rbox, ring, rivet, smooth,
                       torus, tube)
from gl_body import (ARM_Y, HC, HR, head_pt, opening, pelvis_pt, shell, surf, torso_band, torso_pt, torso_shell,
                     w_arm, w_leg, w_pelvis, w_skirt, w_torso)

STEEL = (0.66, 0.68, 0.72)
STEEL_L = (0.80, 0.82, 0.85)
IRON = (0.33, 0.33, 0.36)
RUST = (0.55, 0.30, 0.17)
BRASS = (0.86, 0.66, 0.28)
LEATHER = (0.42, 0.24, 0.13)
LEATHER_D = (0.25, 0.15, 0.09)
RUBBER = (0.105, 0.10, 0.11)
RUBBER_L = (0.19, 0.18, 0.19)
BONE = (0.91, 0.85, 0.68)
YELLOW = (0.98, 0.76, 0.08)
ORANGE = (0.97, 0.40, 0.06)


def disc(c, r, thick, color, code, n=10, rot=None, bulge=0.012):
    # накладка: задней стенки нет, она прижата к поверхности
    t = thick / 2
    n = min(n, 6 if r < 0.03 else 8 if r < 0.06 else 10)
    rings = [[V(x * k, y * k, z) for x, y in circle2d(r, n)]
             for k, z in ((1.0, -t), (1.0, t * 0.5), (0.72, t + bulge * 0.6))]
    rings.append([V(0, 0, t + bulge)] * n)
    g = loft(rings, color, code)
    m = Matrix.Translation(c)
    if rot is not None:
        m = m @ rot
    return g.xform(m)


def face_rot(a, lat=0.0):
    return Matrix.Rotation(a, 4, "Y") @ Matrix.Rotation(-lat, 4, "X")


def studs(n, latfn_deg, off, r=0.014, color=STEEL_L):
    g = Geo()
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        aa = a if a <= math.pi else a - 2 * math.pi
        lat = math.radians(latfn_deg(aa))
        p = head_pt(a, lat, off)
        g += rivet(p, p - HC, r, color)
    return g


def neck_strap(color=LEATHER_D):
    pts = [head_pt(math.radians(a), math.radians(l), 0.012) for a, l in
           ((88, 5), (80, -35), (50, -62), (0, -72), (-50, -62), (-80, -35), (-88, 5))]
    return tube(pts, 0.014, n=4, color=color, caps=False)


# ----------------------------------------------------------------- шлемы

def helm_bucket():
    g = lathe([(0.300, 1.655), (0.362, 1.655), (0.366, 1.685), (0.350, 1.70), (0.340, 1.78), (0.352, 1.792),
               (0.350, 1.81), (0.333, 1.82), (0.315, 1.925), (0.330, 1.938), (0.320, 1.962), (0.29, 1.975),
               (0.18, 1.985), (0.0, 1.99)], n=14, color=STEEL, code=METAL)
    g.paint((0.5, 0.51, 0.55), METAL, lambda p: p.y > 1.95 and abs(p.x) + abs(p.z) < 0.35)
    g.paint(RUST, MATTE, lambda p: 1.70 < p.y < 1.78 and p.x > 0.20 and p.z > 0.0)
    for s in (1, -1):
        g += disc(V(s * 0.352, 1.745, 0), 0.034, 0.018, IRON, METAL, 8, face_rot(s * math.pi / 2))
    # дужка болтается под подбородком
    pts = [V(0.362, 1.745, 0.0), V(0.375, 1.55, 0.07), V(0.30, 1.33, 0.20), V(0.15, 1.215, 0.29), V(0, 1.195, 0.31),
           V(-0.15, 1.215, 0.29), V(-0.30, 1.33, 0.20), V(-0.375, 1.55, 0.07), V(-0.362, 1.745, 0.0)]
    g += tube(pts, 0.013, n=5, color=IRON, code=METAL, caps=False)
    g += tube([V(0.075, 1.203, 0.305), V(-0.075, 1.203, 0.305)], 0.028, n=8, color=LEATHER)
    g.rot(rx=-7, pivot=(0, 1.66, 0))
    return g.weight("head")


def helm_pot():
    lat = opening(27, 14, 2)
    g = shell(0.040, lat, 16, 5, STEEL_L, METAL, rim=0.024, rim_color=STEEL)
    for i in range(11):
        a = 2 * math.pi * i / 11 + 0.2
        for la in (46, 63):
            p = head_pt(a + (0.28 if la > 50 else 0), math.radians(la), 0.040)
            g += rivet(p, p - HC, 0.022, (0.14, 0.13, 0.14), MATTE)
    for s in (1, -1):
        pts = [head_pt(s * math.radians(a), math.radians(l), o) for a, l, o in
               ((68, 24, 0.04), (80, 22, 0.13), (100, 22, 0.13), (112, 24, 0.04))]
        g += tube(pts, 0.022, n=6, color=STEEL, code=METAL)
    g += torus((0, 1.895, 0), 0.075, 0.022, 14, 5, STEEL, METAL)
    g += neck_strap()
    g.rot(rx=-6, pivot=tuple(HC))
    return g.weight("head")


def helm_goggles():
    lat = opening(34, -38, -30, 0.95)
    g = shell(0.030, lat, 14, 5, LEATHER, MATTE, rim=0.022, rim_color=LEATHER_D)
    pts = [head_pt(0, math.radians(l), 0.036) for l in (36, 55, 75, 92, 110, 135, 160)]
    g += tube(pts, 0.015, n=5, color=LEATHER_D)
    for s in (1, -1):
        a, l = s * 0.34, math.radians(45)
        p = head_pt(a, l, 0.052)
        rot = face_rot(a, l)
        g += disc(p, 0.082, 0.045, BRASS, METAL, 10, rot, 0.0)
        g += disc(p + rot @ V(0, 0, 0.024), 0.055, 0.02, (0.35, 0.82, 0.88), METAL, 10, rot, 0.022)
        g += rivet(head_pt(s * 1.5, -0.25, 0.04), V(s, 0, 0), 0.03, BRASS)
    band = [head_pt(2 * math.pi * i / 18, math.radians(43), 0.044) for i in range(19)]
    g += tube(band[2:17], 0.020, n=4, color=LEATHER_D, caps=False)
    g += neck_strap()
    return g.weight("head")


def helm_cone():
    g = lathe([(0.262, 1.725), (0.258, 1.74), (0.228, 1.82), (0.196, 1.90), (0.166, 1.975), (0.134, 2.05),
               (0.102, 2.13), (0.072, 2.205), (0.052, 2.25), (0.038, 2.268), (0.0, 2.272)], n=14, color=ORANGE,
              code=MATTE)
    g.paint((0.95, 0.95, 0.92), MATTE, lambda p: 1.82 < p.y < 1.90 or 1.975 < p.y < 2.05)
    base = rbox((0, 1.718, 0), (0.60, 0.05, 0.60), 0.022, (0.86, 0.34, 0.05), MATTE)
    base.deform(lambda v: V(v.x, v.y - 0.55 * (v.x * v.x + v.z * v.z) * 0.55, v.z))
    g += base
    g += neck_strap()
    g.rot(rx=-8, rz=5, pivot=(0, 1.72, 0))
    return g.weight("head")


def _arc_surface(off, a_lim, lats, n, color, code, shape=None):
    """Выпуклая накладка на лице: |азимут| <= a_lim, широты lats."""
    rings = []
    for k, la in enumerate(lats):
        r = []
        for j in range(n + 1):
            a = lerp(-a_lim, a_lim, j / n)
            if shape:
                a *= shape(k / (len(lats) - 1))
            r.append(head_pt(a, math.radians(la), off))
        rings.append(r)
    return loft(rings, color, code, closed=False)


def helm_hockey():
    white = (0.93, 0.91, 0.84)
    lats = (-58, -46, -32, -18, -6, 6, 18, 30, 42, 52)
    width = lambda t: 0.45 + 0.55 * math.sin(math.pi * clamp(t * 0.82 + 0.12)) ** 0.6
    g = _arc_surface(0.040, 1.12, lats, 12, white, MATTE, width)
    g += _arc_surface(0.004, 1.12, (-58, -46), 12, white, MATTE, lambda t: 0.45 + 0.1 * t)
    edge = []
    for k, la in enumerate(lats):
        edge.append(head_pt(1.12 * width(k / 9), math.radians(la), 0.040))
    left = [V(-p.x, p.y, p.z) for p in edge]
    g += tube(edge + list(reversed(left)) + edge[:1], 0.012, n=4, color=(0.55, 0.52, 0.48), caps=False)
    for s in (1, -1):
        p = surf(s * 0.105, 1.52, 0.047)
        g += disc(p, 0.060, 0.012, (0.05, 0.04, 0.05), MATTE, 10, face_rot(s * 0.34), 0.006)
    for x, y in ((0, 1.41), (-0.05, 1.37), (0.05, 1.37), (0, 1.33), (-0.095, 1.40), (0.095, 1.40), (-0.05, 1.31),
                 (0.05, 1.31), (0, 1.455)):
        p = surf(x, y, 0.041)
        g += rivet(p, p - HC, 0.016, (0.08, 0.07, 0.08), MATTE)
    # красные шевроны дома
    for s in (1, -1):
        g += tube([surf(s * 0.02, 1.62, 0.047), surf(s * 0.085, 1.70, 0.047), surf(s * 0.17, 1.715, 0.047)],
                  [0.030, 0.026, 0.008], n=5, color=WHITE, code=ACCENT, flat=0.35, up=(0, 0, 1))
        g += tube([surf(s * 0.15, 1.45, 0.045), surf(s * 0.20, 1.40, 0.045)], [0.022, 0.008], n=5, color=WHITE,
                  code=ACCENT, flat=0.35, up=(0, 0, 1))
    for la in (8, 40):
        pts = [head_pt(math.radians(a), math.radians(la + (6 if 90 < a < 270 else 0)), 0.02) for a in range(62, 299, 26)]
        g += tube(pts, 0.018, n=4, color=LEATHER_D, caps=False)
    g += tube([head_pt(0, math.radians(l), 0.025) for l in (54, 72, 90, 112, 135, 158)], 0.018, n=4,
              color=LEATHER_D, caps=False)
    return g.weight("head")


def helm_welding():
    dark = (0.27, 0.30, 0.33)
    g = shell(0.034, opening(33, 20, -8), 14, 4, (0.36, 0.33, 0.30), METAL, rim=0.02, rim_color=IRON)
    # щиток: часть цилиндра перед лицом
    rings = []
    for y, r in ((1.285, 0.265), (1.32, 0.335), (1.45, 0.372), (1.60, 0.374), (1.70, 0.362), (1.745, 0.33)):
        rings.append([V(r * math.sin(a), y, r * math.cos(a)) for a in [lerp(-1.22, 1.22, j / 10) for j in range(11)]])
    g += loft(rings, dark, METAL, closed=False)
    g += loft([[p * 1.0 - V(p.x, 0, p.z) * 0.07 for p in r] for r in rings], (0.12, 0.12, 0.13), MATTE, closed=False,
              flip=True)
    for r in (rings[0], rings[-1]):
        g += tube(r, 0.017, n=4, color=IRON, code=METAL)
    g += tube([r[0] for r in rings], 0.017, n=4, color=IRON, code=METAL, caps=False)
    g += tube([r[-1] for r in rings], 0.017, n=4, color=IRON, code=METAL, caps=False)
    g += rbox((0, 1.535, 0.376), (0.30, 0.125, 0.04), 0.018, BRASS, METAL)
    g += rbox((0, 1.535, 0.395), (0.245, 0.074, 0.02), 0.008, (0.25, 0.95, 0.55), GLOW)
    for s in (1, -1):
        g += disc(V(s * 0.352, 1.66, 0.12), 0.055, 0.035, BRASS, METAL, 8, face_rot(s * 1.25))
    # предупреждающие полосы
    for i in range(5):
        x = -0.12 + i * 0.06
        g += tube([V(x - 0.02, 1.375, 0.368), V(x + 0.02, 1.425, 0.376)], 0.013, n=4,
                  color=YELLOW if i % 2 == 0 else RUBBER)
    return g.weight("head")


def helm_biker():
    lat = opening(27, -28, -30, 0.95)
    g = shell(0.052, lat, 16, 6, WHITE, PAINT, rim=0.022, rim_color=(0.2, 0.2, 0.22), rim_code=MATTE)
    g.paint((0.16, 0.15, 0.17), MATTE, lambda p: abs(p.x) < 0.065 and p.y > 1.66)
    for i, l in enumerate((48, 68, 90, 112, 134, 156)):
        a, l2 = (0.0, l) if l <= 90 else (math.pi, 180 - l)
        p = head_pt(a, math.radians(l2), 0.05)
        n = (p - HC).normalized()
        g += cone(p, p + n * 0.11, 0.035, 6, STEEL_L, METAL)
    for s in (1, -1):
        g += disc(head_pt(s * 1.55, math.radians(2), 0.062), 0.055, 0.03, STEEL, METAL, 8, face_rot(s * 1.55))
    visor = _arc_surface(0.075, 1.0, (30, 36, 43), 10, (0.25, 0.55, 0.62), METAL)
    g += visor
    g += neck_strap()
    return g.weight("head")


def helm_gasmask():
    rub = (0.20, 0.23, 0.20)
    g = _arc_surface(0.024, 1.35, (-62, -44, -22, 0, 24), 10, rub, MATTE,
                     lambda t: 0.55 + 0.45 * math.sin(math.pi * clamp(t * 0.75 + 0.18)) ** 0.5)
    g += shell(0.02, opening(46, 30, 10), 14, 3, (0.24, 0.27, 0.23), MATTE, rim=0.015, rim_color=rub)
    for s in (1, -1):
        p = surf(s * 0.11, 1.525, 0.040)
        rot = face_rot(s * 0.36)
        g += disc(p, 0.088, 0.035, IRON, METAL, 12, rot, 0.0)
        g += disc(p + rot @ V(0, 0, 0.02), 0.062, 0.015, (0.95, 0.62, 0.12), METAL, 12, rot, 0.025)
        g += disc(p + rot @ V(0.018 * s, 0.022, 0.048), 0.014, 0.006, (1, 0.95, 0.8), GLOW, 6, rot, 0.0)
    # рыло и фильтр
    snout = lathe([(0.115, 0.0), (0.085, 0.06), (0.06, 0.09)], 10, rub, MATTE, cap1=True)
    snout.xform(Matrix.Translation((0, 1.385, 0.255)) @ Matrix.Rotation(math.radians(100), 4, "X"))
    g += snout
    can = lathe([(0.0, 0.0), (0.082, 0.0), (0.09, 0.012), (0.09, 0.05), (0.075, 0.058), (0.09, 0.066), (0.09, 0.095),
                 (0.078, 0.108), (0.0, 0.11)], 10, (0.55, 0.56, 0.50), METAL)
    can.xform(Matrix.Translation((0, 1.362, 0.335)) @ Matrix.Rotation(math.radians(105), 4, "X"))
    g += can
    for la in (-10, 30):
        pts = [head_pt(math.radians(a), math.radians(la), 0.02) for a in range(70, 291, 22)]
        g += tube(pts, 0.016, n=4, color=LEATHER_D, caps=False)
    return g.weight("head")


def _crest(lat0, lat1, height, w, color, code, off=0.04, jag=0.0, n=14, x=0.0):
    rings = []
    for i in range(n + 1):
        t = i / n
        lat = math.radians(lerp(lat0, lat1, t))
        base = V(x, HC.y + (HR.y + off) * math.sin(lat), (HR.z + off) * math.cos(lat))
        nrm = V(0, math.sin(lat) / HR.y, math.cos(lat) / HR.z).normalized()
        h = height * math.sin(math.pi * clamp(t * 0.86 + 0.07)) ** 0.45 - (jag if i % 2 else 0.0)
        rings.append([base + V(w * 0.5, 0, 0), base + V(w, 0, 0) + nrm * h * 0.72, base + nrm * h,
                      base + V(-w, 0, 0) + nrm * h * 0.72, base + V(-w * 0.5, 0, 0)])
    return loft(rings, color, code, cap0=True, cap1=True, flip=True)


def helm_legion():
    lat = opening(29, 6, -14)
    g = shell(0.040, lat, 16, 5, STEEL_L, METAL, rim=0.022, rim_color=BRASS)
    # надбровный козырёк
    brow = [head_pt(math.radians(a), math.radians(33), 0.07) for a in range(-62, 63, 15)]
    g += tube(brow, 0.022, n=5, color=BRASS, code=METAL)
    # назатыльник
    rings = []
    for la, off in ((-12, 0.045), (-24, 0.085), (-33, 0.125)):
        rings.append([head_pt(math.radians(a), math.radians(la), off) for a in range(112, 249, 17)])
    g += loft(rings, STEEL, METAL, closed=False)
    g += loft([[p - (p - HC) * 0.04 for p in r] for r in rings], IRON, METAL, closed=False, flip=True)
    # нащёчники
    for s in (1, -1):
        cheek = []
        for la, a0, a1 in ((14, 62, 98), (-10, 60, 92), (-34, 56, 80), (-46, 58, 68)):
            cheek.append([head_pt(s * math.radians(lerp(a0, a1, j / 3)), math.radians(la), 0.046) for j in range(4)])
        g += loft(cheek, STEEL, METAL, closed=False, flip=(s > 0))
        g += tube([r[0] for r in cheek], 0.011, n=4, color=BRASS, code=METAL)
        g += rivet(head_pt(s * math.radians(88), math.radians(10), 0.05), V(s, 0, 0.1), 0.028, BRASS)
    # щётка гребня
    g += _crest(38, 162, 0.19, 0.050, WHITE, ACCENT, off=0.05, jag=0.022, n=12)
    g += tube([head_pt(0, math.radians(l), 0.055) if l <= 90 else head_pt(math.pi, math.radians(180 - l), 0.055)
               for l in (36, 60, 90, 120, 150, 164)], 0.024, n=5, color=BRASS, code=METAL)
    return g.weight("head")


def helm_murmillo():
    lat = opening(30, -6, -20, 1.0)
    g = shell(0.045, lat, 14, 4, BRASS, METAL)
    # широкие поля
    rim_in, rim_out = [], []
    for j in range(14):
        a = 2 * math.pi * j / 14
        aa = a if a <= math.pi else a - 2 * math.pi
        la = math.radians(lat(aa))
        rim_in.append(head_pt(a, la, 0.042))
        p = head_pt(a, la, 0.135)
        p.y -= 0.035
        rim_out.append(p)
    g += loft([rim_out, rim_in], BRASS, METAL)
    g += loft([rim_in, rim_out], (0.55, 0.42, 0.18), METAL)
    g += tube(rim_out + rim_out[:1], 0.016, n=4, color=STEEL, code=METAL, caps=False)
    # решётка на лице
    for a in (-0.7, -0.24, 0.24, 0.7):
        g += tube([head_pt(a, math.radians(l), o) for l, o in ((30, 0.06), (4, 0.085), (-24, 0.085), (-50, 0.045))],
                  0.012, n=4, color=IRON, code=METAL)
    for l, o in ((4, 0.087), (-30, 0.082)):
        g += tube([head_pt(a, math.radians(l), o) for a in (-1.08, -0.7, -0.24, 0.24, 0.7, 1.08)], 0.012,
                  n=4, color=IRON, code=METAL)
    # высокий гребень-плавник
    g += _crest(40, 150, 0.21, 0.036, STEEL, METAL, off=0.052, n=8)
    g += tube([V(0, 1.99, 0.12), V(0, 2.11, 0.03), V(0, 2.09, -0.14), V(0, 1.93, -0.30), V(0, 1.74, -0.37)],
              [0.03, 0.055, 0.06, 0.048, 0.02], n=6, color=WHITE, code=ACCENT, flat=0.55)
    return g.weight("head")


def helm_warlord():
    lat = opening(36, 4, -26, 0.85)
    g = shell(0.040, lat, 14, 4, IRON, METAL, rim=0.022, rim_color=RUST)
    # череп-маска на лбу
    skull = ellipsoid((0, 1.775, 0.285), (0.165, 0.115, 0.095), 12, 7, BONE, MATTE, vpower=2.3)
    g += skull
    g += rbox((0, 1.675, 0.318), (0.17, 0.07, 0.07), 0.025, BONE, MATTE, taper=1.15)
    for i in range(4):
        x = -0.057 + i * 0.038
        g += cone(V(x, 1.65, 0.335), V(x, 1.59, 0.34), 0.019, 5, BONE, MATTE)
    for s in (1, -1):
        g += disc(V(s * 0.062, 1.78, 0.375), 0.040, 0.02, (0.06, 0.04, 0.04), MATTE, 8, face_rot(s * 0.3), 0.0)
        g += disc(V(s * 0.062, 1.78, 0.39), 0.014, 0.008, (1.0, 0.45, 0.05), GLOW, 6, face_rot(s * 0.3), 0.004)
    # поршни-рога
    for s in (1, -1):
        base = V(s * 0.30, 1.70, 0.0)
        d = V(s * 0.75, 0.65, -0.1).normalized()
        g += tube([base, base + d * 0.14], 0.062, n=8, color=RUST, code=METAL, caps=False)
        g += tube([base + d * 0.14, base + d * 0.165], 0.074, n=8, color=IRON, code=METAL)
        g += tube([base + d * 0.16, base + d * 0.30], 0.034, n=7, color=STEEL_L, code=METAL, caps=False)
        g += cone(base + d * 0.29, base + d * 0.40, 0.05, 7, STEEL, METAL)
    g += studs(7, lambda a: lat(a) + 9, 0.042, 0.02, BRASS)
    return g.weight("head")


# ----------------------------------------------------------------- торс

def strap(path_, r=0.022, color=LEATHER, code=MATTE, off=0.018):
    """Ремень по корпусу: path_ = [(азимут_град, y)]."""
    pts = []
    for i in range(len(path_) - 1):
        a0, y0 = path_[i]
        a1, y1 = path_[i + 1]
        steps = max(1, int(abs(a1 - a0) / 36 + abs(y1 - y0) / 0.16))
        for k in range(steps):
            t = k / steps
            pts.append(torso_pt(math.radians(lerp(a0, a1, t)), lerp(y0, y1, t), off))
    pts.append(torso_pt(math.radians(path_[-1][0]), path_[-1][1], off))
    rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        nrm = V(p.x, 0, p.z).normalized()
        if p.y > 1.17:
            nrm = (nrm + V(0, (p.y - 1.17) * 12, 0)).normalized()
        sd = nrm.cross(d).normalized()
        rings.append([p + sd * r * 1.7, p + nrm * r * 0.55, p - sd * r * 1.7, p - nrm * r * 0.4])
    return loft(rings, color, code, cap0=True, cap1=True)


def torso_rags():
    cloth = (0.92, 0.92, 0.92)

    def top(a):   # высоко на левом плече, низко под правой рукой
        return 1.02 + 0.22 * clamp((math.sin(a) + 0.55) / 1.3)
    g = torso_shell(0.016, 0.705, top, n=16, m=4, color=cloth, code=CLOTH, jag=0.022)
    g.f = [(idx, (0.72, 0.72, 0.72) if (int(g.fc(idx).y * 17) + int(math.atan2(g.fc(idx).x, g.fc(idx).z) * 3)) % 5 == 0
            else c, k) for idx, c, k in g.f]
    g += torso_band(0.0, 0.0, 0.0, 3, m=3) if False else Geo()
    pts = [torso_pt(2 * math.pi * j / 20, top(2 * math.pi * j / 20 if j <= 10 else 2 * math.pi * j / 20 - 2 * math.pi),
                    0.022) for j in range(21) if j % 2 == 0]
    g += tube(pts, 0.018, n=4, color=(0.75, 0.75, 0.75), code=CLOTH, caps=False)
    g += torso_band(0.745, 0.022, 0.016, 12, (0.62, 0.52, 0.36), MATTE, 3)
    # заплата
    g += strap([(12, 0.83), (34, 0.83)], 0.026, (0.55, 0.45, 0.3), MATTE, 0.02)
    return g.weight(w_torso)


def torso_straps():
    g = strap([(-38, 0.715), (0, 0.90), (30, 1.08), (55, 1.19), (100, 1.21), (145, 1.14), (180, 0.95),
               (215, 0.715)], 0.026)
    g += strap([(38, 0.715), (0, 0.90), (-30, 1.08), (-55, 1.19), (-100, 1.21), (-145, 1.14), (-180, 0.95),
                (-215, 0.715)], 0.026, LEATHER_D)
    p = torso_pt(0, 0.905, 0.04)
    g += disc(p, 0.085, 0.03, BRASS, METAL, 10, face_rot(0.0, 0.05), 0.022)
    g += disc(p + V(0, 0, 0.042), 0.028, 0.015, WHITE, PAINT, 8)
    g += torso_band(0.735, 0.018, 0.022, 18, LEATHER_D, MATTE, 4, flat=1.3)
    for a in range(0, 360, 45):
        q = torso_pt(math.radians(a), 0.735, 0.04)
        g += rivet(q, V(q.x, 0, q.z), 0.02, BRASS)
    return g.weight(w_torso)


def torso_tire():
    g = Geo()
    for y, off in ((0.77, 0.030), (0.885, 0.036), (1.0, 0.030)):
        ring_ = torso_band(y, off, 0.05, 14, RUBBER, MATTE, 5, flat=1.12)
        # протектор
        ring_.f = [(idx, RUBBER_L if int((math.atan2(ring_.fc(idx).x, ring_.fc(idx).z) + math.pi) / (2 * math.pi) * 14) % 2
                    else c, k) for idx, c, k in ring_.f]
        g += ring_
    for s in (1, -1):
        g += strap([(s * 40, 1.03), (s * 56, 1.18), (s * 100, 1.215), (s * 140, 1.15), (s * 150, 1.03)], 0.028,
                   LEATHER, MATTE, 0.024)
    for y in (0.83, 0.945):
        for a in (-14, 14):
            p = torso_pt(math.radians(a), y, 0.075)
            g += rivet(p, V(p.x, 0, p.z), 0.022, STEEL)
    g += rbox((0, 0.945, 0.305), (0.14, 0.10, 0.02), 0.008, WHITE, PAINT)
    return g.weight(w_torso)


def torso_chain():
    n, m = 16, 6
    g = torso_shell(0.016, 0.70, 1.215, n=n, m=m, color=STEEL, code=METAL, jag=0.014)
    out = []
    for k, (idx, c, code) in enumerate(g.f):
        row, col = k // n, k % n
        out.append((idx, (0.62, 0.64, 0.69) if row % 2 else (0.52, 0.53, 0.58), code))
    g.f = out
    g += torso_band(1.215, 0.022, 0.024, 16, LEATHER, MATTE, 4)
    g += torso_band(0.735, 0.026, 0.024, 18, LEATHER_D, MATTE, 4, flat=1.2)
    for s in (1, -1):
        g += ellipsoid((s * 0.245, 1.13, 0), (0.095, 0.105, 0.125), 10, 6, (0.55, 0.57, 0.61), METAL, lat0=-30)
    return g.weight(w_torso)


def torso_plate():
    def off(a, y):
        ridge = 0.022 * max(0.0, 1 - abs(a) / 0.55) * smooth((y - 0.76) / 0.1) * smooth((1.18 - y) / 0.1)
        return 0.030 + ridge + 0.010 * smooth((y - 0.9) / 0.15)
    g = torso_shell(off, 0.73, lambda a: 1.195 - 0.04 * math.cos(a) ** 4, n=16, m=4, color=STEEL_L, code=METAL)
    g += torso_band(0.74, 0.036, 0.020, 16, BRASS, METAL, 3)
    pts = [torso_pt(2 * math.pi * j / 20, 1.195 - 0.04 * math.cos(2 * math.pi * j / 20) ** 4, 0.038)
           for j in range(21)]
    g += tube(pts, 0.022, n=5, color=BRASS, code=METAL, caps=False)
    # эмблема дома
    g += disc(torso_pt(0, 0.985, 0.064), 0.075, 0.02, WHITE, PAINT, 8, face_rot(0, 0.08), 0.014)
    g += disc(torso_pt(0, 0.985, 0.088), 0.030, 0.014, BRASS, METAL, 6, face_rot(0, 0.08), 0.01)
    for a in (-75, -45, 45, 75, 105, -105, 150, -150):
        p = torso_pt(math.radians(a), 0.80, 0.042)
        g += rivet(p, V(p.x, 0, p.z), 0.018, BRASS)
    for s in (1, -1):
        g += strap([(s * 62, 1.14), (s * 100, 1.215), (s * 130, 1.15)], 0.024, LEATHER, MATTE, 0.045)
    return g.weight(w_torso)


def torso_hazard():
    n, m = 24, 6

    def off(a, y):
        return 0.046 + 0.012 * smooth((y - 0.95) / 0.1) - (0.012 if 0.93 < y < 0.965 else 0.0)
    g = torso_shell(off, 0.71, 1.18, n=n, m=m, color=(0.30, 0.31, 0.34), code=METAL)
    out = []
    for k, (idx, c, code) in enumerate(g.f):
        row, col = k // n, k % n
        if row <= 2:
            out.append((idx, YELLOW if ((col + row) // 2) % 2 == 0 else (0.09, 0.08, 0.08), MATTE))
        else:
            out.append((idx, c, code))
    g.f = out
    g += torso_band(1.19, 0.052, 0.045, 14, (0.46, 0.47, 0.5), METAL, 6)
    g += torso_band(0.705, 0.050, 0.026, 18, IRON, METAL, 4)
    g += torso_band(0.945, 0.050, 0.020, 18, IRON, METAL, 4)
    for a in range(-150, 181, 30):
        p = torso_pt(math.radians(a), 1.085, 0.062)
        g += rivet(p, V(p.x, 0, p.z), 0.024, STEEL_L)
    g += disc(torso_pt(0, 1.06, 0.075), 0.075, 0.03, WHITE, PAINT, 6, face_rot(0, 0.1), 0.012)
    g += disc(torso_pt(0, 1.06, 0.110), 0.028, 0.012, (1.0, 0.5, 0.05), GLOW, 8, face_rot(0, 0.1), 0.008)
    return g.weight(w_torso)


# ----------------------------------------------------------------- руки

def arm_ring(s, x, r, tr, color, code, n=10, m=5, flat=1.0, tilt=0.0):
    """Кольцо вокруг руки (ось X)."""
    g = torus((0, 0, 0), r, tr, n, m, color, code, flat=flat)
    g.xform(Matrix.Translation((s * x, ARM_Y, 0)) @ Matrix.Rotation(math.pi / 2 + tilt, 4, "Z"))
    return g


def arm_sleeve(s, x0, x1, r0, r1, color, code, n=10, rim=0.0, rim_color=None, rim_code=None):
    g = tube([V(s * x0, ARM_Y, 0), V(s * x1, ARM_Y, 0)], [r0, r1], n=min(n, 8), color=color, code=code, caps=False)
    if rim:
        for x, r in ((x0, r0), (x1, r1)):
            g += arm_ring(s, x, r, rim, rim_color or color, code if rim_code is None else rim_code, 8, 3)
    return g


def pauldron(s, c, r, color, code, lat0=-6.0, rim=None, n=10, tilt=-18.0):
    """Купол на плече, слегка наклонён наружу."""
    g = ellipsoid((0, 0, 0), r, n, 4, color, code, lat0=lat0)
    if rim:
        y = r[1] * math.sin(math.radians(lat0))
        k = math.cos(math.radians(lat0))
        g += torus((0, y, 0), 1.0, rim[0], n, 4, rim[1], rim[2], sx=r[0] * k, sz=r[2] * k) if False else \
            tube([V(r[0] * k * math.sin(2 * math.pi * j / n), y, r[2] * k * math.cos(2 * math.pi * j / n))
                  for j in range(n + 1)], rim[0], n=4, color=rim[1], code=rim[2], caps=False)
    g.xform(Matrix.Translation((s * c[0], c[1], c[2])) @ Matrix.Rotation(math.radians(tilt * s), 4, "Z"))
    return g


def arm_wraps():
    g = Geo()
    cloth = (0.9, 0.9, 0.9)
    for s in (1, -1):
        for i in range(4):
            x = 0.545 + i * 0.056
            r = 0.078 - i * 0.0035
            g += arm_ring(s, x, r, 0.022, cloth if i % 2 else (0.72, 0.72, 0.72), CLOTH, 8, 3,
                          tilt=0.16 if i % 2 else -0.16)
        g += arm_ring(s, 0.33, 0.092, 0.022, (0.8, 0.8, 0.8), CLOTH, 9, 4)
        g += arm_ring(s, 0.755, 0.064, 0.016, LEATHER, MATTE, 9, 4)
    return g.weight(w_arm)


def arm_tire():
    g = Geo()
    for s in (1, -1):
        t = Geo()
        for x, r in ((0.255, 0.118), (0.325, 0.105)):
            ring_ = arm_ring(s, x, r, 0.040, RUBBER, MATTE, 11, 5, flat=1.0)
            ring_.f = [(idx, RUBBER_L if (k // 5) % 2 else c, code) for k, (idx, c, code) in enumerate(ring_.f)]
            t += ring_
        p = V(s * 0.29, ARM_Y + 0.155, 0)
        t += rivet(p, V(0, 1, 0), 0.028, STEEL)
        t.weight("upperarm" + (".l" if s > 0 else ".r"))
        w = arm_sleeve(s, 0.55, 0.72, 0.092, 0.080, RUBBER, MATTE, 10, 0.014, STEEL, METAL)
        w.weight("lowerarm" + (".l" if s > 0 else ".r"))
        g += t + w
    return g


def arm_plate():
    g = Geo()
    for s in (1, -1):
        sfx = ".l" if s > 0 else ".r"
        top = pauldron(s, (0.265, 1.14, 0), (0.135, 0.125, 0.155), STEEL_L, METAL, -4, (0.018, BRASS, METAL))
        low = pauldron(s, (0.345, 1.115, 0), (0.095, 0.118, 0.135), STEEL, METAL, -18, None, n=8,
                       tilt=-30.0)
        top += low
        p = V(s * 0.285, 1.27, 0.0)
        top += rivet(p, V(s * 0.3, 1, 0), 0.03, BRASS)
        g += top.weight("upperarm" + sfx)
        br = arm_sleeve(s, 0.545, 0.725, 0.094, 0.078, STEEL, METAL, 10, 0.016, BRASS, METAL)
        br += rbox((s * 0.635, ARM_Y + 0.084, 0), (0.12, 0.022, 0.06), 0.008, WHITE, PAINT)
        g += br.weight("lowerarm" + sfx)
    return g


def arm_spikes():
    # большой наплечник на левом плече, наруч на правой
    top = pauldron(1, (0.275, 1.145, 0), (0.165, 0.15, 0.175), IRON, METAL, -8, (0.022, RUST, METAL), 10, -22.0)
    top += pauldron(1, (0.36, 1.11, 0), (0.11, 0.135, 0.15), RUST, METAL, -16, (0.016, IRON, METAL), 8, -38.0)
    for a, l in ((0.2, 78), (1.57, 46), (0.55, 46), (2.6, 46), (1.57, 14)):
        la = math.radians(l)
        d = V(math.cos(la) * math.sin(a), math.sin(la), math.cos(la) * math.cos(a))
        rot = Matrix.Rotation(math.radians(-22), 4, "Z")
        p = V(0.275, 1.145, 0) + rot @ V(d.x * 0.165, d.y * 0.15, d.z * 0.175)
        top += cone(p, p + (rot @ d) * 0.12, 0.04, 6, STEEL_L, METAL)
    g = top.weight("upperarm.l")
    br = arm_sleeve(-1, 0.53, 0.725, 0.095, 0.078, LEATHER_D, MATTE, 10, 0.016, IRON, METAL)
    for x in (0.58, 0.65):
        p = V(-x, ARM_Y + 0.09, 0)
        br += cone(p, p + V(0, 0.085, 0), 0.03, 6, STEEL_L, METAL)
    g += br.weight("lowerarm.r")
    g += arm_ring(1, 0.755, 0.064, 0.02, IRON, METAL, 10, 4).weight("lowerarm.l")
    return g


def arm_exhaust():
    g = Geo()
    for s in (1, -1):
        sfx = ".l" if s > 0 else ".r"
        top = pauldron(s, (0.265, 1.135, 0), (0.125, 0.11, 0.15), RUST, METAL, -4, (0.018, IRON, METAL))
        for k, (dz, h) in enumerate(((-0.055, 0.30), (-0.125, 0.23))):
            a = V(s * 0.27, 1.17, dz)
            b = a + V(s * 0.085, h * 0.55, -0.045)
            c = b + V(s * 0.06, h * 0.45, -0.075)
            top += tube([a, b, c], 0.04, n=8, color=STEEL if k == 0 else (0.55, 0.47, 0.40), code=METAL, caps=False)
            d = (c - b).normalized()
            top += tube([c - d * 0.035, c + d * 0.02], 0.053, n=8, color=IRON, code=METAL, caps=False)
            top += tube([c + d * 0.012, c + d * 0.016], [0.036, 0.0], n=8, color=(0.05, 0.03, 0.02), caps=False)
            top += tube([c + d * 0.02, c + d * 0.021], [0.018, 0.0], n=6, color=(1.0, 0.42, 0.05), code=GLOW,
                        caps=False)
        g += top.weight("upperarm" + sfx)
        br = arm_sleeve(s, 0.57, 0.72, 0.090, 0.078, IRON, METAL, 9, 0.016, RUST, METAL)
        g += br.weight("lowerarm" + sfx)
    return g


# ----------------------------------------------------------------- ноги

def flap(a0, a1, y0, y1, off, color, code, n=4, m=4, flare=0.03, jag=0.0, thick=0.012):
    """Полотнище, свисающее с пояса (двустороннее)."""
    rings = []
    for i in range(m + 1):
        t = i / m
        y = lerp(y1, y0, t)     # снизу вверх
        r = []
        for j in range(n + 1):
            a = lerp(a0, a1, j / n)
            p = pelvis_pt(a, max(y, 0.58), off + flare * (1 - t))
            p.y = y + (jag if (i == 0 and j % 2) else 0.0)
            r.append(p)
        rings.append(r)
    g = loft(rings, color, code, closed=False)
    back = [[p - V(p.x, 0, p.z).normalized() * thick for p in r] for r in rings]
    dark = tuple(c * 0.62 for c in color)
    g += loft(back, dark, code, closed=False, flip=True)
    return g


def waist(off, r, color, code, y=0.70, n=12, flat=1.2):
    pts = []
    for j in range(n + 1):
        pts.append(pelvis_pt(2 * math.pi * j / n, y, off))
    return tube(pts, r, n=4, color=color, code=code, caps=False)


def legs_loin():
    cloth = (0.95, 0.95, 0.95)
    g = flap(-0.55, 0.55, 0.69, 0.27, 0.022, cloth, CLOTH, 6, 4, 0.045, 0.028)
    g += flap(math.pi - 1.2, math.pi + 1.2, 0.69, 0.30, 0.022, (0.8, 0.8, 0.8), CLOTH, 8, 4, 0.04, 0.02)
    g.weight(w_skirt)
    w = waist(0.028, 0.03, LEATHER, MATTE, 0.665)
    for a in (-1.45, 1.45):
        p = pelvis_pt(a, 0.62, 0.05)
        w += rbox(tuple(p), (0.07, 0.11, 0.10), 0.025, LEATHER_D)
    g += w.weight("hips")
    return g


def legs_pants():
    cloth = (0.80, 0.80, 0.80)
    ys = [0.40, 0.45, 0.52, 0.60, 0.68, 0.73]
    rings = [[V(0, 0.385, 0)] * 16] + [[pelvis_pt(2 * math.pi * j / 16, y, 0.012) for j in range(16)] for y in ys]
    g = loft(rings, cloth, CLOTH).weight(w_pelvis)
    for s in (1, -1):
        leg = tube([V(s * x, y, 0) for x, y in ((0.13, 0.56), (0.165, 0.46), (0.171, 0.36), (0.171, 0.29),
                                                (0.171, 0.23), (0.171, 0.18), (0.171, 0.155))],
                   [0.120, 0.127, 0.115, 0.105, 0.108, 0.100, 0.082], n=8, color=cloth, code=CLOTH, caps=False)
        leg += rbox((s * 0.171, 0.295, 0.098), (0.11, 0.105, 0.045), 0.018, LEATHER, MATTE)
        leg += torus((s * 0.171, 0.185, 0), 0.094, 0.017, 10, 4, LEATHER_D, MATTE)
        g += leg.weight(w_leg)
    g += waist(0.030, 0.028, LEATHER_D, MATTE, 0.67).weight("hips")
    g += rbox((0.19, 0.56, 0.175), (0.10, 0.11, 0.06), 0.022, LEATHER).weight("hips")
    return g


def legs_skirt():
    g = Geo()
    under = torso = None
    rings = [[pelvis_pt(2 * math.pi * j / 16, max(y, 0.58), 0.014 + (0.68 - y) * 0.12) for j in range(16)]
             for y in (0.50, 0.59, 0.68)]
    for r, y in zip(rings, (0.50, 0.59, 0.68)):
        for p in r:
            p.y = y
    g += loft(rings, (0.75, 0.75, 0.75), CLOTH)
    n = 11
    for i in range(n):
        a = 2 * math.pi * i / n
        half = math.pi / n * 0.86
        g += flap(a - half, a + half, 0.685, 0.43 if i % 2 == 0 else 0.45, 0.034, LEATHER if i % 2 == 0 else (0.50, 0.29, 0.15),
                  MATTE, 2, 2, 0.055, 0.0, 0.014)
        p = pelvis_pt(a, 0.58, 0.075)
        p.y = 0.465
        g += rivet(p + V(math.sin(a), 0, math.cos(a)) * 0.014, V(math.sin(a), 0, math.cos(a)), 0.022, BRASS)
    g.weight(w_skirt)
    g += waist(0.042, 0.032, IRON, METAL, 0.665).weight("hips")
    return g


def leg_guard(s, y0, y1, r0, r1, color, code, a_lim=1.7, n=5, rim=None, x=0.171, bulge=0.014):
    """Щиток спереди ноги."""
    rings = []
    for t, k in ((0.0, 0.0), (0.18, 0.75), (0.82, 0.75), (1.0, 0.0)):
        y = lerp(y0, y1, t)
        r = lerp(r0, r1, t) + bulge * k
        rings.append([V(s * x + r * math.sin(a), y, r * math.cos(a))
                      for a in [lerp(-a_lim, a_lim, j / n) for j in range(n + 1)]])
    g = loft(rings, color, code, closed=False)
    if rim:
        for r in (rings[0], rings[-1]):
            g += tube(r, 0.013, n=4, color=rim[0], code=rim[1])
    return g


def legs_plates():
    g = Geo()
    for s in (1, -1):
        sfx = ".l" if s > 0 else ".r"
        th = leg_guard(s, 0.33, 0.52, 0.112, 0.128, STEEL, METAL, 1.9, 5, (BRASS, METAL))
        g += th.weight("upperleg" + sfx)
        knee = ellipsoid((s * 0.171, 0.295, 0.095), (0.07, 0.07, 0.055), 8, 5, BRASS, METAL)
        knee += cone(V(s * 0.171, 0.295, 0.14), V(s * 0.171, 0.30, 0.20), 0.025, 6, STEEL_L, METAL)
        g += knee.weight("lowerleg" + sfx)
        shin = leg_guard(s, 0.12, 0.27, 0.098, 0.108, STEEL_L, METAL, 1.9, 5, (BRASS, METAL))
        shin += rbox((s * 0.171, 0.195, 0.122), (0.035, 0.11, 0.02), 0.008, WHITE, PAINT)
        g += shin.weight("lowerleg" + sfx)
    g += waist(0.028, 0.03, LEATHER_D, MATTE, 0.665).weight("hips")
    g += flap(-0.35, 0.35, 0.68, 0.42, 0.028, (0.9, 0.9, 0.9), CLOTH, 3, 3, 0.04).weight(w_skirt)
    return g


# ----------------------------------------------------------------- обувь

def foot_shell(s, color, code, grow=0.012, n=9):
    g = ellipsoid((s * 0.171, 0.068, 0.043), (0.096 + grow, 0.066 + grow * 0.6, 0.145 + grow), n, 5, color, code,
                  power=2.3, vpower=2.5)
    g.deform(lambda v: V(v.x, max(v.y, 0.001), v.z))
    return g


def sole(s, color, grow=0.022):
    rings = [ring(s * 0.171, y, 0.045, (0.096 + grow) * k, (0.145 + grow) * k, 9, 0, 2.3)
             for y, k in ((0.0, 0.94), (0.01, 1.0), (0.038, 0.97))]
    return loft(rings, color, MATTE, cap0=True, cap1=True)


def boots_wraps():
    g = Geo()
    for s in (1, -1):
        b = foot_shell(s, (0.62, 0.52, 0.36), MATTE, 0.008)
        for i in range(3):
            y = 0.13 + i * 0.056
            t = torus((0, 0, 0), 0.074 + i * 0.006, 0.026, 9, 3, (0.85, 0.85, 0.85) if i % 2 else (0.66, 0.66, 0.66),
                      CLOTH)
            t.rot(rz=(7 if i % 2 else -7) * s).move(s * 0.171, y, 0)
            b += t
        b += torus((s * 0.171, 0.072, 0.075), 0.098, 0.014, 9, 3, LEATHER_D, MATTE, sz=0.7)
        g += b
    return g.weight(w_leg)


def boots_leather():
    g = Geo()
    for s in (1, -1):
        b = foot_shell(s, LEATHER, MATTE, 0.016)
        b += sole(s, (0.13, 0.09, 0.07))
        b += tube([V(s * 0.171, y, 0) for y in (0.09, 0.15, 0.22, 0.27)], [0.092, 0.092, 0.103, 0.115], n=9,
                  color=LEATHER, caps=False)
        b += torus((s * 0.171, 0.272, 0), 0.115, 0.022, 9, 4, (0.62, 0.42, 0.24), MATTE)
        b += torus((s * 0.171, 0.16, 0), 0.098, 0.014, 9, 3, LEATHER_D, MATTE)
        b += rbox((s * 0.171, 0.162, 0.108), (0.05, 0.04, 0.02), 0.008, BRASS, METAL)
        g += b
    return g.weight(w_leg)


def boots_steel():
    g = Geo()
    for s in (1, -1):
        b = foot_shell(s, IRON, METAL, 0.020)
        b.paint(STEEL_L, METAL, lambda p: p.z > 0.115)
        b += sole(s, (0.1, 0.09, 0.09), 0.028)
        b += tube([V(s * 0.171, y, 0) for y in (0.09, 0.16, 0.23, 0.285)], [0.095, 0.098, 0.112, 0.118], n=9,
                  color=STEEL, code=METAL, caps=False)
        b += torus((s * 0.171, 0.287, 0), 0.118, 0.019, 9, 3, BRASS, METAL)
        b += torus((s * 0.171, 0.135, 0), 0.098, 0.017, 9, 3, IRON, METAL)
        for a in (-0.6, 0.6):
            p = V(s * 0.171 + 0.108 * math.sin(a), 0.21, 0.108 * math.cos(a))
            b += rivet(p, V(math.sin(a), 0, math.cos(a)), 0.02, BRASS)
        g += b
    return g.weight(w_leg)


# ----------------------------------------------------------------- спина

def w_back(p):
    return w_torso(p)


def back_cape():
    rows = ((0.40, 0.33, -0.40), (0.55, 0.31, -0.375), (0.72, 0.29, -0.345), (0.90, 0.275, -0.315),
            (1.05, 0.27, -0.29), (1.17, 0.25, -0.245), (1.235, 0.19, -0.19))
    rings = []
    n = 8
    for i, (y, w, z) in enumerate(rows):
        r = []
        for j in range(n + 1):
            u = j / n * 2 - 1
            fold = 0.022 * math.cos(u * math.pi * 3.0) * (1.0 - i / len(rows))
            r.append(V(u * w, y + (0.03 if (i == 0 and j % 2) else 0.0), z + (u * u) * 0.11 + fold))
        rings.append(r)
    g = loft(rings, WHITE, CLOTH, closed=False, flip=True)
    g += loft([[p + V(0, 0, 0.01) for p in r] for r in rings], (0.55, 0.55, 0.55), CLOTH, closed=False)
    g.weight(w_back)
    top = Geo()
    for s in (1, -1):
        top += tube([V(s * 0.19, 1.235, -0.19), V(s * 0.215, 1.245, -0.02), V(s * 0.165, 1.20, 0.14),
                     V(s * 0.09, 1.13, 0.235)], 0.024, n=5, color=(0.8, 0.8, 0.8), code=CLOTH)
        top += disc(V(s * 0.09, 1.13, 0.25), 0.045, 0.025, BRASS, METAL, 8)
    g += top.weight("chest")
    return g


def back_quiver():
    tiltm = Matrix.Translation((0.03, 0.98, -0.315)) @ Matrix.Rotation(math.radians(32), 4, "Z")
    q = lathe([(0.0, -0.27), (0.075, -0.27), (0.088, -0.25), (0.098, 0.20), (0.108, 0.215), (0.108, 0.25),
               (0.085, 0.255), (0.0, 0.22)], 10, LEATHER, MATTE)
    q.paint(LEATHER_D, MATTE, lambda p: p.y < -0.22 or p.y > 0.19)
    for i, (x, z, h) in enumerate(((-0.04, 0.0, 0.44), (0.035, -0.03, 0.49), (0.02, 0.035, 0.42), (-0.02, -0.04, 0.47),
                                   (0.052, 0.02, 0.45))):
        q += tube([V(x * 0.6, 0.1, z * 0.6), V(x, h, z)], 0.011, n=4, color=(0.75, 0.6, 0.38))
        for r in (0, 1):
            fl = rbox((x, h - 0.045, z), (0.055 if r == 0 else 0.008, 0.10, 0.008 if r == 0 else 0.055), 0.003,
                      WHITE, ACCENT, taper=0.4)
            q += fl
    q.xform(tiltm)
    q += strap([(-55, 0.76), (-20, 0.90), (20, 1.08), (60, 1.19), (110, 1.20), (150, 1.12)], 0.018, LEATHER_D,
               MATTE, 0.05)
    return q.weight(w_back)


def back_pack():
    g = rbox((0, 0.93, -0.325), (0.36, 0.36, 0.17), 0.06, (0.45, 0.42, 0.24), MATTE, taper=0.92)
    g += rbox((0, 0.875, -0.425), (0.24, 0.17, 0.07), 0.028, (0.38, 0.35, 0.2), MATTE)
    g += tube([V(-0.22, 1.15, -0.30), V(0.22, 1.15, -0.30)], 0.078, n=10, color=WHITE, code=CLOTH)
    for x in (-0.11, 0.11):
        g += tube([V(x, 1.245, -0.29), V(x, 1.185, -0.385), V(x, 1.07, -0.39)], 0.016, n=5, color=LEATHER_D)
    g += lathe([(0.0, 0.0), (0.06, 0.0), (0.066, 0.02), (0.066, 0.13), (0.03, 0.16), (0.03, 0.19), (0.0, 0.19)], 8,
               STEEL, METAL).move(0.235, 0.80, -0.30)
    for s in (1, -1):
        g += strap([(s * 135, 0.86), (s * 120, 1.14), (s * 80, 1.215), (s * 45, 1.14), (s * 40, 0.98),
                    (s * 80, 0.86)], 0.018, LEATHER, MATTE, 0.052)
    return g.weight(w_back)


def back_flag():
    g = tube([V(-0.07, 0.80, -0.30), V(-0.13, 1.55, -0.40), V(-0.17, 2.30, -0.46)], 0.022, n=6, color=(0.42, 0.28, 0.14))
    g += cone(V(-0.17, 2.30, -0.46), V(-0.175, 2.44, -0.465), 0.045, 6, BRASS, METAL)
    rows = []
    for j in range(7):
        u = j / 6
        z = -0.46 - u * 0.02 + 0.045 * math.sin(u * 5.0)
        x = -0.165 + u * 0.46
        rows.append([V(x, 1.83 + (0.09 if j == 6 else 0.0) * 1 + 0.0 * u, z), V(x, 2.04, z),
                     V(x, 2.25 - (0.09 if j == 6 else 0.0), z)])
    ban = loft(rows, WHITE, CLOTH, closed=False)
    ban += loft([[p + V(0, 0, -0.008) for p in r] for r in rows], WHITE, CLOTH, closed=False, flip=True)
    ban.f = [(idx, c, ACCENT if abs(ban.fc(idx).y - 2.04) < 0.11 and 0.0 < ban.fc(idx).x < 0.16 else k)
             for idx, c, k in ban.f]
    g += ban
    g += tube([V(-0.17, 2.255, -0.46), V(0.02, 2.262, -0.44)], 0.014, n=4, color=(0.42, 0.28, 0.14))
    g += rbox((-0.07, 0.95, -0.29), (0.12, 0.26, 0.09), 0.03, LEATHER)
    for s in (1, -1):
        g += strap([(s * 140, 0.90), (s * 110, 1.16), (s * 70, 1.21), (s * 40, 1.10)], 0.016, LEATHER_D, MATTE, 0.05)
    return g.weight(w_back)


ARMOR_PARTS = {
    "helm_bucket": helm_bucket, "helm_pot": helm_pot, "helm_goggles": helm_goggles, "helm_cone": helm_cone,
    "helm_hockey": helm_hockey, "helm_welding": helm_welding, "helm_biker": helm_biker,
    "helm_gasmask": helm_gasmask, "helm_legion": helm_legion, "helm_murmillo": helm_murmillo,
    "helm_warlord": helm_warlord,
    "torso_rags": torso_rags, "torso_straps": torso_straps, "torso_tire": torso_tire, "torso_chain": torso_chain,
    "torso_plate": torso_plate, "torso_hazard": torso_hazard,
    "arm_wraps": arm_wraps, "arm_tire": arm_tire, "arm_plate": arm_plate, "arm_spikes": arm_spikes,
    "arm_exhaust": arm_exhaust,
    "legs_loin": legs_loin, "legs_pants": legs_pants, "legs_skirt": legs_skirt, "legs_plates": legs_plates,
    "boots_wraps": boots_wraps, "boots_leather": boots_leather, "boots_steel": boots_steel,
    "back_cape": back_cape, "back_quiver": back_quiver, "back_pack": back_pack, "back_flag": back_flag,
}
