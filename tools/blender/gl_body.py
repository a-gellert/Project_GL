"""Тело, голова, лица, причёски и бороды бойца."""

import math

from gl_common import (ACCENT, CLOTH, GLOW, HAIR, MATTE, METAL, PAINT, SKIN, WHITE, Geo, Matrix, V, Vector,
                       clamp, ellipsoid, interp, lerp, loft, merge, rbox, ring, smooth, torus, tube)

# ----------------------------------------------------------------- пропорции

HC = V(0.0, 1.53, 0.0)          # центр головы
HR = V(0.315, 0.32, 0.30)       # радиусы головы
ARM_Y = 1.107
LEG_X = 0.171
HAND_R = V(-0.883, 1.049, 0.0)
HAND_L = V(0.883, 1.049, 0.0)

# y, rx, rz, zc
TORSO = [(0.60, 0.205, 0.175, 0.000), (0.66, 0.245, 0.212, 0.004), (0.75, 0.265, 0.235, 0.012),
         (0.86, 0.272, 0.240, 0.014), (0.98, 0.268, 0.230, 0.008), (1.08, 0.256, 0.213, 0.000),
         (1.16, 0.230, 0.190, -0.006), (1.23, 0.182, 0.160, -0.010), (1.29, 0.115, 0.110, -0.012),
         (1.32, 0.060, 0.060, -0.012)]
# таз и низ корпуса
PELVIS = [(0.38, 0.095, 0.085, 0.0), (0.44, 0.185, 0.145, 0.0), (0.52, 0.228, 0.188, 0.0),
          (0.60, 0.232, 0.200, 0.002), (0.68, 0.236, 0.205, 0.006), (0.755, 0.235, 0.205, 0.010)]


def prof(table, y):
    return interp(table, y)


def torso_pt(a, y, off=0.0):
    """Точка на поверхности корпуса: a — азимут (0 вперёд, + к левой руке)."""
    rx, rz, zc = prof(TORSO, y)
    return V((rx + off) * math.sin(a), y, zc + (rz + off) * math.cos(a))


def pelvis_pt(a, y, off=0.0):
    rx, rz, zc = prof(PELVIS, y)
    return V((rx + off) * math.sin(a), y, zc + (rz + off) * math.cos(a))


# ----------------------------------------------------------------- веса

def w_torso(p):
    t = smooth((p.y - 0.88) / 0.18)
    return {"spine": 1 - t, "chest": t}


def side(x):
    return ".l" if x >= 0 else ".r"


def w_arm(p):
    x = abs(p.x)
    s = side(p.x)
    if x < 0.175:
        return w_torso(p)
    if x < 0.265:
        t = smooth((x - 0.175) / 0.09)
        return {"chest": 1 - t, "upperarm" + s: t}
    if x < 0.50:
        t = smooth((x - 0.41) / 0.09)
        return {"upperarm" + s: 1 - t, "lowerarm" + s: t}
    t = smooth((x - 0.70) / 0.08)
    if t < 0.999:
        return {"lowerarm" + s: 1 - t, "hand" + s: t}
    return {"hand" + s: 1.0}


def w_leg(p):
    y = p.y
    s = side(p.x)
    if y > 0.43:
        t = smooth((0.55 - y) / 0.12)
        return {"hips": 1 - t, "upperleg" + s: t}
    if y > 0.22:
        t = smooth((0.33 - y) / 0.09)
        return {"upperleg" + s: 1 - t, "lowerleg" + s: t}
    if y > 0.115:
        t = smooth((0.18 - y) / 0.065)
        return {"lowerleg" + s: 1 - t, "foot" + s: t}
    t = smooth((p.z - 0.07) / 0.07)
    return {"foot" + s: 1 - t, "toes" + s: t}


def w_pelvis(p):
    s = side(p.x)
    t = smooth((0.56 - p.y) / 0.16) * smooth((abs(p.x) - 0.02) / 0.12) * 0.75
    return {"hips": 1 - t, "upperleg" + s: t}


def w_skirt(p):
    """Подол: верх держится за таз, низ частично идёт за своей ногой."""
    s = side(p.x)
    t = smooth((0.66 - p.y) / 0.26) * smooth((abs(p.x) + 0.02) / 0.14) * 0.8
    return {"hips": 1 - t, "upperleg" + s: t}


# ----------------------------------------------------------------- тело

