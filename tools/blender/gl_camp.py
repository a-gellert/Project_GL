"""Лагерь Scrap Pit: двор школы гладиаторов.

blender --background --factory-startup --python tools/blender/gl_camp.py

Помост бойца в начале координат (верх на y = 0.03), боец смотрит на +Z, камера
стоит со стороны +Z. Пишет assets/models/camp/* и data/gen/camp_meta.lua.
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from gl_common import (ACCENT, CLOTH, GLOW, MATTE, METAL, Geo, V, cone, ellipsoid, export_glb, glb_stats,
                       lathe, loft, lua_value, make_object, path, quantize, rbox, ring, torus, tube, vc_material)
from gl_gameobject import go_text, model_text, write
import gl_arena as A
import gl_weapons as W

DIRT = (0.62, 0.45, 0.30)
DIRT_D = (0.45, 0.31, 0.21)
STONE = (0.60, 0.54, 0.47)
STRAW = (0.84, 0.66, 0.28)
BURLAP = (0.72, 0.56, 0.34)

FORGE = (-8.0, -5.6)
RACK = (-10.4, -2.4)
RING = (0.0, -11.0)
TENT = (7.9, -6.6)
FIRE = (6.4, 3.0)
GATE_Z = -16.2
DUMMIES = [(-11, -1), (-12, -10), (11, -10), (12, 1), (-11, 6), (-1.1, -11.2), (1.2, -11.6)]
SITTERS = [(5.0, 3.5), (7.7, 2.0)]


def floor_color(p, c):
    r = math.hypot(p.x, p.z)
    # мощёная дорожка к воротам и вытоптанный круг у помоста
    if abs(p.x + 0.5 * A.noise2(p.z, p.x)) < 1.7 and -16.5 < p.z < -1.5 and math.hypot(p.x, p.z - RING[1]) > 3.0:
        c = A.mix(c, STONE, 0.55)
    if r < 3.2:
        c = A.mix(c, (0.80, 0.63, 0.42), 0.5 * (1 - r / 3.2) + 0.2)
    for (x, z), rad, col, k in ((FORGE, 3.2, (0.16, 0.11, 0.09), 0.8), (RING, 3.3, STRAW, 0.75),
                                (FIRE, 2.6, (0.24, 0.17, 0.12), 0.6), (TENT, 3.4, (0.52, 0.26, 0.16), 0.35)):
        d = math.hypot(p.x - x, p.z - z) * (1 + 0.2 * A.noise2(p.x * 3, p.z * 3, rad))
        if d < rad:
            c = A.mix(c, col, k * min(1.0, 1.6 * (1 - d / rad)))
    return c


def platform():
    g = lathe([(1.85, 0.0), (1.74, 0.03), (1.45, 0.03), (1.40, 0.022), (0.0, 0.022)], 24, STONE, MATTE)
    g.paint(A.IRON, METAL, lambda p: math.hypot(p.x, p.z) > 1.55)
    for i in range(12):
        a = i * 30
        x, _, z = A.polar(a, 1.66)
        g += cone((x, 0.02, z), (x, 0.065, z), 0.05, 6, A.MUSTARD, METAL)
    for i in range(8):
        g += A.box((0, 0.024, 1.0), (0.04, 0.006, 0.7), A.shade(STONE, 0.6)).rot(ry=i * 45)
    return g


def wall_run(rng, angle, r, x0, x1, kinds, low=False):
    """Ряд модулей вдоль касательной на расстоянии r; x0..x1 — локальные концы."""
    g = Geo()
    n = max(1, round((x1 - x0) / 2.8))
    w = (x1 - x0) / n
    for i in range(n):
        x = x0 + w * (i + 0.5)
        kind = kinds[(i + int(angle / 90)) % len(kinds)]
        if low:
            m = Geo()
            for j in range(3):
                m += A.tire_stack(rng, rng.randint(2, 4), 0.45).move(-w / 3 + j * w / 3, 0, 0.45)
        elif kind is A.car_stack:
            m = A.car_stack(rng).scale(w / 2.45, 1, 1)
        else:
            m = kind(rng, w + 0.04)
        g += m.move(x, 0, r).rot(ry=angle)
    return g


def walls(rng):
    kinds = [A.panel_wall, A.car_stack, A.panel_wall, A.container, A.tire_wall, A.panel_wall]
    g = Geo()
    g += wall_run(rng, 180, 17.0, -16.0, -2.8, kinds)
    g += wall_run(rng, 180, 17.0, 2.8, 16.0, kinds)
    g += wall_run(rng, 90, 16.0, -14.0, 17.0, kinds)
    g += wall_run(rng, 270, 16.0, -17.0, 14.0, kinds)
    g += wall_run(rng, 0, 14.0, -16.0, 16.0, kinds, low=True)
    g += A.gate_frame(A.RUST, A.IRON).rot(ry=180).move(0, 0, GATE_Z)
    g += A.gate_bars().move(0, 0, GATE_Z - 0.1)
    return g


def decor(rng):
    g = Geo()
    for x in (-3.6, 3.6):
        g += A.pole_banner(5.0, CLOTH).rot(ry=180).move(x, 0, -15.9)
        g += A.torch().rot(ry=180).move(x * 0.86, 3.0, -16.15)
    for x, z in ((-15.3, -12), (-15.3, -2), (15.3, -12), (15.3, -2)):
        g += A.pole_banner(4.4, ACCENT).rot(ry=-90 if x > 0 else 90).rot(ry=180, pivot=(0, 0, 0)).move(x, 0, z)
    g += A.crane(rng, A.MUSTARD).rot(ry=40).move(-21, 0, -21)
    # бараки и хлам за стенами
    for x, z, w, h, col in ((-12, -22, 7, 5.5, A.RUST), (11, -23, 9, 6.5, A.TEAL), (22, -8, 6, 5, A.STEEL),
                            (-22, 2, 6, 4.5, (0.44, 0.30, 0.20))):
        yaw = math.degrees(math.atan2(x, z))
        house = A.box((0, h / 2, 0), (w, h, 4), col)
        roof = loft([[V(-w / 2 - 0.4, h, -2.4), V(w / 2 + 0.4, h, -2.4), V(w / 2 + 0.4, h, 2.4), V(-w / 2 - 0.4, h, 2.4)],
                     [V(-w / 2, h + 1.6, -0.1), V(w / 2, h + 1.6, -0.1), V(w / 2, h + 1.6, 0.1), V(-w / 2, h + 1.6, 0.1)]],
                    A.RUST_D, MATTE, cap1=True, flip=True)
        house += roof
        for i in range(int(w // 2)):
            house += A.box((-w / 2 + 1.2 + i * 2, h * 0.68, -2.02), (0.8, 0.9, 0.08), (1.0, 0.72, 0.28), GLOW)
        g += house.rot(ry=yaw).move(x, 0, z)
    for i in range(14):
        a = i * 360 / 14 + rng.uniform(-8, 8)
        col = A.mix(A.HAZE, (0.42, 0.26, 0.26), rng.random())
        if i % 4 == 0:
            m = lathe([(1.4, 0), (1.0, rng.uniform(11, 15)), (1.25, rng.uniform(15.3, 16))], 7, col)
        else:
            m = A.junk_mound(rng, rng.uniform(5, 9), rng.uniform(5, 10), col)
        g += A.place(m, a, rng.uniform(32, 46))
    return g


# ----------------------------------------------------------------- станции

def anvil():
    g = lathe([(0.34, 0.0), (0.28, 0.1), (0.3, 0.45)], 9, A.WOOD, MATTE, cap1=True)
    g += rbox((0, 0.53, 0), (0.34, 0.16, 0.26), 0.03, A.IRON, METAL)
    g += rbox((0, 0.70, 0), (0.62, 0.18, 0.30), 0.03, (0.38, 0.38, 0.42), METAL)
    g += cone((0.29, 0.72, 0), (0.62, 0.76, 0), 0.10, 7, (0.38, 0.38, 0.42), METAL)
    g += tube([(-0.2, 0.83, 0.1), (0.15, 0.82, -0.12)], 0.025, 5, A.WOOD)
    g += rbox((0.17, 0.83, -0.13), (0.1, 0.09, 0.18), 0.02, A.IRON, METAL)
    return g


def forge(rng):
    g = Geo()
    brick = (0.52, 0.24, 0.16)
    g += rbox((0, 0.5, 0), (2.1, 1.0, 1.4), 0.1, brick, MATTE)
    for i in range(10):
        g += rbox((rng.uniform(-0.85, 0.85), 0.18 + 0.28 * (i % 3), 0.70), (0.42, 0.2, 0.06), 0.03,
                  A.shade(brick, rng.uniform(0.75, 1.3)), MATTE)
    g += rbox((0, 1.06, 0), (2.3, 0.16, 1.55), 0.05, STONE, MATTE)
    g += lathe([(0.55, 1.14), (0.0, 1.30)], 9, (1.0, 0.36, 0.05), GLOW, sz=0.8)
    for _ in range(9):
        a, d = rng.uniform(0, 6.28), rng.uniform(0.05, 0.42)
        g += cone((math.sin(a) * d, 1.16, math.cos(a) * d), (math.sin(a) * d, 1.34, math.cos(a) * d), 0.08, 4,
                  rng.choice(((1.0, 0.75, 0.18), (1.0, 0.45, 0.08))), GLOW)
    for sx in (-1, 1):
        g += A.box((sx * 0.98, 1.65, -0.45), (0.22, 1.1, 0.5), brick)
    g += lathe([(0.95, 2.1), (0.34, 2.85), (0.32, 4.1), (0.42, 4.15), (0.40, 4.3)], 8, (0.30, 0.27, 0.27), METAL,
               sz=0.7, cap0=True).move(0, 0, -0.3)
    g += torus((0, 3.5, -0.3), 0.33, 0.05, 10, 4, A.RUST, METAL)
    # меха и бочка с водой
    g += rbox((1.45, 0.62, -0.1), (0.62, 0.34, 0.8), 0.12, (0.36, 0.20, 0.10), MATTE, taper=0.7)
    g += A.box((1.45, 0.3, -0.1), (0.5, 0.3, 0.6), A.WOOD)
    g += A.barrel(rng, A.RUST).move(-1.55, 0, 0.25)
    g += lathe([(0.27, 0.905), (0.0, 0.91)], 10, (0.15, 0.36, 0.44), METAL).move(-1.55, 0, 0.25)
    return g


def rack(rng):
    g = Geo()
    for x in (-1.45, 1.45):
        g += tube([(x, 0, -0.35), (x, 1.5, 0)], 0.08, 6, A.WOOD)
        g += tube([(x, 0, 0.35), (x, 1.5, 0)], 0.08, 6, A.WOOD)
    g += tube([(-1.65, 1.18, 0.11), (1.65, 1.18, 0.11)], 0.065, 6, A.WOOD)
    g += tube([(-1.65, 0.34, 0.28), (1.65, 0.34, 0.28)], 0.065, 6, A.WOOD)
    for i, fn in enumerate((W.w_gladius, W.w_signaxe, W.w_sledge, W.w_trident, W.w_mace, W.w_machete)):
        w = fn().rot(rx=-90)
        low = min(v.y for v in w.v)
        g += w.move(-1.2 + i * 0.47, 0.38 - low, 0.24).rot(rx=-9, pivot=(0, 0.38, 0.24))
    for fn, x in ((W.s_stop, -1.9), (W.s_lid, 1.9)):
        g += fn().rot(rx=-14).move(x, 0.44, 0.25)
    return g


def dummy(rng):
    g = tube([(0, 0, 0), (0, 1.75, 0)], 0.085, 7, A.WOOD)
    g += tube([(-0.55, 1.18, 0), (0.55, 1.18, 0)], 0.06, 6, A.WOOD)
    g += lathe([(0.12, 0.55), (0.30, 0.68), (0.27, 1.05), (0.33, 1.22), (0.12, 1.36)], 10, BURLAP, MATTE, sz=0.75,
               cap0=True)
    g += torus((0, 0.78, 0), 0.29, 0.03, 12, 3, A.IRON, METAL, sz=0.75)
    g += lathe([(0.21, 1.42), (0.24, 1.72), (0.0, 1.75)], 9, A.STEEL, METAL, cap0=True)
    g += A.box((0, 1.58, 0.232), (0.24, 0.05, 0.03), A.IRON)
    for r, col in ((0.17, A.WHITE), (0.11, A.BRICK), (0.05, A.WHITE)):
        z = 0.245 + (0.17 - r) * 0.12
        g += lathe([(r, 0.0), (0.0, 0.006)], 10, col, MATTE).rot(rx=90).move(0, 0.98, z)
    for x in (-0.55, 0.55):
        for k in range(3):
            g += cone((x, 1.18, 0), (x * 1.22 + (k - 1) * 0.02, 1.0 + k * 0.03, (k - 1) * 0.07), 0.05, 4, STRAW, MATTE)
    g += lathe([(0.34, 0.0), (0.25, 0.1), (0.1, 0.13)], 8, STONE, MATTE)
    return g


def training_ring():
    g = Geo()
    posts = []
    for i in range(12):
        a = i * 30 + 15
        if a in (15, 345):
            posts.append(None)
        x, _, z = A.polar(a, 2.9)
        posts.append((x, z))
        g += tube([(x, 0, z), (x, 1.0, z)], 0.09, 6, A.WOOD)
        g += cone((x, 1.0, z), (x, 1.14, z), 0.11, 6, A.BRICK, MATTE)
    pts = [p for p in posts if p]
    # верёвки: проход со стороны +Z остаётся открытым
    for i in range(len(pts) - 1):
        (x0, z0), (x1, z1) = pts[i], pts[i + 1]
        if z0 > 2.6 and z1 > 2.6:
            continue
        for h in (0.55, 0.88):
            g += tube([(x0, h, z0), ((x0 + x1) / 2, h - 0.07, (z0 + z1) / 2), (x1, h, z1)], 0.028, 4, BURLAP,
                      MATTE, caps=False)
    return g


def helmet_prop(col, crest):
    g = lathe([(0.2, 0.0), (0.21, 0.08), (0.17, 0.2), (0.08, 0.27), (0.0, 0.28)], 9, col, METAL)
    g += torus((0, 0.03, 0), 0.21, 0.025, 12, 4, A.MUSTARD, METAL)
    g += cone((0, 0.27, 0), (0, 0.42, -0.06), 0.06, 6, crest, MATTE)
    return g


def tent(rng):
    g = Geo()
    for x in (-1.9, 1.9):
        for z, h in ((-1.4, 2.9), (1.2, 2.3)):
            g += tube([(x, 0, z), (x, h, z)], 0.085, 6, A.WOOD)
            g += ellipsoid((x, h + 0.08, z), (0.1, 0.1, 0.1), 6, 4, A.MUSTARD, METAL)
    stripes = 8
    for i in range(stripes):
        x0, x1 = -2.15 + i * 4.3 / stripes, -2.15 + (i + 1) * 4.3 / stripes
        code, col = (ACCENT, A.WHITE) if i % 2 else (MATTE, A.WHITE)
        rows = [(-1.55, 2.92), (-0.1, 2.85), (1.4, 2.32), (1.55, 2.02)]
        top = loft([[V(x0, y, z), V(x1, y, z)] for z, y in rows], col, code, closed=False, flip=False)
        under = top.copy().move(0, -0.015, 0)
        under.f = [(tuple(reversed(f[0])), f[1], f[2]) for f in under.f]
        # верх должен смотреть вверх
        a, b, c = (top.v[j] for j in top.f[0][0][:3])
        if (b - a).cross(c - a).y < 0:
            top.f = [(tuple(reversed(f[0])), f[1], f[2]) for f in top.f]
            under.f = [(tuple(reversed(f[0])), f[1], f[2]) for f in under.f]
        g += top
        g += under
        g += cone(((x0 + x1) / 2, 2.05, 1.55), ((x0 + x1) / 2, 1.78, 1.58), (x1 - x0) / 2, 4, col, code)
    g += rbox((0, 0.48, 0.75), (3.0, 0.96, 0.7), 0.05, A.WOOD, MATTE)
    g += rbox((0, 0.99, 0.75), (3.2, 0.09, 0.85), 0.02, (0.62, 0.42, 0.22), MATTE)
    for i in range(6):
        g += A.box((-1.25 + i * 0.5, 0.48, 1.105), (0.08, 0.9, 0.02), A.shade(A.WOOD, 0.65))
    for x, col, cr in ((-1.05, (0.80, 0.82, 0.86), A.BRICK), (-0.45, A.MUSTARD, A.TEAL)):
        g += helmet_prop(col, cr).move(x, 1.035, 0.75)
    for i in range(5):
        x = 0.25 + i * 0.22
        g += lathe([(0.07, 0.0), (0.085, 0.14), (0.03, 0.2), (0.035, 0.27)], 7,
                   rng.choice(((0.2, 0.55, 0.3), (0.65, 0.18, 0.12), (0.2, 0.35, 0.6))), METAL, cap1=True).move(
            x, 1.035, 0.7 + 0.12 * (i % 2))
    g += W.s_lid().rot(rx=-12).move(1.95, 0.45, 1.45)
    for x, z in ((-1.3, -0.8), (-0.7, -1.0), (1.2, -0.9)):
        g += rbox((x, 0.35, z), (0.7, 0.7, 0.7), 0.05, A.WOOD, MATTE).rot(ry=rng.uniform(-20, 20), pivot=(x, 0, z))
    g += ellipsoid((0.4, 0.28, -0.9), (0.42, 0.34, 0.36), 9, 5, BURLAP, MATTE)
    return g


def campfire(rng):
    g = Geo()
    for i in range(10):
        x, _, z = A.polar(i * 36, 0.62)
        g += ellipsoid((x, 0.09, z), (0.17, 0.13, 0.17), 6, 4, A.shade(STONE, rng.uniform(0.75, 1.1)), MATTE)
    for i in range(5):
        a = i * 72
        x, _, z = A.polar(a, 0.46)
        g += tube([(x, 0.05, z), (-x * 0.2, 0.36, -z * 0.2)], 0.075, 6, (0.24, 0.14, 0.08))
    for r, h, col, x, z in ((0.27, 0.95, (1.0, 0.42, 0.06), 0, 0), (0.17, 0.66, (1.0, 0.74, 0.16), 0.04, 0.08),
                            (0.13, 0.62, (1.0, 0.30, 0.04), -0.2, -0.06), (0.11, 0.52, (1.0, 0.55, 0.08), 0.2, -0.1)):
        g += lathe([(r * 0.5, 0.08), (r, h * 0.33), (r * 0.55, h * 0.66), (0.0, h)], 6, col, GLOW).move(x, 0, z)
    # бревно и чурбаки за спинами сидящих
    for x, z in SITTERS:
        dx, dz = x - FIRE[0], z - FIRE[1]
        d = math.hypot(dx, dz)
        ux, uz = dx / d, dz / d
        cx, cz = dx + ux * 0.55, dz + uz * 0.55
        g += tube([(cx - uz * 0.7, 0.2, cz + ux * 0.7), (cx + uz * 0.7, 0.2, cz - ux * 0.7)], 0.21, 8, A.WOOD)
    g += lathe([(0.24, 0.0), (0.24, 0.34), (0.0, 0.35)], 9, A.WOOD, MATTE).move(-0.4, 0, -1.55)
    g += helmet_prop(A.STEEL, A.BRICK).move(-0.4, 0.35, -1.55)
    return g


def clutter(rng):
    g = Geo()
    for x, z, n in ((-13.6, -14.5, 4), (-12.4, -15.0, 3), (13.8, -14.6, 5), (14.2, 5.5, 3), (-14.3, 9.5, 4)):
        g += A.tire_stack(rng, n, 0.58).move(x, 0, z)
    for x, z, col in ((9.9, -3.4, A.BRICK), (10.6, -3.9, A.TEAL), (-4.6, 2.2, A.MUSTARD), (13.6, -6.0, A.RUST)):
        g += A.barrel(rng, col).move(x, 0, z)
    for x, z, s in ((-4.1, 1.1, 0.9), (4.2, 1.6, 0.7), (-13.5, 3.5, 1.0), (-13.3, 2.4, 0.65)):
        g += rbox((x, s / 2, z), (s, s, s), 0.05, (0.62, 0.42, 0.22), MATTE).rot(ry=rng.uniform(-30, 30), pivot=(x, 0, z))
        for y in (s * 0.12, s * 0.88):
            g += A.box((x, y, z), (s + 0.04, s * 0.1, s + 0.04), A.WOOD).rot(ry=0, pivot=(x, 0, z))
    g += A.car(rng, A.TEAL, True).rot(ry=-65).move(12.8, 0, -1.8 - 8.6)
    return g


# ----------------------------------------------------------------- сборка

def export(name, parts, material):
    A.clear_scene()
    mat = vc_material(material)
    objs = [make_object(mesh, *quantize(g.copy(), ao), None, mat, sharp=50.0) for mesh, g, ao in parts]
    out = path("assets", "models", "camp", name + ".glb")
    export_glb(out, objs)
    stats = glb_stats(out)
    print("[camp] %-14s %6d tris %d meshes %d KB" % (name, sum(s[0] for s in stats.values()), len(stats),
                                                   os.path.getsize(out) // 1024))
    rel = "assets/models/camp/" + name
    write(rel + ".model", model_text("/" + rel + ".glb", {material: A.MATERIALS[material]}, name))


def main():
    rng = random.Random(5)
    floor = A.floor_disc(48.0, 18.0, DIRT, DIRT_D, floor_color, seg=48, step=1.15, seed=8.0)
    floor += A.scatter_debris(rng, 13.0, 40, (DIRT_D, STONE, A.BONE))
    wall = walls(rng)
    deco = decor(rng)

    stations = Geo()
    stations += platform()
    stations += forge(rng).move(FORGE[0], 0, FORGE[1])
    stations += anvil().rot(ry=-30).move(FORGE[0] + 1.0, 0, FORGE[1] + 1.55)
    stations += rack(rng).rot(ry=32).move(RACK[0], 0, RACK[1])
    stations += training_ring().move(RING[0], 0, RING[1])
    for x, z in DUMMIES:
        yaw = math.degrees(math.atan2(-x, -z)) + rng.uniform(-20, 20)
        stations += dummy(rng).rot(ry=yaw).move(x, 0, z)
    stations += tent(rng).rot(ry=-22).move(TENT[0], 0, TENT[1])
    stations += campfire(rng).move(FIRE[0], 0, FIRE[1])
    stations += clutter(rng)

    export("camp", [("floor", floor, A.ao_of(floor, [wall, stations], 1.2, 0.75, None)),
                    ("walls", wall, A.ao_of(wall, (), 0.9, 0.7)),
                    ("decor", deco, A.ao_of(deco, (), 0.8, 0.4, None))], "M_world")
    export("camp_cover", [("stations", stations, A.ao_of(stations, (), 0.6, 0.65))], "M_cover")
    write("assets/models/camp/camp.go", go_text([
        ("model", "/assets/models/camp/camp.model"),
        ("cover", "/assets/models/camp/camp_cover.model"),
        ("sky", "/assets/models/arena/sky.model")]))

    def yaw_to(x, z, tx, tz):
        return math.atan2(tx - x, tz - z)

    def st(x, z, nx, nz, tx, tz):
        return {"x": x, "z": z, "npc": {"x": nx, "z": nz, "yaw": yaw_to(nx, nz, tx, tz)}}

    meta = {
        "platform": {"x": 0, "z": 0, "r": 1.75, "h": 0.03},
        "bounds": {"x0": -14.2, "x1": 14.2, "z0": -15.0, "z1": 8.5},
        "blacksmith": st(FORGE[0], FORGE[1], -6.0, -4.0, 0, 3),
        "trainer": st(RING[0], RING[1], 0.0, -7.6, 0, 3),
        "merchant": st(TENT[0], TENT[1], 6.0, -4.0, 0, 3),
        "gate": {"x": 0, "z": -15.4},
        "rack": {"x": RACK[0], "z": RACK[1]},
        "campfire": {"x": FIRE[0], "z": FIRE[1]},
        "sitters": [{"x": x, "z": z, "yaw": yaw_to(x, z, *FIRE)} for x, z in SITTERS],
        "dummies": [{"x": x, "z": z} for x, z in DUMMIES[:5]],
        "blockers": [{"x": x, "z": z, "r": r} for x, z, r in
                     [(FORGE[0], FORGE[1], 1.6), (FORGE[0] + 1.0, FORGE[1] + 1.55, 0.4), (RACK[0], RACK[1], 1.6),
                      (TENT[0], TENT[1], 2.1), (FIRE[0], FIRE[1], 0.75), (9.9, -3.4, 0.4), (10.6, -3.9, 0.4),
                      (-4.6, 2.2, 0.4), (-4.1, 1.1, 0.6), (4.2, 1.6, 0.5), (-13.4, 3.0, 0.9), (12.8, -10.4, 1.3)]
                     + [(x, z, 0.4) for x, z in DUMMIES]],
    }
    write("data/gen/camp_meta.lua", "-- Пишет tools/blender/gl_camp.py. yaw — для vmath.quat_rotation_y "
                                    "(боец смотрит на +Z).\nreturn {\n"
          + "".join("\t%s = %s,\n" % (k, lua_value(v)) for k, v in meta.items()) + "}\n")


if __name__ == "__main__":
    main()
