"""Оружие и щиты.

Оружие строится в координатах хвата: рукоять в нуле, клинок вдоль +Z,
ширина и режущая кромка по X (кромка +X), толщина по Y. Затем переносится
в handslot. Щит строится лицом на +Z (верх +Y) и кладётся в левый handslot.
"""

import math

from gl_common import (ACCENT, CLOTH, GLOW, MATTE, METAL, PAINT, WHITE, Geo, Matrix, V, Vector, circle2d, clamp,
                       cone, ellipsoid, lathe, lerp, loft, merge, plate, rbox, ring, rivet, torus, tube)
from gl_body import HAND_L, HAND_R
from gl_armor import BRASS, IRON, LEATHER, LEATHER_D, RUBBER, RUBBER_L, RUST, STEEL, STEEL_L, YELLOW

WOOD = (0.55, 0.36, 0.18)
RED = (0.80, 0.11, 0.08)


def shaft(z0, z1, r, color=WOOD, code=MATTE, n=7):
    return tube([V(0, 0, z0), V(0, 0, lerp(z0, z1, 0.5)), V(0, 0, z1)], r, n=n, color=color, code=code)


def grip(z0, z1, r=0.034, color=LEATHER_D):
    g = shaft(z0, z1, r, color)
    k = max(2, int((z1 - z0) / 0.11))
    for i in range(k):
        z = lerp(z0 + 0.02, z1 - 0.02, i / max(1, k - 1))
        t = torus((0, 0, 0), r * 0.95, 0.011, 6, 3, LEATHER, MATTE)
        g += t.xform(Matrix.Translation((0, 0, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    return g


def band(z, r, tr=0.014, color=IRON, code=METAL, n=8):
    return torus((0, 0, 0), r, tr, n, 4, color, code).xform(
        Matrix.Translation((0, 0, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))


def pommel(z, r=0.048, color=BRASS):
    return ellipsoid((0, 0, z), (r, r, r * 0.9), 8, 6, color, METAL)


def blade(sections, thick, color=STEEL_L, edge=(0.93, 0.95, 0.98), code=METAL):
    """sections = [(z, x_обух, x_кромка)]. Сечение — ромб с гранями."""
    rings = []
    for z, xb, xe in sections:
        w = xe - xb
        t = thick * 0.5 * min(1.0, 0.25 + abs(w) / 0.08)
        rings.append([V(xe, 0, z), V(xe - w * 0.22, t, z), V(xb + w * 0.18, t, z), V(xb, 0, z),
                      V(xb + w * 0.18, -t, z), V(xe - w * 0.22, -t, z)])
    g = loft(rings, color, code, cap0=True, cap1=True, flip=True)
    out = []
    for idx, c, k in g.f:
        xs = [g.v[i] for i in idx]
        if len(idx) == 4 and any(abs(p.y) < 1e-6 for p in xs):
            z = sum(p.z for p in xs) / 4
            sec = min(sections, key=lambda s: abs(s[0] - z))
            mid = (sec[1] + sec[2]) * 0.5
            if sum(p.x for p in xs) / 4 > mid:
                out.append((idx, edge, k))
                continue
        out.append((idx, c, k))
    g.f = out
    return g


def slab(outline_zx, thick, color, code=METAL, rim=None, bevel=0.014):
    """Плоская деталь клинка: контур [(z, x)] в плоскости клинка, толщина по Y."""
    pts = [(z, x) for z, x in outline_zx]
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]
               for i in range(len(pts)))
    if area < 0:
        pts.reverse()
    g = plate(pts, thick, color, code, bevel=bevel, rim=rim, inner=(0.72,) if rim else ())
    # plate: (z, x, толщина) -> (x, y, z)
    g.deform(lambda v: V(v.y, v.z, v.x))
    return g


# ----------------------------------------------------------------- одна рука

def w_pipe():
    g = tube([V(0, 0, -0.14), V(0, 0, 0.2), V(0, 0, 0.55), V(0, 0, 0.64)], 0.038, n=8, color=(0.55, 0.57, 0.6), code=METAL)
    g += grip(-0.12, 0.14, 0.046)
    g += band(0.20, 0.048, 0.016, RUST)
    g += band(0.56, 0.050, 0.020, IRON)
    # колено и вентиль
    g += tube([V(0, 0, 0.62), V(0, 0, 0.69), V(0.045, 0, 0.735), V(0.13, 0, 0.75)], 0.052, n=8, color=RUST,
              code=METAL)
    g += band(0.66, 0.062, 0.018, IRON)
    wheel = torus((0, 0, 0), 0.105, 0.021, 14, 5, RED, MATTE)
    for a in range(3):
        an = a * math.pi / 1.5
        wheel += tube([V(0, 0, 0), V(math.sin(an) * 0.1, 0, math.cos(an) * 0.1)], 0.012, n=4, color=RED)
    wheel.move(-0.02, 0.085, 0.70)
    g += wheel
    g += tube([V(-0.02, 0, 0.70), V(-0.02, 0.09, 0.70)], 0.022, n=6, color=BRASS, code=METAL)
    return g


def w_machete():
    g = grip(-0.11, 0.11, 0.035, (0.2, 0.2, 0.22))
    g += pommel(-0.14, 0.04, IRON)
    g += rbox((0, 0, 0.13), (0.11, 0.055, 0.045), 0.012, IRON, METAL)
    g += blade([(0.14, -0.035, 0.05), (0.30, -0.04, 0.066), (0.50, -0.045, 0.098), (0.68, -0.05, 0.125),
                (0.78, -0.045, 0.11), (0.86, 0.0, 0.07), (0.885, 0.04, 0.045)], 0.028, (0.47, 0.42, 0.40))
    for z in (0.22, 0.30):
        g += tube([V(-0.01, 0.016, z), V(-0.01, -0.016, z)], 0.016, n=6, color=BRASS, code=METAL)
    g += tube([V(-0.045, 0, 0.16), V(-0.05, 0, 0.45), V(-0.052, 0, 0.6)], 0.012, n=4, color=RUST, code=METAL)
    return g


def w_gladius():
    g = grip(-0.10, 0.10, 0.033)
    g += pommel(-0.14, 0.055)
    g += rbox((0, 0, 0.13), (0.20, 0.07, 0.055), 0.022, BRASS, METAL)
    rings = []
    for z, w, t in ((0.155, 0.058, 0.024), (0.30, 0.050, 0.022), (0.48, 0.066, 0.022), (0.66, 0.064, 0.02),
                    (0.78, 0.040, 0.016), (0.865, 0.002, 0.003)):
        rings.append([V(w, 0, z), V(0.016, t * 0.55, z), V(0, t, z), V(-0.016, t * 0.55, z), V(-w, 0, z),
                      V(-0.016, -t * 0.55, z), V(0, -t, z), V(0.016, -t * 0.55, z)])
    b = loft(rings, STEEL_L, METAL, cap0=True, flip=True)
    b.f = [(idx, (0.68, 0.70, 0.75) if abs(b.fc(idx).x) < 0.02 else c, k) for idx, c, k in b.f]
    g += b
    g += ellipsoid((0, 0.036, 0.13), (0.028, 0.016, 0.028), 6, 4, WHITE, ACCENT)
    return g


def w_signaxe():
    g = shaft(-0.16, 0.78, 0.033, WOOD)
    g += grip(-0.12, 0.12, 0.040)
    g += pommel(-0.18, 0.042, IRON)
    # лезвие из треугольного дорожного знака
    g += slab([(0.50, 0.01), (0.78, 0.01), (0.90, 0.25), (0.84, 0.29), (0.64, 0.31), (0.44, 0.29), (0.38, 0.25)],
              0.028, (0.95, 0.93, 0.88), METAL, rim=RED)
    g += slab([(0.55, -0.02), (0.73, -0.02), (0.70, -0.13), (0.64, -0.17), (0.58, -0.13)], 0.028, RED, METAL)
    for z in (0.53, 0.75):
        g += band(z, 0.042, 0.016)
        g += tube([V(0.05, 0.02, z), V(0.05, -0.02, z)], 0.015, n=6, color=BRASS, code=METAL)
    g += rbox((0.19, 0.0, 0.64), (0.035, 0.042, 0.11), 0.008, (0.08, 0.07, 0.08), MATTE)
    return g


def w_mace():
    g = shaft(-0.14, 0.66, 0.030, (0.36, 0.30, 0.28), METAL)
    for i in range(4):
        g += band(0.22 + i * 0.09, 0.030, 0.009, (0.30, 0.25, 0.23), METAL, 6)
    g += grip(-0.12, 0.13, 0.040)
    g += pommel(-0.16, 0.042, IRON)
    # шестерня
    teeth = 8
    out = []
    for i in range(teeth * 4):
        a = 2 * math.pi * i / (teeth * 4)
        r = 0.175 if i % 4 in (1, 2) else 0.125
        out.append((0.70 + r * math.cos(a), r * math.sin(a)))
    g += slab(out, 0.085, (0.56, 0.54, 0.52), METAL, bevel=0.018)
    for s in (1, -1):
        g += ellipsoid((0, s * 0.05, 0.70), (0.062, 0.028, 0.062), 8, 4, BRASS, METAL)
    g += cone(V(0, 0, 0.85), V(0, 0, 0.93), 0.035, 6, STEEL_L, METAL)
    return g


def w_wrench():
    red = (0.78, 0.13, 0.08)
    g = shaft(-0.14, 0.52, 0.036, red, MATTE, 8)
    g += grip(-0.12, 0.13, 0.042, (0.12, 0.11, 0.12))
    g += tube([V(0, 0, -0.17), V(0, 0, -0.14)], 0.05, n=8, color=IRON, code=METAL)
    g += rbox((0, 0, 0.585), (0.13, 0.075, 0.17), 0.028, STEEL, METAL)
    g += slab([(0.64, -0.065), (0.83, -0.075), (0.85, -0.02), (0.73, -0.01), (0.71, 0.03), (0.64, 0.03)], 0.062,
              STEEL_L)
    g += slab([(0.70, 0.065), (0.80, 0.075), (0.83, 0.115), (0.74, 0.15), (0.66, 0.11)], 0.058, STEEL)
    g += rbox((0.075, 0, 0.66), (0.05, 0.05, 0.14), 0.012, STEEL, METAL)
    wheel = tube([V(0.052, 0, 0.53), V(0.052, 0, 0.585)], 0.045, n=10, color=BRASS, code=METAL, caps=False)
    g += wheel
    return g


# ----------------------------------------------------------------- копьё и две руки

def w_trident():
    g = shaft(-0.55, 1.12, 0.028, (0.45, 0.36, 0.30), METAL, 7)
    for i in range(3):
        g += band(0.45 + i * 0.15, 0.028, 0.007, (0.33, 0.27, 0.23), METAL, 6)
    g += grip(-0.14, 0.14, 0.038)
    g += grip(-0.46, -0.30, 0.036)
    g += cone(V(0, 0, -0.56), V(0, 0, -0.68), 0.035, 6, IRON, METAL)
    g += tube([V(-0.165, 0, 1.25), V(-0.15, 0, 1.15), V(-0.07, 0, 1.11), V(0, 0, 1.10), V(0.07, 0, 1.11),
               V(0.15, 0, 1.15), V(0.165, 0, 1.25)], 0.026, n=7, color=(0.50, 0.40, 0.33), code=METAL, caps=False)
    for x, z0, z1 in ((-0.165, 1.23, 1.45), (0.0, 1.10, 1.56), (0.165, 1.23, 1.45)):
        g += tube([V(x, 0, z0), V(x, 0, z1 - 0.05)], 0.024, n=6, color=(0.50, 0.40, 0.33), code=METAL, caps=False)
        g += blade([(z1 - 0.10, x - 0.024, x + 0.024), (z1 - 0.055, x - 0.058, x + 0.058), (z1 + 0.06, x - 0.002, x + 0.002)],
                   0.035)
    g += band(1.09, 0.036, 0.022, IRON)
    g += tube([V(0, 0, 0.99), V(-0.02, 0.06, 0.88), V(0.01, 0.075, 0.76)], [0.035, 0.026, 0.008], n=5, color=WHITE,
              code=ACCENT, flat=0.4)
    g += band(0.99, 0.030, 0.022, WHITE, ACCENT)
    return g


def w_bat():
    g = lathe([(0.0, -0.20), (0.042, -0.20), (0.045, -0.17), (0.030, -0.14), (0.031, 0.18), (0.045, 0.45),
               (0.072, 0.75), (0.098, 1.05), (0.100, 1.20), (0.085, 1.26), (0.05, 1.29), (0.0, 1.30)], 11,
              (0.66, 0.45, 0.22), MATTE)
    g.xform(Matrix.Rotation(math.pi / 2, 4, "X"))
    g += grip(-0.13, 0.22, 0.038)
    for i, z in enumerate((0.78, 0.90, 1.02, 1.13)):
        for k in range(3):
            a = i * 0.9 + k * 2 * math.pi / 3
            r = 0.075 + 0.025 * clamp((z - 0.75) / 0.35)
            d = V(math.cos(a), math.sin(a), 0.1 if k else -0.1).normalized()
            p = V(math.cos(a) * r, math.sin(a) * r, z)
            g += cone(p - d * 0.012, p + d * 0.085, 0.017, 4, STEEL_L, METAL)
    g += band(0.66, 0.068, 0.018, IRON)
    g += band(1.19, 0.100, 0.014, RUST)
    return g


def w_sledge():
    g = shaft(-0.26, 1.16, 0.034, WOOD)
    g += grip(-0.20, 0.34, 0.042)
    g += pommel(-0.29, 0.05, IRON)
    # голова — поршень
    head_ = lathe([(0.0, -0.22), (0.10, -0.22), (0.135, -0.195), (0.135, -0.14), (0.115, -0.13), (0.135, -0.12),
                   (0.135, -0.07), (0.115, -0.06), (0.135, -0.05), (0.135, 0.14), (0.11, 0.19), (0.0, 0.20)], 12,
                  (0.60, 0.61, 0.64), METAL)
    head_.paint(RUST, METAL, lambda p: 0.0 < p.y < 0.13)
    head_.xform(Matrix.Translation((0, 0, 1.19)) @ Matrix.Rotation(-math.pi / 2, 4, "Z"))
    g += head_
    g += band(1.02, 0.048, 0.022, IRON)
    g += tube([V(0, 0.15, 1.19), V(0, -0.15, 1.19)], 0.04, n=8, color=BRASS, code=METAL)
    g += tube([V(0, 0, 1.30), V(0, 0, 1.40)], 0.05, n=8, color=IRON, code=METAL)
    return g


def w_blade():
    g = grip(-0.24, 0.26, 0.038)
    g += pommel(-0.29, 0.062, IRON)
    g += rbox((0, 0, 0.29), (0.30, 0.075, 0.06), 0.024, IRON, METAL)
    g += blade([(0.32, -0.065, 0.065), (0.45, -0.07, 0.085), (0.70, -0.078, 0.095), (0.98, -0.085, 0.11),
                (1.20, -0.09, 0.125), (1.38, -0.07, 0.115), (1.52, -0.01, 0.075), (1.58, 0.035, 0.045)], 0.036,
               (0.45, 0.40, 0.39))
    g += tube([V(-0.085, 0, 0.36), V(-0.10, 0, 0.9), V(-0.105, 0, 1.25)], 0.019, n=5, color=RUST, code=METAL)
    for z in (0.40, 0.50):
        g += tube([V(0, 0.026, z), V(0, -0.026, z)], 0.026, n=8, color=BRASS, code=METAL)
    for i, z in enumerate((0.66, 0.82)):
        g += tube([V(0.0, 0.020, z), V(0.0, -0.020, z)], 0.017, n=6, color=(0.1, 0.09, 0.09))
    return g


def w_saw():
    g = shaft(-0.30, 1.12, 0.034, (0.35, 0.33, 0.33), METAL)
    g += grip(-0.22, 0.30, 0.042)
    g += pommel(-0.33, 0.048, IRON)
    teeth = 12
    out = []
    for i in range(teeth * 3):
        a = 2 * math.pi * i / (teeth * 3)
        r = (0.215, 0.29, 0.232)[i % 3]
        out.append((1.20 + r * math.cos(a), 0.05 + r * math.sin(a)))
    g += slab(out, 0.022, (0.80, 0.81, 0.83), METAL, bevel=0.006)
    for s in (1, -1):
        g += slab([(1.20 + 0.14 * math.cos(a), 0.05 + 0.14 * math.sin(a))
                   for a in [2 * math.pi * i / 8 for i in range(8)]], 0.02, RUST).move(0, s * 0.018, 0)
        g += ellipsoid((0.05, s * 0.04, 1.20), (0.05, 0.028, 0.05), 8, 4, BRASS, METAL)
    # вилка держателя
    g += rbox((0.0, 0, 0.97), (0.085, 0.10, 0.22), 0.028, YELLOW, MATTE)
    g += band(0.87, 0.045, 0.02, IRON)
    return g


def w_glaive():
    g = shaft(-0.45, 0.98, 0.031, WOOD)
    g += grip(-0.16, 0.24, 0.040)
    g += cone(V(0, 0, -0.46), V(0, 0, -0.58), 0.036, 6, IRON, METAL)
    # половина знака STOP
    k = 0.30
    outline = [(0.86, -0.02), (0.93, 0.17), (1.10, 0.27), (1.34, 0.27), (1.50, 0.16), (1.60, -0.04), (1.44, -0.055),
               (1.0, -0.05)]
    g += slab(outline, 0.026, RED, METAL, rim=(0.95, 0.94, 0.9))
    for s in (1, -1):
        for i in range(3):
            g += rbox((0.09, s * 0.015, 1.06 + i * 0.12), (0.10, 0.008, 0.07), 0.002, (0.96, 0.95, 0.92), MATTE)
    g += rbox((-0.035, 0, 1.03), (0.05, 0.055, 0.34), 0.012, IRON, METAL)
    g += band(0.86, 0.042, 0.022, BRASS)
    g += tube([V(0, 0, 0.82), V(-0.05, 0.05, 0.70), V(-0.035, 0.07, 0.57)], [0.038, 0.03, 0.008], n=5, color=WHITE,
              code=ACCENT, flat=0.4)
    return g


# ----------------------------------------------------------------- парное

def _claw():
    g = grip(-0.09, 0.09, 0.030)
    g += rbox((0, 0.02, 0.10), (0.17, 0.10, 0.09), 0.035, LEATHER, MATTE)
    g += rbox((0, 0.075, 0.10), (0.14, 0.035, 0.07), 0.014, STEEL, METAL)
    for x in (-0.055, 0.0, 0.055):
        g += tube([V(x, 0.03, 0.13), V(x * 1.25, 0.045, 0.30), V(x * 1.45, 0.02, 0.44), V(x * 1.55, -0.04, 0.54)],
                  [0.022, 0.019, 0.013, 0.002], n=5, color=STEEL_L, code=METAL, flat=0.55)
        g += rivet(V(x, 0.096, 0.09), V(0, 1, 0), 0.014, BRASS)
    return g


def _knife():
    g = grip(-0.085, 0.095, 0.031, (0.22, 0.16, 0.12))
    g += pommel(-0.11, 0.036, IRON)
    g += rbox((0, 0, 0.11), (0.09, 0.05, 0.035), 0.01, IRON, METAL)
    g += blade([(0.12, -0.035, 0.055), (0.22, -0.04, 0.105), (0.40, -0.042, 0.13), (0.47, -0.038, 0.12),
                (0.505, -0.02, 0.09)], 0.026, (0.55, 0.57, 0.60))
    g += tube([V(0.0, 0.016, 0.42), V(0.0, -0.016, 0.42)], 0.022, n=6, color=(0.12, 0.1, 0.1))
    return g


# ----------------------------------------------------------------- стрелковое

def w_crossbow():
    g = rbox((0, -0.02, 0.22), (0.075, 0.085, 0.56), 0.025, WOOD)
    g += rbox((0, -0.035, -0.11), (0.07, 0.13, 0.14), 0.03, WOOD)
    g += grip(-0.07, 0.07, 0.034)
    g += tube([V(-0.36, 0.02, 0.36), V(-0.19, 0.02, 0.47), V(0, 0.02, 0.505), V(0.19, 0.02, 0.47),
               V(0.36, 0.02, 0.36)], [0.018, 0.028, 0.034, 0.028, 0.018], n=6, color=(0.50, 0.38, 0.30), code=METAL)
    g += tube([V(-0.355, 0.035, 0.365), V(0, 0.035, 0.17), V(0.355, 0.035, 0.365)], 0.008, n=4,
              color=(0.85, 0.82, 0.72), caps=False)
    g += rbox((0, 0.02, 0.49), (0.10, 0.075, 0.07), 0.015, IRON, METAL)
    g += tube([V(0, 0.045, 0.16), V(0, 0.045, 0.60)], 0.012, n=5, color=(0.75, 0.6, 0.38))
    g += cone(V(0, 0.045, 0.60), V(0, 0.045, 0.69), 0.026, 4, STEEL_L, METAL)
    g += torus((0, -0.02, 0.555), 0.05, 0.012, 8, 4, IRON, METAL)
    return g


def javelin_geo(n=6):
    g = shaft(-0.55, 0.62, 0.022, (0.62, 0.45, 0.25), MATTE, n)
    g += grip(-0.09, 0.09, 0.030)
    g += blade([(0.60, -0.022, 0.022), (0.68, -0.055, 0.055), (0.86, -0.002, 0.002)], 0.032)
    g += band(0.60, 0.028, 0.014, IRON, METAL, 6)
    for k in range(3):
        a = k * 2 * math.pi / 3
        g += tube([V(0, 0, -0.38), V(math.cos(a) * 0.055, math.sin(a) * 0.055, -0.50),
                   V(math.cos(a) * 0.05, math.sin(a) * 0.05, -0.58)], [0.008, 0.02, 0.006], n=4, color=WHITE,
                  code=ACCENT)
    return g


def net_bundle():
    """Свёрнутая сеть в левой руке."""
    g = Geo()
    rope = (0.78, 0.68, 0.46)
    for i in range(5):
        t = torus((0, 0, 0), 0.10 + 0.012 * (i % 2), 0.014, 12, 4, rope if i % 2 else (0.62, 0.52, 0.34), MATTE)
        t.rot(rx=(i - 2) * 16, rz=(i % 3 - 1) * 20).move(0, -0.09 + (i - 2) * 0.012, 0.02 * (i - 2))
        g += t
    g += ellipsoid((0, -0.17, 0.0), (0.11, 0.09, 0.11), 8, 5, (0.55, 0.46, 0.3), MATTE)
    for k in range(6):
        a = k * math.pi / 3
        p = V(math.cos(a) * 0.10, -0.19, math.sin(a) * 0.10)
        g += ellipsoid(tuple(p), (0.026, 0.026, 0.026), 6, 4, IRON, METAL)
    return g


# ----------------------------------------------------------------- щиты

def _boss(r, color=BRASS, z=0.03):
    g = ellipsoid((0, 0, 0), (r, r, r * 0.65), 10, 4, color, METAL, lat0=0)
    g.xform(Matrix.Translation((0, 0, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    return g


def s_lid():
    prof_ = [(0.0, 0.085), (0.13, 0.078), (0.24, 0.055), (0.28, 0.035), (0.30, 0.048), (0.33, 0.045), (0.355, 0.015),
             (0.345, -0.012), (0.20, -0.0), (0.0, 0.01)]
    g = lathe(list(reversed(prof_)), 18, (0.55, 0.58, 0.60), METAL)
    g.xform(Matrix.Rotation(math.pi / 2, 4, "X"))
    g.paint(WHITE, PAINT, lambda p: 0.15 < math.hypot(p.x, p.y) < 0.27 and p.z > 0.02)
    g.paint(RUST, METAL, lambda p: math.hypot(p.x + 0.22, p.y + 0.2) < 0.12 and p.z > 0.0)
    g += tube([V(-0.10, 0, 0.075), V(-0.08, 0, 0.13), V(0.08, 0, 0.13), V(0.10, 0, 0.075)], 0.022, n=6,
              color=IRON, code=METAL, caps=False)
    for i in range(8):
        a = 2 * math.pi * i / 8
        g += rivet(V(0.315 * math.cos(a), 0.315 * math.sin(a), 0.045), V(0, 0, 1), 0.02, BRASS)
    return g


def s_stop():
    R = 0.40
    out = circle2d(R, 8, phase=math.pi / 8)
    g = plate(out, 0.04, RED, METAL, bevel=0.014, bulge=0.03, inner=(0.9, 0.8, 0.5))
    white = (0.96, 0.95, 0.90)
    g.f = [(idx, white, METAL) if (g.fc(idx).z > 0.0 and 0.79 < math.hypot(g.fc(idx).x, g.fc(idx).y) / (R * 0.93) < 0.92)
           else (idx, c, k) for idx, c, k in g.f]

    def z_at(x, y):
        s = min(1.0, math.hypot(x, y) / (R * 0.95))
        return 0.02 + 0.03 * (1 - s * s) + 0.004

    def seg(a, b, r=0.014):
        return tube([V(a[0], a[1], z_at(*a)), V((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z_at((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)),
                     V(b[0], b[1], z_at(*b))], r, n=4, color=white, flat=1.0, up=(0, 0, 1))
    h, w = 0.085, 0.052
    letters = {
        "S": [((1, 1), (0, 1)), ((0, 1), (0, 0)), ((0, 0), (1, 0)), ((1, 0), (1, -1)), ((1, -1), (0, -1))],
        "T": [((0, 1), (1, 1)), ((0.5, 1), (0.5, -1))],
        "O": [((0, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (0, -1)), ((0, -1), (0, 1))],
        "P": [((0, -1), (0, 1)), ((0, 1), (1, 1)), ((1, 1), (1, 0)), ((1, 0), (0, 0))],
    }
    x0 = -0.255
    for i, ch in enumerate("STOP"):
        ox = x0 + i * 0.138
        for a, b in letters[ch]:
            g += seg((ox + a[0] * w * 1.5, a[1] * h), (ox + b[0] * w * 1.5, b[1] * h), 0.015)
    for x, y in ((0, 0.29), (0, -0.29)):
        g += rivet(V(x, y, z_at(x, y)), V(0, 0, 1), 0.026, STEEL_L)
    return g


def s_tire():
    t = torus((0, 0, 0), 0.265, 0.095, 20, 8, RUBBER, MATTE, flat=0.85)
    t.f = [(idx, RUBBER_L if (k // 8) % 2 else c, code) for k, (idx, c, code) in enumerate(t.f)]
    g = t.xform(Matrix.Rotation(math.pi / 2, 4, "X"))
    rim = lathe([(0.0, -0.03), (0.19, -0.03), (0.21, 0.05), (0.19, 0.06), (0.16, 0.025), (0.08, 0.035), (0.0, 0.05)],
                14, (0.72, 0.73, 0.76), METAL)
    rim.xform(Matrix.Rotation(math.pi / 2, 4, "X"))
    rim.paint(WHITE, PAINT, lambda p: 0.085 < math.hypot(p.x, p.y) < 0.16 and p.z > 0.0)
    g += rim
    for i in range(5):
        a = 2 * math.pi * i / 5 + 0.3
        g += rivet(V(0.12 * math.cos(a), 0.12 * math.sin(a), 0.035), V(0, 0, 1), 0.03, IRON)
    g += _boss(0.065, BRASS, 0.04)
    return g


def s_scutum():
    w, h = 0.29, 0.47
    cols, rows = 6, 5
    rings = []

    def pt(u, v, off=0.0):
        x = u * w
        y = v * h
        if abs(v) > 0.93:
            x *= 0.94
        return V(x, y, 0.085 - 0.11 * u * u + off)
    front = [[pt(j / cols * 2 - 1, i / rows * 2 - 1, 0.018) for j in range(cols + 1)] for i in range(rows + 1)]
    back = [[pt(j / cols * 2 - 1, i / rows * 2 - 1, -0.018) for j in range(cols + 1)] for i in range(rows + 1)]
    g = loft(front, (0.86, 0.86, 0.86), PAINT, closed=False)
    out = []
    for k, (idx, c, code) in enumerate(g.f):
        col = k % cols
        out.append((idx, (1.0, 1.0, 1.0) if col % 2 else (0.82, 0.82, 0.82), code))   # волны шифера
    g.f = out
    g += loft(back, (0.45, 0.33, 0.22), MATTE, closed=False, flip=True)
    edge = front[0] + [r[-1] for r in front[1:-1]] + list(reversed(front[-1])) + [r[0] for r in reversed(front[1:-1])]
    edge.append(edge[0])
    g += tube([p - V(0, 0, 0.016) for p in edge], 0.026, n=6, color=STEEL, code=METAL, caps=False)
    # эмблема: шестерня
    teeth = 8
    gear = []
    for i in range(teeth * 4):
        a = 2 * math.pi * i / (teeth * 4)
        r = 0.175 if i % 4 in (1, 2) else 0.135
        gear.append((r * math.cos(a), r * math.sin(a)))
    em = plate(gear, 0.016, BRASS, METAL, bevel=0.006, inner=(0.6,))
    em.deform(lambda v: V(v.x, v.y, v.z + 0.113 - 0.11 * (v.x / w) ** 2))
    g += em
    g += _boss(0.085, STEEL_L, 0.115)
    for x in (-0.23, 0.23):
        for y in (-0.39, 0.39):
            g += rivet(V(x, y, 0.085 - 0.11 * (x / w) ** 2 + 0.02), V(x * 2, 0, 1), 0.026, BRASS)
    for y in (-0.29, 0.29):
        g += tube([V(u * w, y, 0.085 - 0.11 * u * u + 0.022) for u in (-0.95, -0.5, 0, 0.5, 0.95)], 0.012, n=4,
                  color=WHITE, code=ACCENT, caps=False)
    return g


def s_door():
    out = [(-0.30, -0.42), (0.27, -0.42), (0.31, -0.34), (0.31, 0.05), (0.20, 0.38), (0.13, 0.43), (-0.25, 0.43),
           (-0.31, 0.36), (-0.31, -0.34)]
    g = plate(out, 0.06, WHITE, PAINT, bevel=0.022, bulge=0.025, inner=(0.86, 0.55))
    win = [(-0.24, 0.09), (0.21, 0.09), (0.135, 0.35), (-0.24, 0.35)]
    g += plate(win, 0.02, (0.30, 0.52, 0.60), METAL, bevel=0.008, inner=(0.7,)).move(0, 0, 0.06)
    g += tube([V(x, y, 0.072) for x, y in win + win[:1]], 0.019, n=4, color=(0.1, 0.1, 0.11), caps=False)
    g += tube([V(-0.20, 0.17, 0.078), V(-0.05, 0.31, 0.078)], 0.008, n=4, color=(0.85, 0.93, 0.95))
    g += rbox((0.19, -0.02, 0.07), (0.12, 0.045, 0.035), 0.014, STEEL_L, METAL)
    g += tube([V(-0.31, -0.11, 0.035), V(0.0, -0.11, 0.065), V(0.31, -0.11, 0.035)], 0.018, n=4, color=IRON,
              code=METAL)
    g += ellipsoid((0.10, -0.29, 0.055), (0.09, 0.055, 0.012), 8, 5, RUST, MATTE)
    g += ellipsoid((-0.20, -0.20, 0.06), (0.045, 0.07, 0.01), 7, 4, RUST, MATTE)
    for x, y in ((-0.26, 0.02), (-0.26, -0.37), (0.26, -0.37)):
        g += rivet(V(x, y, 0.05), V(0, 0, 1), 0.026, IRON)
    return g


def s_manhole():
    g = lathe([(0.0, -0.035), (0.34, -0.035), (0.365, -0.01), (0.365, 0.02), (0.34, 0.04), (0.30, 0.042),
               (0.295, 0.022), (0.23, 0.022), (0.225, 0.045), (0.14, 0.048), (0.135, 0.025), (0.0, 0.03)], 14,
              (0.38, 0.33, 0.30), METAL)
    g.xform(Matrix.Rotation(math.pi / 2, 4, "X"))
    for i in range(7):
        a = 2 * math.pi * i / 7
        c = V(0.263 * math.cos(a), 0.263 * math.sin(a), 0.035)
        g += rbox((0, 0, 0), (0.075, 0.045, 0.028), 0.01, (0.55, 0.48, 0.40), METAL).rot(rz=math.degrees(a)).move(*c)
    for x in (-0.055, 0.055):
        g += rbox((x, 0, 0.055), (0.05, 0.17, 0.03), 0.012, (0.55, 0.48, 0.40), METAL)
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        p = V(0.32 * math.cos(a), 0.32 * math.sin(a), 0.04)
        g += cone(p, p + V(0, 0, 0.11), 0.045, 6, STEEL_L, METAL)
    return g


# ----------------------------------------------------------------- посадка в руку

def in_right(geo):
    return geo.move(HAND_R.x, HAND_R.y, HAND_R.z).weight("handslot.r")


def in_left(geo):
    return geo.move(HAND_L.x, HAND_L.y, HAND_L.z).weight("handslot.l")


def on_shield(geo):
    geo.xform(Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(math.pi, 4, "Y"))
    geo.move(0, 0.085, 0)
    return in_left(geo)


ONE = {"w_pipe": w_pipe, "w_machete": w_machete, "w_gladius": w_gladius, "w_signaxe": w_signaxe, "w_mace": w_mace,
       "w_wrench": w_wrench, "w_trident": w_trident, "w_bat": w_bat, "w_sledge": w_sledge, "w_blade": w_blade,
       "w_saw": w_saw, "w_glaive": w_glaive, "w_crossbow": w_crossbow, "w_javelin": javelin_geo}
SHIELDS = {"s_lid": s_lid, "s_stop": s_stop, "s_tire": s_tire, "s_scutum": s_scutum, "s_door": s_door,
           "s_manhole": s_manhole}

WEAPON_PARTS = {}
for _n, _f in ONE.items():
    WEAPON_PARTS[_n] = (lambda f=_f: in_right(f()))
WEAPON_PARTS["w_claw_r"] = lambda: in_right(_claw())
WEAPON_PARTS["w_claw_l"] = lambda: in_left(_claw().mirror_x())
WEAPON_PARTS["w_knife_r"] = lambda: in_right(_knife())
WEAPON_PARTS["w_knife_l"] = lambda: in_left(_knife())
WEAPON_PARTS["w_net"] = lambda: in_left(net_bundle())
for _n, _f in SHIELDS.items():
    WEAPON_PARTS[_n] = (lambda f=_f: on_shield(f()))