BELT_Y = 0.672


def torso_shell(off, y0=0.69, y1=1.22, n=16, m=5, color=WHITE, code=MATTE, rim=None, a0=0.0, a1=None,
                jag=0.0):
    """Оболочка по корпусу. y0/y1 — числа или функции азимута; a0..a1 — сектор."""
    f0 = y0 if callable(y0) else (lambda a: y0)
    f1 = y1 if callable(y1) else (lambda a: y1)
    foff = off if callable(off) else (lambda a, y: off)
    full = a1 is None
    cnt = n if full else n + 1
    rings = []
    for i in range(m + 1):
        r = []
        for j in range(cnt):
            a = (2 * math.pi * j / n) if full else lerp(a0, a1, j / n)
            aa = a if a <= math.pi else a - 2 * math.pi
            y = lerp(f0(aa), f1(aa), i / m)
            if i == 0 and jag:
                y += jag if j % 2 else -jag
            r.append(torso_pt(a, y, foff(aa, y)))
        rings.append(r)
    g = loft(rings, color, code, closed=full)
    return g


def torso_band(y, off, r, n=14, color=WHITE, code=MATTE, m=4, flat=1.0, tilt=0.0):
    """Жгут вокруг корпуса на высоте y."""
    n, m = min(n, 14), min(m, 4)
    pts = []
    for j in range(n + 1):
        a = 2 * math.pi * j / n
        yy = y + tilt * math.sin(a)
        pts.append(torso_pt(a, yy, off))
    rings = []
    for j, p in enumerate(pts):
        a = 2 * math.pi * j / n
        d = V(math.sin(a), 0, math.cos(a))
        rings.append([p + d * (math.cos(2 * math.pi * k / m) * r) + V(0, math.sin(2 * math.pi * k / m) * r * flat, 0)
                      for k in range(m)])
    return loft(rings, color, code, flip=True)


def arm_tube(sx):
    xs = [0.14, 0.215, 0.30, 0.41, 0.455, 0.50, 0.62, 0.72, 0.775]
    rs = [0.090, 0.096, 0.090, 0.077, 0.074, 0.078, 0.073, 0.062, 0.060]
    g = tube([V(sx * x, ARM_Y - (0.03 if x > 0.75 else 0.0), 0) for x in xs], rs, n=8,
             color=WHITE, code=SKIN, caps=False)
    hand = ellipsoid((sx * 0.852, 1.066, 0.004), (0.088, 0.082, 0.092), 8, 5, WHITE, SKIN, power=2.3)
    thumb = ellipsoid((sx * 0.822, 1.085, 0.078), (0.038, 0.038, 0.048), 6, 4, WHITE, SKIN)
    g += hand
    g += thumb
    return g.weight(w_arm)


def body_upper():
    ys = [0.60, 0.67, 0.75, 0.86, 0.95, 1.03, 1.10, 1.17, 1.23, 1.29]
    rings = [[V(0, 0.592, 0)] * 14] + [[torso_pt(2 * math.pi * j / 14, y) for j in range(14)] for y in ys]
    rings.append([V(0, 1.325, -0.012)] * 14)
    g = loft(rings, WHITE, SKIN).weight(w_torso)
    g += arm_tube(1)
    g += arm_tube(-1)
    # пояс прикрывает шов между половинами
    belt = torso_shell(lambda a, y: 0.030 if 0.648 < y < 0.70 else 0.004, 0.622, 0.725, n=14, m=3,
                       color=(0.92, 0.92, 0.92), code=ACCENT)
    belt.f = [(idx, c, k) for idx, c, k in belt.f]
    buckle = rbox((0, 0.673, 0.262), (0.10, 0.085, 0.035), 0.014, (0.86, 0.72, 0.38), METAL)
    boss = ellipsoid((0, 0.673, 0.278), (0.022, 0.022, 0.014), 6, 4, (0.35, 0.3, 0.25), METAL)
    g += merge(belt, buckle, boss).weight("spine")
    return g


def body_lower():
    ys = [0.40, 0.44, 0.50, 0.58, 0.66, 0.73, 0.755]
    rings = [[V(0, 0.375, 0)] * 14] + [[pelvis_pt(2 * math.pi * j / 14, y) for j in range(14)] for y in ys]
    rings.append([V(0, 0.77, 0.01)] * 14)
    pants = (0.46, 0.29, 0.17)
    g = loft(rings, pants, MATTE).weight(w_pelvis)
    for s in (1, -1):
        leg = tube([V(s * x, y, 0.0) for x, y in ((0.128, 0.56), (0.160, 0.47), (0.171, 0.38), (0.171, 0.315),
                                                  (0.171, 0.29), (0.171, 0.265), (0.171, 0.20), (0.171, 0.13),
                                                  (0.171, 0.085))],
                   [0.105, 0.108, 0.098, 0.088, 0.085, 0.087, 0.084, 0.068, 0.066], n=8, color=WHITE, code=SKIN,
                   caps=False)
        foot = ellipsoid((s * 0.171, 0.064, 0.042), (0.096, 0.066, 0.145), 8, 5, WHITE, SKIN,
                         power=2.3, vpower=2.5)
        g += merge(leg, foot).weight(w_leg)
    return g


# ----------------------------------------------------------------- голова

def head_pt(a, lat, off=0.0):
    cl = math.cos(lat)
    return V(HC.x + (HR.x + off) * cl * math.sin(a), HC.y + (HR.y + off) * math.sin(lat),
             HC.z + (HR.z + off) * cl * math.cos(a))


def surf(x, y, off=0.0):
    """Точка на лице по экранным x, y."""
    q = 1.0 - (x / HR.x) ** 2 - ((y - HC.y) / HR.y) ** 2
    z = HR.z * math.sqrt(max(q, 0.02))
    p = V(x, y, z)
    n = V(x / HR.x ** 2, (y - HC.y) / HR.y ** 2, z / HR.z ** 2).normalized()
    return p + n * off


def head():
    g = ellipsoid(HC, HR, 18, 11, WHITE, SKIN)
    # уши
    for s in (1, -1):
        g += ellipsoid((s * 0.31, 1.50, -0.02), (0.035, 0.055, 0.045), 6, 4, (0.93, 0.93, 0.93), SKIN)
    return g.weight("head")


def shell(off, latfn, n=16, m=5, color=WHITE, code=MATTE, top=90.0, rim=0.0, rim_color=None,
          rim_code=None):
    """Купол вокруг головы; latfn(азимут) — нижний край в градусах."""
    rings = []
    for i in range(m + 1):
        r = []
        for j in range(n):
            a = 2 * math.pi * j / n
            aa = a if a <= math.pi else a - 2 * math.pi
            lat = lerp(latfn(aa), top, i / m)
            r.append(head_pt(a, math.radians(lat), off))
        rings.append(r)
    g = loft(rings, color, code)
    # изнанка у самого края, чтобы не было дыр при взгляде снизу
    inner = [head_pt(2 * math.pi * j / n, math.radians(latfn(2 * math.pi * j / n if j <= n / 2 else 2 * math.pi * j / n - 2 * math.pi)), 0.004)
             for j in range(n)]
    g += loft([inner, rings[0]], color, code)
    if rim > 0:
        pts = rings[0] + rings[0][:1]
        g += tube(pts, rim, n=4, color=rim_color or color, code=code if rim_code is None else rim_code, caps=False)
    return g


def opening(front, side_, back, width=0.9):
    """Край купола: front над лицом, side_ у висков, back на затылке (градусы)."""
    def fn(a):
        t = abs(a)
        if t < width:
            return front
        if t < width + 0.45:
            return lerp(front, side_, smooth((t - width) / 0.45))
        return lerp(side_, back, smooth((t - width - 0.45) / (math.pi - width - 0.45)))
    return fn


# ----------------------------------------------------------------- лица

BLACK = (0.055, 0.045, 0.045)
BROW = (0.11, 0.07, 0.05)


def eye(x, y, w=0.036, h=0.046, color=BLACK):
    p = surf(x, y, -0.006)
    g = ellipsoid((0, 0, 0), (w, h, 0.02), 8, 6, color, MATTE)
    yaw = math.atan2(x / HR.x ** 2, p.z / HR.z ** 2)
    g.xform(Matrix.Translation(p) @ Matrix.Rotation(yaw, 4, "Y"))
    return g


def stroke(pts, r, color, code=MATTE, off=0.008, flat=0.6, n=5):
    """Мазок по поверхности лица: pts = [(x, y)], r — список или число."""
    p = [surf(x, y, off) for x, y in pts]
    return tube(p, r, n=n, color=color, code=code, flat=flat, up=(0, 0, 1))


def eyes(dx=0.104, y=1.515, w=0.036, h=0.046):
    return merge(eye(-dx, y, w, h), eye(dx, y, w, h))


def brows(inner_y=1.565, outer_y=1.628, r=0.024, color=BROW, inner_x=0.040, outer_x=0.172):
    g = Geo()
    for s in (1, -1):
        g += stroke([(s * outer_x, outer_y), (s * (inner_x + outer_x) * 0.52, (inner_y + outer_y) * 0.5 + 0.006),
                     (s * inner_x, inner_y)], [r * 0.6, r, r * 1.08], color, off=0.012)
    return g


def face_angry():
    return merge(eyes(), brows()).weight("head")


def face_grim():
    g = merge(eyes(w=0.038, h=0.026, y=1.505), brows(1.548, 1.572, 0.028, outer_x=0.18))
    g += stroke([(-0.06, 1.395), (0.0, 1.405), (0.06, 1.395)], 0.008, (0.45, 0.24, 0.2), off=0.004)
    return g.weight("head")


def face_mad():
    g = eye(-0.108, 1.52, 0.058, 0.066, (0.96, 0.95, 0.9))
    g += ellipsoid(surf(-0.100, 1.515, 0.013), (0.016, 0.018, 0.012), 6, 4, BLACK)
    g += eye(0.104, 1.505, 0.030, 0.036)
    g += stroke([(-0.19, 1.66), (-0.11, 1.64), (-0.045, 1.60)], [0.015, 0.022, 0.026], BROW, off=0.012)
    g += stroke([(0.175, 1.565), (0.105, 1.56), (0.045, 1.55)], [0.015, 0.022, 0.026], BROW, off=0.012)
    # оскал
    g += stroke([(-0.085, 1.415), (-0.03, 1.39), (0.035, 1.392), (0.09, 1.42)], 0.020, (0.16, 0.06, 0.05),
                off=0.0)
    g += stroke([(-0.055, 1.408), (0.0, 1.40), (0.055, 1.408)], 0.008, (0.95, 0.92, 0.8), off=0.016)
    return g.weight("head")


def face_patch():
    g = merge(eye(-0.104, 1.515), brows())
    g += ellipsoid((0, 0, 0), (0.068, 0.064, 0.02), 10, 6, (0.10, 0.075, 0.06)).xform(
        Matrix.Translation(surf(0.108, 1.51, 0.014)) @ Matrix.Rotation(0.36, 4, "Y"))
    # ремешок вокруг головы
    pts = []
    for i in range(17):
        a = 2 * math.pi * i / 16 + 0.36
        lat = math.radians(-3 + 17 * math.cos(a - 0.36 + 0.9) * 0.9)
        pts.append(head_pt(a, lat, 0.006))
    g += tube(pts, 0.013, n=4, color=(0.12, 0.09, 0.07), caps=False)
    return g.weight("head")


def face_scar():
    g = merge(eyes(), brows())
    red = (0.66, 0.24, 0.22)
    g += stroke([(0.15, 1.69), (0.12, 1.62), (0.11, 1.56)], [0.005, 0.012, 0.008], red, off=0.004)
    g += stroke([(0.095, 1.465), (0.08, 1.40), (0.055, 1.355)], [0.010, 0.012, 0.004], red, off=0.004)
    for y in (1.65, 1.43, 1.385):
        g += stroke([(0.065, y + 0.008), (0.145, y - 0.008)], 0.006, red, off=0.006)
    return g.weight("head")


def face_paint():
    g = merge(eyes(), brows())
    for s in (1, -1):
        g += stroke([(s * 0.045, 1.452), (s * 0.13, 1.445), (s * 0.22, 1.47)], [0.018, 0.022, 0.012], WHITE, ACCENT,
                    off=0.002, flat=0.25)
        g += stroke([(s * 0.07, 1.41), (s * 0.19, 1.405)], [0.014, 0.008], WHITE, ACCENT, off=0.002, flat=0.25)
    g += stroke([(0.0, 1.80), (0.0, 1.70), (0.0, 1.62)], [0.012, 0.028, 0.014], WHITE, ACCENT, off=0.002, flat=0.25)
    return g.weight("head")


def face_old():
    g = eyes(w=0.030, h=0.036)
    white = (0.9, 0.9, 0.87)
    for s in (1, -1):
        g += stroke([(s * 0.19, 1.585), (s * 0.11, 1.60), (s * 0.04, 1.565)], [0.014, 0.038, 0.026], white,
                    off=0.018, n=6, flat=0.8)
        for k in (0, 1):
            g += stroke([(s * 0.155, 1.465 - k * 0.028), (s * 0.20, 1.475 - k * 0.045)], 0.005, (0.5, 0.33, 0.27),
                        off=0.003)
    for y in (1.69, 1.73):
        g += stroke([(-0.11, y - 0.006), (0.0, y + 0.006), (0.11, y - 0.006)], 0.006, (0.55, 0.37, 0.3), off=0.003)
    return g.weight("head")


# ----------------------------------------------------------------- причёски

def hair_mohawk():
    rings = []
    n = 14
    for i in range(n + 1):
        t = i / n
        lat = math.radians(lerp(28, 215, t))   # от лба через макушку к затылку
        base = V(0, HC.y + HR.y * math.sin(lat), HR.z * math.cos(lat))
        nrm = V(0, math.sin(lat) / HR.y, math.cos(lat) / HR.z).normalized()
        h = 0.155 * math.sin(math.pi * clamp(t * 0.9 + 0.05)) ** 0.6 * (1.0 if i % 2 else 0.78)
        w = 0.048 * (0.45 + 0.55 * math.sin(math.pi * clamp(t * 0.8 + 0.1)))
        rings.append([base + V(w, 0, 0) - nrm * 0.01, base + V(w * 0.62, 0, 0) + nrm * h * 0.55,
                      base + nrm * h, base + V(-w * 0.62, 0, 0) + nrm * h * 0.55, base + V(-w, 0, 0) - nrm * 0.01])
    g = loft(rings, WHITE, HAIR, cap0=True, cap1=True, flip=True)
    g += shell(0.018, opening(42, 5, -25), 16, 5, (0.55, 0.55, 0.55), HAIR)
    return g.weight("head")


def hair_buzz():
    g = shell(0.016, opening(38, -2, -34), 18, 6, (0.8, 0.8, 0.8), HAIR)
    return g.weight("head")


def hair_topknot():
    g = shell(0.012, opening(40, 0, -30), 18, 5, (0.62, 0.62, 0.62), HAIR)
    g += ellipsoid((0, 1.90, -0.05), (0.095, 0.085, 0.095), 12, 7, WHITE, HAIR)
    g += torus((0, 1.852, -0.045), 0.062, 0.022, 12, 5, WHITE, ACCENT)
    g += tube([V(0, 1.93, -0.09), V(0, 1.95, -0.19), V(0, 1.84, -0.27), V(0, 1.70, -0.32)],
              [0.055, 0.052, 0.036, 0.008], n=8, color=(0.92, 0.92, 0.92), code=HAIR)
    return g.weight("head")


def hair_dreads():
    g = shell(0.02, opening(40, 4, -30), 18, 5, (0.7, 0.7, 0.7), HAIR)
    for k in range(13):
        a = math.radians(70 + k * 220 / 12)
        lat = math.radians(38 + 14 * (k % 2))
        p0 = head_pt(a, lat, 0.01)
        d = V(math.sin(a), 0, math.cos(a))
        p1 = head_pt(a, math.radians(8), 0.075)
        p2 = head_pt(a, math.radians(-22 - 9 * (k % 3)), 0.082) + d * 0.01
        p3 = p2 + V(0, -0.10 - 0.03 * (k % 2), 0)
        g += tube([p0, p1, p2, p3], [0.036, 0.034, 0.030, 0.022], n=5, color=WHITE if k % 3 else (0.82, 0.82, 0.82),
                  code=HAIR)
        if k % 4 == 1:
            g += torus(tuple(p2), 0.028, 0.012, 7, 4, (0.8, 0.66, 0.35), METAL)
    return g.weight("head")


def hair_long():
    def low(a):
        return opening(40, -18, -42, 0.8)(a)
    g = shell(0.028, low, 20, 7, WHITE, HAIR)
    # пряди по спине и вискам
    for k in range(11):
        a = math.radians(95 + k * 170 / 10)
        p0 = head_pt(a, math.radians(-8), 0.02)
        p1 = head_pt(a, math.radians(-38), 0.05)
        p2 = p1 + V(math.sin(a) * 0.03, -0.14 - 0.035 * (k % 2), math.cos(a) * 0.01 - 0.01)
        g += tube([p0, p1, p2], [0.055, 0.052, 0.012], n=6, color=WHITE if k % 2 else (0.85, 0.85, 0.85), code=HAIR)
    for s in (1, -1):
        g += tube([head_pt(s * 1.15, 0.5, 0.03), head_pt(s * 1.35, -0.05, 0.05), head_pt(s * 1.42, -0.55, 0.055)],
                  [0.05, 0.048, 0.014], n=6, color=WHITE, code=HAIR)
    return g.weight("head")


# ----------------------------------------------------------------- бороды

def _beard_base(drop=0.0, wide=1.0):
    """Борода, обнимающая подбородок: от щёк вниз."""
    rings = []
    n = 14
    for i, (lat, off, tip) in enumerate(((-12, 0.004, 0.0), (-24, 0.045, 0.0), (-40, 0.062, 0.0),
                                         (-56, 0.072, 0.3), (-72, 0.062, 0.8), (-86, 0.035, 1.0))):
        r = []
        for j in range(n + 1):
            a = math.radians(lerp(-88, 88, j / n)) * wide
            la = lat
            if i == 0:
                la = lat - 16 * math.cos(a) ** 6     # вырез под усы
            p = head_pt(a, math.radians(la), off)
            k = math.cos(a) ** 2
            p.y -= drop * tip * k + (0.012 if (j % 2 and i >= 4) else 0.0)
            p.z += 0.03 * tip * k
            r.append(p)
        rings.append(r)
    rings.append([V(0, HC.y - HR.y - drop * 0.9, 0.07)] * (n + 1))
    rings.reverse()
    return loft(rings, WHITE, HAIR, closed=False)


def beard_full():
    g = _beard_base(0.085)
    g += moustache_geo(0.85)
    return g.weight("head")


def moustache_geo(k=1.0):
    g = Geo()
    for s in (1, -1):
        p = [surf(s * 0.008, 1.432, 0.022), surf(s * 0.085 * k, 1.428, 0.03), surf(s * 0.15 * k, 1.388, 0.028),
             surf(s * 0.19 * k, 1.355, 0.02)]
        g += tube(p, [0.030 * k, 0.034 * k, 0.022 * k, 0.006], n=6, color=(0.93, 0.93, 0.93), code=HAIR)
    return g


def beard_braid():
    g = _beard_base(0.035)
    y = 1.215
    z = 0.235
    for i, r in enumerate((0.066, 0.060, 0.052, 0.045)):
        g += ellipsoid((0.012 * (1 if i % 2 else -1), y - i * 0.072, z + i * 0.006), (r, 0.05, r * 0.85), 8, 6,
                       WHITE if i % 2 else (0.85, 0.85, 0.85), HAIR)
    g += torus((0, y - 0.275, z + 0.024), 0.028, 0.016, 8, 4, (0.85, 0.68, 0.3), METAL)
    g += tube([V(0, y - 0.285, z + 0.024), V(0, y - 0.36, z + 0.026)], [0.032, 0.006], n=6, color=WHITE, code=HAIR)
    g += moustache_geo(0.9)
    return g.weight("head")


def beard_moustache():
    g = moustache_geo(1.25)
    for s in (1, -1):
        g += tube([surf(s * 0.18, 1.37, 0.022), surf(s * 0.215, 1.33, 0.02) + V(0, -0.02, 0.01),
                   surf(s * 0.21, 1.29, 0.02) + V(0, -0.07, 0.03)], [0.022, 0.018, 0.004], n=5,
                  color=(0.9, 0.9, 0.9), code=HAIR)
    return g.weight("head")


BODY_PARTS = {
    "body_upper": body_upper, "body_lower": body_lower, "head": head,
    "face_angry": face_angry, "face_grim": face_grim, "face_mad": face_mad, "face_patch": face_patch,
    "face_scar": face_scar, "face_paint": face_paint, "face_old": face_old,
    "hair_mohawk": hair_mohawk, "hair_buzz": hair_buzz, "hair_topknot": hair_topknot, "hair_dreads": hair_dreads,
    "hair_long": hair_long,
    "beard_full": beard_full, "beard_braid": beard_braid, "beard_moustache": beard_moustache,
}
