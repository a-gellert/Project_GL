"""Арены Scrap Pit: пол, стены, трибуны, зрители, декор, дальний план, небо.

blender --background --factory-startup --python tools/blender/gl_arena.py -- [арена...]

Начало координат — центр арены, пол на y = 0. Угол везде от +Z к +X.
Пишет assets/models/arena/*.glb|.model|.go и data/gen/arena_meta.lua.
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy

from gl_common import (ACCENT, CLOTH, GLOW, MATTE, METAL, Geo, V, bake_ao, clamp, cone, ellipsoid,
                       export_glb, glb_stats, lathe, lerp, loft, lua_value, make_object, path, quantize,
                       rbox, ring, torus, tube, vc_material)
from gl_gameobject import go_text, model_text, write

SAND = (0.76, 0.58, 0.38)
SAND_D = (0.56, 0.40, 0.26)
RUST = (0.52, 0.25, 0.12)
RUST_D = (0.33, 0.16, 0.09)
TEAL = (0.14, 0.42, 0.43)
MUSTARD = (0.80, 0.56, 0.15)
BRICK = (0.62, 0.17, 0.10)
BONE = (0.86, 0.80, 0.66)
STEEL = (0.50, 0.50, 0.52)
STEEL_L = (0.86, 0.87, 0.90)
IRON = (0.24, 0.22, 0.22)
RUBBER = (0.13, 0.12, 0.13)
WOOD = (0.46, 0.29, 0.15)
CONCRETE = (0.62, 0.57, 0.50)
GLASS = (0.20, 0.28, 0.33)
WHITE = (0.92, 0.90, 0.84)
HAZE = (0.60, 0.42, 0.32)


def shade(c, k):
    return (clamp(c[0] * k), clamp(c[1] * k), clamp(c[2] * k))


def mix(a, b, t):
    return tuple(lerp(x, y, t) for x, y in zip(a, b))


def polar(a, r, y=0.0):
    a = math.radians(a)
    return (math.sin(a) * r, y, math.cos(a) * r)


def place(g, a, r, y=0.0, yaw=0.0):
    """Модуль, построенный «лицом к центру» (внутренняя сторона z=0, наружу +Z),
    ставится на радиус r под углом a."""
    if yaw:
        g.rot(ry=yaw)
    return g.move(0, y, r).rot(ry=a)


def quad(a, b, c, d, color, code=MATTE):
    """Грань; точки против часовой стрелки, если смотреть на лицевую сторону."""
    g = Geo()
    g.v = [V(*a), V(*b), V(*c), V(*d)]
    g.f = [((0, 1, 2, 3), color, code)]
    return g


def box(c, size, color, code=MATTE, bevel=0.0):
    if bevel > 0:
        return rbox(c, size, bevel, color, code)
    x, y, z = c
    hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
    g = Geo()
    g.v = [V(x + sx * hx, y + sy * hy, z + sz * hz) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        g.f.append((f, color, code))
    return g


def beam(a, b, r, color, code=METAL, n=4):
    return tube([a, b], r, n, color, code, caps=False, phase=math.pi / 4)


# --------------------------------------------------------------------------
# Кирпичики свалки
# --------------------------------------------------------------------------

def tire(y, r=0.55, t=0.30, n=8, color=RUBBER):
    """Лежащая покрышка, низ на высоте y."""
    prof = [(r * 0.90, y), (r, y + t * 0.3), (r, y + t * 0.7), (r * 0.90, y + t), (r * 0.5, y + t - 0.03)]
    return lathe(prof, n, color, MATTE)


def tire_stack(rng, count, r=0.55, n=8):
    g = Geo()
    for i in range(count):
        c = shade(RUBBER, rng.uniform(0.85, 1.5))
        if i == count - 1 and rng.random() < 0.3:
            c = rng.choice((BRICK, WHITE, MUSTARD))
        g += tire(i * 0.29, r * rng.uniform(0.93, 1.04), 0.30, n, c).rot(ry=rng.uniform(0, 36)).move(
            rng.uniform(-0.05, 0.05), 0, rng.uniform(-0.05, 0.05))
    return g


def wheel(x, y, z, r=0.30, w=0.22, n=6):
    g = lathe([(0.0, -w / 2), (r * 0.82, -w / 2), (r, -w * 0.2), (r, w * 0.2), (r * 0.82, w / 2), (0.0, w / 2)],
              n, RUBBER, MATTE)
    g += lathe([(r * 0.45, -w / 2 - 0.02), (0.0, -w / 2 - 0.04)], n, STEEL, METAL)
    return g.rot(rx=90).move(x, y, z)


def car(rng, color, wheels=True, w=2.5):
    """Помятая легковушка вдоль X, лицом (бортом) к -Z, низ на y=0."""
    g = Geo()
    dark = shade(color, 0.72)
    g += rbox((0, 0.46, 0.55), (w, 0.50, 1.05), 0.14, color, MATTE, taper=0.95)
    g += rbox((-0.15, 0.93, 0.55), (w * 0.55, 0.46, 0.95), 0.16, dark, MATTE, taper=0.74)
    g += rbox((-0.15, 0.94, 0.09), (w * 0.40, 0.27, 0.07), 0.02, GLASS, METAL, taper=0.78)
    g += box((w / 2 - 0.02, 0.52, 0.2), (0.07, 0.12, 0.22), (0.95, 0.85, 0.55), METAL)
    g += box((-w / 2 + 0.02, 0.52, 0.2), (0.07, 0.10, 0.22), BRICK, MATTE)
    g += box((0, 0.27, 0.02), (w * 0.98, 0.13, 0.1), IRON, METAL)
    if wheels:
        for x in (-w * 0.30, w * 0.30):
            g += wheel(x, 0.30, 0.03)
    # вмятины и пятна ржавчины
    seed = rng.uniform(0, 100)
    g.deform(lambda v: v + V(0.0, 0.05 * math.sin(v.x * 5.1 + seed) * math.sin(v.z * 7.0 + seed), 0.0)
             if v.y > 0.55 else v)
    g.paint(RUST, MATTE, lambda p: math.sin(p.x * 4.3 + seed) * math.sin(p.y * 6.1 - seed) > 0.62 and p.z > -0.01
            and p.y > 0.3 and p.y < 0.75)
    return g


def car_stack(rng):
    g = Geo()
    cols = [BRICK, TEAL, MUSTARD, RUST, (0.30, 0.40, 0.58), BONE, (0.35, 0.44, 0.22)]
    rng.shuffle(cols)
    g += car(rng, cols[0], True).rot(rz=rng.uniform(-2, 2))
    g += car(rng, cols[1], False, 2.4).scale(1, 0.82, 1).rot(rz=rng.uniform(-6, 6), pivot=(0, 0.5, 0)).move(
        rng.uniform(-0.15, 0.15), 1.14, 0.15)
    if rng.random() < 0.55:
        g += car(rng, cols[2], False, 2.2).scale(0.9, 0.62, 0.9).rot(
            rz=rng.uniform(-9, 9), ry=rng.uniform(-15, 15), pivot=(0, 0.5, 0.5)).move(rng.uniform(-0.3, 0.3), 2.02, 0.3)
    else:
        g += tire_stack(rng, 2, 0.45, 8).move(rng.uniform(-0.7, 0.7), 2.05, 0.6)
    return g


def corrugated(rng, width, height, color, cols=14):
    """Лист профнастила лицом к -Z, с рваным верхом."""
    g = Geo()
    lo, hi = [], []
    for i in range(cols + 1):
        x = -width / 2 + width * i / cols
        z = 0.14 if i % 2 else 0.06
        lo.append(V(x, 0.0, z))
        hi.append(V(x, height + rng.uniform(-0.16, 0.12), z + 0.03))
    g = loft([lo, hi], color, MATTE, closed=False, flip=True)
    split = rng.uniform(0.25, 0.55)
    g.paint(shade(color, 0.72), MATTE, lambda p: p.x < -width / 2 + width * split)
    return g


def panel_wall(rng, width=2.6):
    color = rng.choice((RUST, TEAL, MUSTARD, STEEL, RUST_D, (0.44, 0.30, 0.20)))
    h = rng.uniform(2.55, 2.95)
    g = corrugated(rng, width, h, color)
    g += box((0, h * 0.34, 0.02), (width, 0.14, 0.09), IRON, METAL)
    g += box((0, h * 0.80, 0.02), (width, 0.14, 0.09), IRON, METAL)
    g += box((-width / 2 + 0.06, h / 2 + 0.1, 0.06), (0.14, h + 0.2, 0.14), IRON, METAL)
    if rng.random() < 0.6:
        px = rng.uniform(-0.6, 0.6)
        g += box((px, rng.uniform(1.1, 1.8), 0.02), (rng.uniform(0.5, 0.95), rng.uniform(0.4, 0.8), 0.05),
                 rng.choice((BONE, BRICK, STEEL, TEAL)), MATTE).rot(rz=rng.uniform(-9, 9), pivot=(px, 1.4, 0))
    return g


def container(rng, width=2.6):
    color = rng.choice((TEAL, BRICK, (0.24, 0.34, 0.52), MUSTARD))
    g = box((0, 1.35, 0.75), (width, 2.7, 1.2), color, MATTE, 0.05)
    for i in range(6):
        x = -width / 2 + 0.25 + i * (width - 0.5) / 5
        g += box((x, 1.35, 0.14), (0.14, 2.45, 0.06), shade(color, 0.78))
    for y in (0.08, 2.66):
        g += box((0, y, 0.10), (width + 0.04, 0.16, 0.12), IRON, METAL)
    return g


def tire_wall(rng, width=2.6):
    g = Geo()
    n = 2
    for i in range(n):
        x = -width / 2 + width * (i + 0.5) / n
        g += tire_stack(rng, rng.randint(6, 8), width / n / 2 * 1.02).move(x, 0, 0.6)
    g += corrugated(rng, width, 2.3, RUST_D, 8).move(0, 0, 0.75)
    return g


def spikes_module(rng, width):
    """Участок с шипами: тёмный щит, сверкающие колья и полосатый брус."""
    g = corrugated(rng, width, 2.45, (0.22, 0.15, 0.13), 12).move(0, 0, 0.18)
    g += box((0, 0.22, 0.12), (width, 0.34, 0.22), WOOD)
    stripes = 6
    for i in range(stripes):
        x = -width / 2 + width * (i + 0.5) / stripes
        g += box((x, 2.40, 0.05), (width / stripes, 0.30, 0.16), BRICK if i % 2 else WHITE)
    for row, (y, off) in enumerate(((0.62, 0.0), (1.22, 0.5), (1.82, 0.0))):
        g += box((0, y, 0.16), (width, 0.12, 0.10), IRON, METAL)
        cnt = 6
        for i in range(cnt - (1 if off else 0)):
            x = -width / 2 + width * (i + 0.5 + off) / cnt
            tip = (x + rng.uniform(-0.04, 0.04), y + rng.uniform(-0.03, 0.09), -0.44)
            g += cone((x, y, 0.14), tip, 0.085, 5, STEEL_L, METAL)
            g.f[-3:] = [(f[0], (0.62, 0.20, 0.14) if rng.random() < 0.18 else f[1], f[2]) for f in g.f[-3:]]
    return g


# --------------------------------------------------------------------------
# Общие части арен
# --------------------------------------------------------------------------

def noise2(x, z, s=0.0):
    return (math.sin(x * 0.71 + z * 0.33 + s) + math.sin(x * -0.29 + z * 0.87 + 2.1 * s)
            + math.sin(x * 1.63 - z * 1.21 + 3.7 * s) * 0.5) / 2.5


def floor_disc(outer, radius, base, dark, color_at=None, seg=64, step=1.15, seed=3.0, hole=0.0):
    """Диск пола с пятнами в цветах вершин."""
    radii = [outer]
    r = radius
    while r > max(0.6, hole + 0.3):
        radii.append(r)
        r -= step
    radii.append(hole)
    rings = [ring(0, 0, 0, r, r, seg, phase=(i % 2) * math.pi / seg) for i, r in enumerate(radii)]
    g = loft(rings, base, MATTE)
    rng = random.Random(int(seed * 100))
    colors = []
    for p in g.v:
        rr = math.hypot(p.x, p.z)
        t = clamp(0.5 + noise2(p.x, p.z, seed) * 0.9)
        c = mix(base, dark, t * 0.6)
        c = shade(c, 1.0 + rng.uniform(-0.035, 0.035))
        c = shade(c, 1.0 - 0.30 * clamp((rr - radius + 3.0) / 3.0))
        if color_at:
            c = color_at(p, c)
        colors.append(c)
    g.f = [(idx, [colors[i] for i in idx], k) for idx, _, k in g.f]
    return g


def scatter_debris(rng, radius, count, colors):
    """Плоский мусор на песке — не мешает ходить."""
    g = Geo()
    for _ in range(count):
        a = rng.uniform(0, 360)
        r = radius * math.sqrt(rng.uniform(0.1, 0.99))
        x, _, z = polar(a, r)
        kind = rng.random()
        if kind < 0.5:
            s = rng.uniform(0.04, 0.12)
            g += cone((x, -0.02, z), (x + s * 0.3, s * 0.7, z), s, 5, shade(rng.choice(colors), 0.9), MATTE)
        elif kind < 0.8:
            g += box((x, 0.012, z), (rng.uniform(0.15, 0.55), 0.02, rng.uniform(0.04, 0.1)),
                     rng.choice((WOOD, RUST, IRON))).rot(ry=rng.uniform(0, 180), pivot=(x, 0, z))
        else:
            g += torus((x, 0.02, z), rng.uniform(0.07, 0.13), 0.02, 7, 3, rng.choice((RUST, IRON)), METAL)
    return g


def stands(inner, tiers, seg=48, color=CONCRETE, riser=None, step_h=0.85, step_d=1.5, base_h=2.0):
    """Ступенчатое кольцо трибун. Возвращает (geo, [(радиус, высота) ярусов])."""
    seats = []
    prof = []
    r, y = inner, base_h
    for i in range(tiers):
        seats.append((r + step_d * 0.55, y))
        prof.append((r, y))
        prof.append((r + step_d, y))
        r += step_d
        y += step_h
    prof.append((r, y + 0.3))
    prof.append((r + 0.5, y + 0.3))
    prof.append((r + 0.9, 0.0))
    prof = [(inner, 0.0)] + prof
    prof.reverse()
    g = lathe(prof, seg, color, MATTE)
    out = []
    for idx, c, k in g.f:
        p = g.fc(idx)
        flat = max(g.v[i].y for i in idx) - min(g.v[i].y for i in idx) < 0.05
        a = int((math.degrees(math.atan2(p.x, p.z)) + 360) / 360 * seg)
        cc = color if flat else (riser or shade(color, 0.62))
        out.append((idx, shade(cc, 1.0 if a % 2 else 0.9), k))
    g.f = out
    return g, seats


SKINS = ((0.96, 0.72, 0.52), (0.82, 0.55, 0.36), (0.58, 0.38, 0.26), (0.98, 0.80, 0.62))
SHIRTS = ((0.80, 0.14, 0.10), (0.95, 0.62, 0.10), (0.12, 0.50, 0.55), (0.86, 0.80, 0.64), (0.30, 0.45, 0.20),
          (0.22, 0.34, 0.66), (0.55, 0.22, 0.48), (0.45, 0.32, 0.22))


def spectator(rng, dim=1.0):
    """Боб-зритель лицом к -Z (к арене), сидит на y=0."""
    skin = shade(rng.choice(SKINS), dim)
    shirt = shade(rng.choice(SHIRTS), dim)
    g = lathe([(0.22, 0.0), (0.27, 0.22), (0.11, 0.50)], 5, shirt, MATTE, sz=0.85)
    hy = 0.70
    head = ellipsoid((0, hy, -0.02), (0.23, 0.23, 0.22), 6, 4, skin, MATTE, phase=math.pi / 6)
    cap = rng.random()
    if cap < 0.45:
        col = shade(rng.choice(((0.30, 0.18, 0.10), (0.12, 0.10, 0.10), (0.75, 0.55, 0.25), STEEL, BRICK)), dim)
        head.paint(col, MATTE, lambda p: p.y > hy + 0.09 or (p.z > 0.05 and p.y > hy - 0.05))
    g += head
    for x in (-0.085, 0.085):
        g += quad((x + 0.028, hy - 0.02, -0.238), (x - 0.028, hy - 0.02, -0.238), (x - 0.028, hy + 0.04, -0.232),
                  (x + 0.028, hy + 0.04, -0.232), (0.08, 0.05, 0.04))
    pose = rng.random()
    for s in (-1, 1):
        if pose < 0.18 or (pose < 0.32 and s > 0):
            g += tube([(s * 0.21, 0.36, 0), (s * 0.36, 0.88, -0.08)], [0.075, 0.06], 3, shirt, MATTE, caps=False)
            g += cone((s * 0.36, 0.85, -0.08), (s * 0.37, 1.03, -0.09), 0.085, 4, skin, MATTE)
    return g


def crowd(rng, seats, spacing=1.0, gaps=(0.0, 180.0), gap_w=6.0, dim=1.0):
    """[(geo, фаза)] зрителей по ярусам."""
    out = []
    for tier, (r, y) in enumerate(seats):
        n = int(2 * math.pi * r / spacing)
        off = rng.uniform(0, 360)
        for i in range(n):
            a = (off + i * 360.0 / n + rng.uniform(-1.0, 1.0)) % 360
            if any(abs((a - g + 180) % 360 - 180) < gap_w for g in gaps) and tier == 0:
                continue
            if rng.random() < 0.1:
                continue
            s = rng.uniform(0.92, 1.14)
            g = spectator(rng, dim).scale(s)
            out.append((place(g, a, r + rng.uniform(-0.15, 0.15), y), rng.random()))
    return out


def pole_banner(height, color_code, cloth=WHITE, pole=IRON):
    """Флаг на шесте лицом к -Z."""
    g = tube([(0, 0, 0), (0, height, 0)], 0.07, 5, pole, METAL, caps=False)
    g += beam((-0.62, height - 0.05, -0.05), (0.62, height - 0.05, -0.05), 0.045, pole)
    pts = [(-0.55, height - 0.1), (0.55, height - 0.1), (0.55, height - 1.75), (0.0, height - 1.45),
           (-0.55, height - 1.75)]
    front = Geo()
    front.v = [V(x, y, -0.09) for x, y in pts]
    front.f = [((0, 4, 3), cloth, color_code), ((0, 3, 1), cloth, color_code), ((1, 3, 2), cloth, color_code)]
    back = front.copy().move(0, 0, 0.012)
    back.f = [(tuple(reversed(i)), c, k) for i, c, k in back.f]
    g += front
    g += back
    g += cone((0, height, 0), (0, height + 0.3, 0), 0.11, 6, MUSTARD, METAL)
    # эмблема: шестерня
    g += lathe([(0.24, 0.0), (0.0, 0.01)], 8, IRON, MATTE).rot(rx=-90).move(0, height - 0.75, -0.1)
    return g


def lattice(height, w, color, segs=5):
    g = Geo()
    for sx in (-1, 1):
        for sz in (-1, 1):
            g += beam((sx * w, 0, sz * w), (sx * w * 0.7, height, sz * w * 0.7), 0.09, color)
    for i in range(segs):
        y0, y1 = height * i / segs, height * (i + 1) / segs
        k0, k1 = w * (1 - 0.3 * i / segs), w * (1 - 0.3 * (i + 1) / segs)
        for sz in (-1, 1):
            g += beam((-k0, y0, sz * k0), (k1, y1, sz * k1), 0.04, color)
        for sx in (-1, 1):
            g += beam((sx * k0, y0, k0), (sx * k1, y1, -k1), 0.04, color)
    return g


def crane(rng, color=MUSTARD):
    g = lattice(10.5, 0.75, color)
    g += box((0, 10.75, 0), (1.5, 0.55, 1.5), color, MATTE, 0.1)
    g += beam((0, 10.9, 1.4), (0, 11.4, -6.5), 0.14, color)
    g += beam((0, 12.6, 0), (0, 11.4, -6.5), 0.04, IRON)
    g += beam((0, 12.6, 0), (0, 11.0, 1.4), 0.04, IRON)
    g += beam((0, 10.9, 0), (0, 12.6, 0), 0.1, color)
    g += box((0, 10.9, 1.7), (1.1, 0.8, 0.9), IRON, METAL, 0.06)
    g += beam((0, 11.4, -6.3), (0, 8.0, -6.3), 0.025, IRON)
    g += car(rng, BRICK, False, 2.2).rot(rz=14, pivot=(0, 0.6, 0)).move(0, 6.9, -6.8)
    return g


def junk_mound(rng, rx, h, color, n=9):
    """Куча хлама для дальнего плана."""
    g = ellipsoid((0, 0, 0), (rx, h, rx * 0.7), 7, 4, color, MATTE, lat0=0, lat1=90)
    seed = rng.uniform(0, 50)
    g.deform(lambda v: v * (1 + 0.22 * math.sin(v.x * 2.3 + seed) * math.sin(v.z * 1.9 + v.y * 3.1)))
    for _ in range(4):
        a = rng.uniform(0, 6.28)
        d = rng.uniform(0.1, 0.7)
        y = h * (1 - d * d) * 0.85
        g += box((math.sin(a) * rx * d, y, math.cos(a) * rx * 0.7 * d),
                 (rng.uniform(0.8, 2.4), rng.uniform(0.5, 1.4), rng.uniform(0.5, 1.2)),
                 shade(color, rng.uniform(0.8, 1.2))).rot(rz=rng.uniform(-35, 35), ry=rng.uniform(0, 180),
                                                          pivot=(math.sin(a) * rx * d, y, math.cos(a) * rx * 0.7 * d))
    return g


def gate_frame(pillar, beam_color, accent=BRICK):
    """Проём 4 м лицом к -Z (внутренняя плоскость z=0)."""
    g = Geo()
    for s in (-1, 1):
        g += box((s * 2.42, 2.1, 0.45), (0.66, 4.2, 0.8), pillar, MATTE, 0.1)
        g += box((s * 2.42, 0.25, 0.45), (0.86, 0.5, 1.0), IRON, METAL, 0.06)
        g += cone((s * 2.42, 4.2, 0.45), (s * 2.42, 5.1, 0.45), 0.22, 6, STEEL_L, METAL)
        for y in (1.2, 2.4, 3.5):
            g += box((s * 2.42, y, 0.04), (0.74, 0.12, 0.06), IRON, METAL)
    g += box((0, 4.0, 0.45), (5.6, 0.62, 0.62), beam_color, MATTE, 0.08)
    for i in range(9):
        g += box((-2.0 + i * 0.5, 4.0, 0.12), (0.5, 0.34, 0.05), accent if i % 2 else WHITE)
    # «череп» над воротами
    g += ellipsoid((0, 4.75, 0.35), (0.48, 0.44, 0.36), 10, 6, BONE, MATTE)
    g += box((0, 4.34, 0.30), (0.44, 0.26, 0.3), BONE, MATTE, 0.08)
    for s in (-1, 1):
        g += ellipsoid((s * 0.18, 4.74, 0.02), (0.12, 0.13, 0.07), 6, 4, (0.08, 0.05, 0.04), MATTE)
        g += tube([(s * 0.36, 4.9, 0.4), (s * 0.95, 5.05, 0.35), (s * 1.2, 5.55, 0.3)], [0.14, 0.09, 0.02], 6, BONE)
    # тёмный тоннель за решёткой
    dark = (0.07, 0.05, 0.05)
    g += quad((2.2, 0, 2.2), (-2.2, 0, 2.2), (-2.2, 3.75, 2.2), (2.2, 3.75, 2.2), dark)
    g += quad((-2.1, 0, 2.2), (-2.1, 0, 0.8), (-2.1, 3.75, 0.8), (-2.1, 3.75, 2.2), shade(dark, 1.8))
    g += quad((2.1, 0, 0.8), (2.1, 0, 2.2), (2.1, 3.75, 2.2), (2.1, 3.75, 0.8), shade(dark, 1.8))
    g += quad((-2.1, 3.72, 0.8), (2.1, 3.72, 0.8), (2.1, 3.72, 2.2), (-2.1, 3.72, 2.2), dark)
    return g


def gate_bars(color=RUST_D, tip=STEEL_L):
    """Решётка 4 x 3.6 м в плоскости XY, низ на y=0, центр в нуле."""
    g = Geo()
    for i in range(9):
        x = -1.88 + i * 0.47
        g += box((x, 1.83, 0), (0.11, 3.34, 0.11), color, METAL, 0.02)
        g += cone((x, 0.18, 0), (x, -0.02, 0), 0.075, 4, tip, METAL)
    for y in (0.55, 1.75, 2.95, 3.55):
        g += box((0, y, 0), (4.0, 0.15, 0.15), color, METAL, 0.03)
        for i in range(0, 9, 2):
            g += cone((-1.88 + i * 0.47, y, -0.07), (-1.88 + i * 0.47, y, -0.16), 0.05, 4, tip, METAL)
    return g


def sky_dome():
    """Купол: важны только направления (шейдер gl_sky)."""
    return ellipsoid((0, 0, 0), (60, 60, 60), 16, 8, WHITE, MATTE, lat0=-20, lat1=90)


# --------------------------------------------------------------------------
# Сборка и экспорт
# --------------------------------------------------------------------------

def ao_of(g, occluders=(), dist=0.9, strength=0.65, ground=0.0):
    return bake_ao(g, occluders, dist, strength, ground)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(name, parts, material, uv=None):
    """parts = [(имя меша, geo, ao|None)] -> assets/models/arena/<name>.glb"""
    clear_scene()
    mat = vc_material(material)
    objs = []
    for mesh, g, ao in parts:
        g, ao = quantize(g.copy(), ao)
        ob = make_object(mesh, g, ao, None, mat, sharp=50.0)
        if uv and mesh in uv:
            layer = ob.data.uv_layers.new(name="UVMap")
            flat = []
            for poly in ob.data.polygons:
                for li in poly.loop_indices:
                    flat += [uv[mesh][ob.data.loops[li].vertex_index], 0.0]
            layer.data.foreach_set("uv", flat)
        objs.append(ob)
    out = path("assets", "models", "arena", name + ".glb")
    export_glb(out, objs, texcoords=bool(uv))
    stats = glb_stats(out)
    tris = sum(s[0] for s in stats.values())
    print("[arena] %-22s %6d tris %d meshes %d KB" % (name, tris, len(stats), os.path.getsize(out) // 1024))
    return tris


MATERIALS = {
    "M_world": "/assets/materials/gl_world.material",
    "M_cover": "/assets/materials/gl_cover.material",
    "M_crowd": "/assets/materials/gl_crowd.material",
    "M_sky": "/assets/materials/gl_sky.material",
}


def write_model(name, material):
    rel = "assets/models/arena/" + name
    write(rel + ".model", model_text("/" + rel + ".glb", {material: MATERIALS[material]}, name))


def write_go(name, comps):
    write("assets/models/arena/%s.go" % name,
          go_text([(cid, "/assets/models/arena/%s.model" % m) for cid, m in comps]))


def finish_arena(aid, world_parts, cover, people):
    """world_parts = [(mesh, geo, ao)], cover = geo, people = [(geo, фаза)]."""
    export(aid, world_parts, "M_world")
    write_model(aid, "M_world")

    export(aid + "_cover", [("cover", cover, ao_of(cover, (), 0.7, 0.7))], "M_cover")
    write_model(aid + "_cover", "M_cover")

    g, ph = Geo(), []
    for one, phase in people:
        g += one
        ph += [phase] * len(one.v)
    # мягкая тень снизу вместо трассировки: зрителей много и они прыгают
    base = {}
    start = 0
    for one, _ in people:
        low = min(v.y for v in one.v)
        for i, v in enumerate(one.v):
            base[start + i] = 0.55 + 0.45 * clamp((v.y - low) / 0.75)
        start += len(one.v)
    export(aid + "_crowd", [("crowd", g, [base[i] for i in range(len(g.v))])], "M_crowd", uv={"crowd": ph})
    write_model(aid + "_crowd", "M_crowd")

    write_go(aid, [("model", aid), ("cover", aid + "_cover"), ("crowd", aid + "_crowd"), ("sky", "sky")])


def write_sky():
    export("sky", [("sky", sky_dome(), None)], "M_sky")
    write_model("sky", "M_sky")


# --------------------------------------------------------------------------
# scrap_pit
# --------------------------------------------------------------------------

SCRAP_OBSTACLES = [(7.0, 3.5, 0.95, 1.3, "tires"), (-6.5, 5.0, 1.0, 1.4, "car"),
                   (6.0, -6.0, 1.0, 1.4, "barrels"), (-7.5, -4.0, 0.95, 1.2, "block")]
SCRAP_SPIKES = (45, 135, 225, 315)


def barrel(rng, color):
    g = lathe([(0.0, 0.0), (0.30, 0.0), (0.33, 0.05), (0.31, 0.09), (0.34, 0.45), (0.31, 0.82), (0.33, 0.86),
               (0.30, 0.92), (0.0, 0.90)], 10, color, MATTE)
    g.paint(IRON, METAL, lambda p: p.y < 0.09 or 0.81 < p.y < 0.88)
    g.paint(shade(color, 0.7), MATTE, lambda p: 0.36 < p.y < 0.56 and rng.random() < 0.5)
    return g


def cover_piece(rng, kind):
    g = Geo()
    if kind == "tires":
        g += tire_stack(rng, 4, 0.62, 12).move(-0.28, 0, 0.1)
        g += tire_stack(rng, 3, 0.50, 10).move(0.48, 0, -0.25)
        g += tire(0.0, 0.45, 0.26, 10).rot(rx=70).move(0.25, 0.4, 0.66)
    elif kind == "car":
        c = car(rng, TEAL, False, 2.0).move(0, 0, -0.55)
        c += wheel(-0.6, 0.3, -0.5) + wheel(0.6, 0.3, -0.5)
        g += c
        g += box((0.55, 1.05, 0.1), (0.5, 0.45, 0.4), IRON, METAL, 0.1).rot(rz=18, pivot=(0.55, 1.05, 0.1))
    elif kind == "barrels":
        g += barrel(rng, BRICK).move(-0.34, 0, -0.18)
        g += barrel(rng, MUSTARD).move(0.34, 0, -0.22)
        g += barrel(rng, TEAL).move(0.02, 0, 0.38)
        g += barrel(rng, RUST).scale(0.95).rot(rz=90, pivot=(0, 0.34, 0)).rot(ry=24).move(0.0, 0.93, -0.05)
    else:
        g += rbox((0, 0.42, 0), (1.55, 0.86, 1.05), 0.14, CONCRETE, MATTE, taper=0.86)
        g += rbox((0.18, 1.02, 0.05), (0.85, 0.42, 0.8), 0.12, shade(CONCRETE, 1.1), MATTE, taper=0.9).rot(
            ry=18, rz=-8, pivot=(0.18, 1.0, 0))
        for x in (-0.55, -0.3, 0.0):
            g += tube([(x, 0.8, 0.1), (x - 0.06, 1.25, 0.18), (x - 0.22, 1.38, 0.2)], 0.028, 4, RUST_D, METAL)
        g += box((0, 0.52, -0.535), (1.2, 0.2, 0.03), MUSTARD)
    return g


def scrap_floor_color(p, c):
    r = math.hypot(p.x, p.z)
    if 4.6 < r < 5.6:
        c = mix(c, (0.93, 0.84, 0.64), 0.45)
    if r < 3.0:
        c = mix(c, SAND_D, 0.25 * (1 - r / 3))
    for x, z, rr, col in ((3.2, -2.4, 1.5, (0.45, 0.14, 0.08)), (-2.0, 7.5, 1.9, (0.30, 0.22, 0.16)),
                          (-9.0, 1.0, 1.6, (0.45, 0.14, 0.08)), (8.5, -1.5, 2.2, (0.42, 0.30, 0.18)),
                          (1.0, 11.0, 1.3, (0.45, 0.14, 0.08))):
        d = math.hypot(p.x - x, p.z - z) * (1 + 0.35 * noise2(p.x * 3, p.z * 3, rr))
        if d < rr:
            c = mix(c, col, 0.55 * (1 - d / rr) + 0.15)
    return c


def scrap_pit():
    rng = random.Random(11)
    R = 15.0
    wall_r = 15.2

    floor = floor_disc(19.0, R, SAND, SAND_D, scrap_floor_color, seg=48, step=1.2)
    floor += scatter_debris(rng, R - 0.6, 60, (SAND_D, CONCRETE, BONE))

    walls = Geo()
    # свободные дуги между воротами и секторами шипов
    taken = [(-8.6, 8.6), (171.4, 188.6)] + [(a - 14, a + 14) for a in SCRAP_SPIKES]
    taken.sort()
    free = []
    cur = 8.6
    for a0, a1 in [t for t in taken if t[0] > 0] + [(351.4, 368.6)]:
        if a0 - cur > 1:
            free.append((cur, a0))
        cur = max(cur, a1)
    kinds = [car_stack, panel_wall, tire_wall, car_stack, container, panel_wall]
    k = 0
    for a0, a1 in free:
        arc = math.radians(a1 - a0) * wall_r
        n = max(1, round(arc / 2.7))
        for i in range(n):
            a = a0 + (a1 - a0) * (i + 0.5) / n
            width = arc / n
            fn = kinds[k % len(kinds)]
            k += 1
            m = fn(rng) if fn is car_stack else fn(rng, width + 0.04)
            if fn is car_stack:
                m.scale(width / 2.45, 1, 1)
            walls += place(m, a, wall_r + rng.uniform(0.0, 0.08))
    for a in SCRAP_SPIKES:
        sub = 3
        for i in range(sub):
            aa = a - 14 + 28 * (i + 0.5) / sub
            walls += place(spikes_module(rng, math.radians(28 / sub) * wall_r + 0.05), aa, wall_r)
    for a in (0, 180):
        walls += place(gate_frame(RUST, IRON), a, wall_r)
    # сплошной задник, чтобы в щели не было видно пустоты
    back = []
    for y in (0.0, 2.05):
        back.append(ring(0, y, 0, 16.55, 16.55, 72))
    backing = loft(back, (0.16, 0.10, 0.08), MATTE, flip=True)
    backing.f = [f for f in backing.f
                 if min(abs((math.degrees(math.atan2(backing.fc(f[0]).x, backing.fc(f[0]).z)) - g + 180) % 360 - 180)
                        for g in (0, 180)) > 9]
    walls += backing

    st, seats = stands(16.7, 3, 56, (0.58, 0.47, 0.36), (0.36, 0.24, 0.17))

    decor = Geo()
    top_r = seats[-1][0] + 1.3
    top_y = seats[-1][1] + 0.3
    for i in range(12):
        a = 15 + i * 30
        code = CLOTH if i % 2 else ACCENT
        decor += place(pole_banner(3.6, code, WHITE), a, top_r, top_y - 0.2)
    for a in (-13.5, 13.5, 166.5, 193.5):
        decor += place(pole_banner(5.2, CLOTH, WHITE), a, wall_r + 0.9)
        decor += place(torch(), a + (4.0 if a in (13.5, 193.5) else -4.0), wall_r - 0.02, 2.75)
    for a, col in ((62, MUSTARD), (298, BRICK)):
        decor += place(crane(rng, col), a, 23.5)
    for i in range(14):
        a = i * 360 / 14 + rng.uniform(-6, 6)
        if 45 < a < 80 or 280 < a < 315:
            continue
        x = place(junk_mound(rng, rng.uniform(2.2, 3.6), rng.uniform(4.5, 7.5),
                             rng.choice(((0.45, 0.28, 0.18), (0.38, 0.30, 0.26), (0.55, 0.34, 0.18)))),
                  a, rng.uniform(24.5, 27.0))
        decor += x

    far = Geo()
    for i in range(16):
        a = i * 22.5 + rng.uniform(-6, 6)
        r = rng.uniform(40, 55)
        col = mix(HAZE, (0.45, 0.30, 0.26), rng.random())
        kind = i % 4
        if kind == 0:
            m = lathe([(1.5, 0), (1.1, rng.uniform(12, 17)), (1.35, rng.uniform(17.3, 18))], 7, col)
        elif kind == 1:
            m = lattice(rng.uniform(10, 14), 1.6, col, 3)
            for j in range(3):
                m += box((0, 13, -0.2), (0.6, 5.0, 0.1), col).rot(rz=j * 120 + 20, pivot=(0, 13, -0.2)).move(0, 0, 0)
        else:
            m = junk_mound(rng, rng.uniform(6, 9), rng.uniform(5, 10), col, 8)
        far += place(m, a, r)

    cover = Geo()
    for x, z, r, h, kind in SCRAP_OBSTACLES:
        cover += cover_piece(rng, kind).rot(ry=rng.uniform(0, 360)).move(x, 0, z)

    floor_occ = [walls, cover]
    parts = [("floor", floor, ao_of(floor, floor_occ, 1.3, 0.75, None)),
             ("walls", walls, ao_of(walls, (), 0.9, 0.7)),
             ("stands", st, ao_of(st, (), 1.1, 0.6)),
             ("decor", decor + far, ao_of(decor + far, (), 0.8, 0.45, None))]
    export("gate_bars", [("gate_bars", gate_bars(), None)], "M_world")
    write_model("gate_bars", "M_world")
    write_go("gate_bars", [("model", "gate_bars")])
    finish_arena("scrap_pit", parts, cover, crowd(rng, seats, 1.85))
    return {"radius": 15, "obstacles": [{"x": x, "z": z, "r": r, "h": h} for x, z, r, h, _ in SCRAP_OBSTACLES],
            "spikes": [{"a": a, "w": 28} for a in SCRAP_SPIKES], "pits": [], "vents": []}


def torch(color=(1.0, 0.55, 0.12)):
    g = beam((0, -0.5, 0.05), (0, 0.0, -0.12), 0.05, IRON)
    g += lathe([(0.08, 0.0), (0.18, 0.18), (0.14, 0.2)], 8, IRON, METAL).move(0, 0, -0.14)
    g += lathe([(0.13, 0.16), (0.17, 0.3), (0.09, 0.45), (0.0, 0.68)], 6, color, GLOW).move(0, 0, -0.14)
    g += lathe([(0.07, 0.2), (0.09, 0.3), (0.0, 0.48)], 5, (1.0, 0.88, 0.35), GLOW).move(0, 0, -0.2)
    return g


# --------------------------------------------------------------------------
# dune_colosseum
# --------------------------------------------------------------------------

HULL = (0.74, 0.40, 0.20)
HULL_D = (0.54, 0.26, 0.16)
DUNE = (0.80, 0.57, 0.36)
DUNE_D = (0.62, 0.40, 0.25)
DUNE_OBSTACLES = [(9.0, 5.0, 1.0, 1.4, "pipe"), (-9.0, 5.0, 1.0, 1.4, "engine"), (9.0, -5.0, 1.0, 1.4, "engine"),
                  (-9.0, -5.0, 1.0, 1.4, "pipe")]


def hull_plate(rng, width):
    """Кусок борта танкера: листы внахлёст с заклёпками и ватерлинией."""
    h = rng.uniform(2.7, 3.2)
    col = shade(HULL, rng.uniform(0.82, 1.15))
    g = box((0, h / 2, 0.35), (width + 0.06, h, 0.5), col)
    g += box((0, 0.45, 0.06), (width + 0.08, 0.9, 0.08), HULL_D)
    g += box((0, 0.98, 0.04), (width + 0.08, 0.16, 0.08), BONE)
    g += box((0, h, 0.30), (width + 0.1, 0.18, 0.66), IRON, METAL)
    g += box((-width / 2, h / 2, 0.05), (0.2, h, 0.1), shade(col, 0.75))
    for y in (1.35, 1.95, h - 0.3):
        g += cone((-width / 2, y, 0.02), (-width / 2, y, -0.06), 0.06, 4, STEEL, METAL)
    if rng.random() < 0.45:
        y = rng.uniform(1.6, 2.1)
        g += torus((0, 0, 0), 0.3, 0.07, 10, 4, STEEL, METAL).rot(rx=90).move(0, y, 0.06)
        g += lathe([(0.27, 0.0), (0.0, 0.01)], 10, (0.08, 0.05, 0.05), MATTE).rot(rx=-90).move(0, y, 0.085)
    elif rng.random() < 0.5:
        x = rng.uniform(-0.5, 0.5)
        g += box((x, rng.uniform(1.4, 2.2), 0.08), (rng.uniform(0.6, 1.1), rng.uniform(0.5, 0.9), 0.06),
                 shade(HULL_D, rng.uniform(0.8, 1.3))).rot(rz=rng.uniform(-8, 8), pivot=(x, 1.8, 0))
    return g


def rib(color=HULL_D):
    """Шпангоут: выгнутая балка, уходящая вверх и нависающая над трибунами."""
    pts = [(0, 0.0, 0.7), (0, 3.0, 1.3), (0, 6.0, 5.6), (0, 8.8, 6.0), (0, 11.2, 4.6), (0, 12.6, 2.4)]
    return tube(pts, [0.42, 0.40, 0.36, 0.32, 0.26, 0.16], 6, color, MATTE, flat=0.55, up=(1, 0, 0))


def dune_hill(rng, w, h, col):
    g = ellipsoid((0, 0, 0), (w, h, w * 0.6), 10, 3, col, MATTE, lat0=0, lat1=90, vpower=1.4)
    g.f = [(idx, shade(c, 0.82) if g.fc(idx).x > w * 0.12 else c, k) for idx, c, k in g.f]
    return g


def pit_parts(rng, r, depth=3.0):
    """Яма в центре: стенки внутрь, дно, колья и полосатый бортик."""
    rings = [ring(0, y, 0, rr, rr, 32) for rr, y in ((r, 0.0), (r * 0.93, -0.6), (r * 0.9, -depth))]
    g = loft(rings, (0.40, 0.22, 0.12), MATTE)
    # лицевая сторона должна смотреть внутрь ямы
    i0 = g.f[0][0]
    n = (g.v[i0[1]] - g.v[i0[0]]).cross(g.v[i0[2]] - g.v[i0[0]])
    if n.dot(V(g.fc(i0).x, 0, g.fc(i0).z)) > 0:
        g.f = [(tuple(reversed(idx)), c, k) for idx, c, k in g.f]
    g.paint((0.16, 0.08, 0.06), MATTE, lambda p: p.y < -1.2)
    g += lathe([(r * 0.92, -depth), (0.0, -depth)], 32, (0.10, 0.05, 0.04), MATTE)
    for rad, cnt in ((0.45, 4), (1.15, 9), (1.9, 14)):
        for i in range(cnt):
            x, _, z = polar(i * 360 / cnt + rad * 40, rad + rng.uniform(-0.12, 0.12))
            tip = (x + rng.uniform(-0.12, 0.12), -depth + rng.uniform(1.3, 2.0), z + rng.uniform(-0.12, 0.12))
            g += cone((x, -depth, z), tip, 0.14, 5, shade(WOOD, rng.uniform(0.9, 1.3)), MATTE)
            g += cone((lerp(x, tip[0], 0.7), lerp(-depth, tip[1], 0.7), lerp(z, tip[2], 0.7)), tip, 0.05, 5,
                      STEEL_L, METAL)
    lip = lathe([(r + 0.42, 0.0), (r + 0.34, 0.07), (r + 0.03, 0.07), (r, 0.0)], 32, BONE, MATTE)
    lip.f = [(idx, BRICK if int((math.degrees(math.atan2(lip.fc(idx).x, lip.fc(idx).z)) + 360) / 22.5) % 2 else c, k)
             for idx, c, k in lip.f]
    g += lip
    return g


def dune_cover(rng, kind):
    g = Geo()
    if kind == "pipe":
        for x, y, z, col in ((-0.45, 0.48, 0.0, HULL), (0.5, 0.48, 0.1, TEAL), (0.02, 1.12, 0.05, HULL_D)):
            p = lathe([(0.34, -0.8), (0.48, -0.8), (0.48, -0.62), (0.44, -0.6), (0.44, 0.6), (0.48, 0.62), (0.48, 0.8),
                       (0.34, 0.8), (0.34, -0.8)], 12, col, MATTE)
            p.paint((0.08, 0.05, 0.04), MATTE, lambda q: math.hypot(q.x, q.z) < 0.36)
            g += p.rot(rx=90).rot(ry=rng.uniform(-10, 10)).move(x, y, z)
    else:
        g += rbox((0, 0.55, 0), (1.6, 1.1, 1.0), 0.18, IRON, METAL)
        for i in range(3):
            g += lathe([(0.2, 0.0), (0.2, 0.42), (0.24, 0.44), (0.24, 0.52), (0.0, 0.54)], 9, STEEL, METAL).move(
                -0.5 + i * 0.5, 1.08, 0)
        g += torus((0, 0, 0), 0.42, 0.08, 12, 4, HULL, MATTE).rot(rx=90).move(0, 0.62, -0.56)
        for a in range(3):
            g += box((0, 0.62, -0.56), (0.8, 0.09, 0.07), HULL).rot(rz=a * 60, pivot=(0, 0.62, -0.56))
        g += tube([(-0.7, 0.9, 0.4), (-0.9, 1.35, 0.3), (-0.4, 1.55, 0.2), (0.2, 1.3, 0.35)], 0.09, 6, TEAL, MATTE)
    return g


def dune_floor_color(p, c):
    r = math.hypot(p.x, p.z)
    c = shade(c, 1.0 + 0.07 * math.sin(r * 2.1 + noise2(p.x, p.z, 9.0) * 3.0))
    if r < 4.6:
        c = mix(c, (0.45, 0.20, 0.10), 0.45 * clamp((4.6 - r) / 2.0))
    for x, z, rr, col in ((7.0, -8.0, 2.0, (0.50, 0.14, 0.08)), (-6.0, 9.0, 2.4, (0.36, 0.20, 0.14)),
                          (12.0, 1.0, 1.8, (0.50, 0.14, 0.08))):
        d = math.hypot(p.x - x, p.z - z) * (1 + 0.35 * noise2(p.x * 3, p.z * 3, rr))
        if d < rr:
            c = mix(c, col, 0.5 * (1 - d / rr) + 0.12)
    return c


def around_gates(step, gap=9.0, off=0.0):
    """Углы модулей стены вне ворот."""
    out = []
    for a0, a1 in ((gap, 180 - gap), (180 + gap, 360 - gap)):
        n = max(1, round((a1 - a0) / step))
        for i in range(n):
            out.append((a0 + (a1 - a0) * (i + 0.5) / n, (a1 - a0) / n))
    return out


def dune_colosseum():
    rng = random.Random(23)
    R = 17.0
    wall_r = 17.2

    floor = floor_disc(21.0, R, DUNE, DUNE_D, dune_floor_color, seg=48, step=1.3, seed=5.0, hole=2.62)
    floor += scatter_debris(rng, R - 0.6, 55, (DUNE_D, BONE, HULL))
    pit = pit_parts(rng, 2.6)

    walls = Geo()
    for a, span in around_gates(9.5, 8.0):
        walls += place(hull_plate(rng, math.radians(span) * wall_r), a, wall_r)
    for a in (0, 180):
        walls += place(gate_frame(HULL_D, IRON, MUSTARD), a, wall_r)
    st, seats = stands(18.4, 3, 56, (0.60, 0.34, 0.20), (0.34, 0.16, 0.10))

    decor = Geo()
    for i in range(16):
        a = 11.25 + i * 22.5
        decor += place(rib(), a, wall_r)
    for a in (-12, 12, 168, 192):
        decor += place(pole_banner(5.4, CLOTH, WHITE), a, wall_r + 0.95)
        decor += place(torch(), a + (3.5 if a in (12, 192) else -3.5), wall_r - 0.02, 2.9)
    # труба и надстройка танкера
    funnel = lathe([(2.6, 0.0), (2.2, 11.0), (2.45, 11.2), (2.45, 12.0), (1.9, 12.0)], 12, BRICK, MATTE)
    funnel.paint(BONE, MATTE, lambda p: 7.0 < p.y < 9.0)
    funnel.paint(IRON, METAL, lambda p: p.y > 10.9)
    decor += place(funnel, 64, 30)
    house = box((0, 4.0, 0), (10, 8, 4), HULL_D)
    house += box((0, 8.6, 0), (7, 1.4, 3.4), BONE)
    for i in range(7):
        house += box((-3.9 + i * 1.3, 6.4, -2.03), (0.7, 0.9, 0.08), (1.0, 0.70, 0.30), GLOW)
    decor += place(house, 298, 30)
    for i in range(18):
        a = i * 20 + rng.uniform(-7, 7)
        col = mix(DUNE, (0.72, 0.34, 0.30), rng.random())
        decor += place(dune_hill(rng, rng.uniform(11, 17), rng.uniform(4.5, 9.5), col), a, rng.uniform(34, 50))

    cover = Geo()
    for x, z, r, h, kind in DUNE_OBSTACLES:
        cover += dune_cover(rng, kind).rot(ry=rng.uniform(-40, 40)).move(x, 0, z)

    floor_all = floor + pit
    parts = [("floor", floor_all, ao_of(floor_all, [walls, cover], 1.3, 0.72, None)),
             ("walls", walls, ao_of(walls, (), 0.9, 0.65)),
             ("stands", st, ao_of(st, (), 1.1, 0.6)),
             ("decor", decor, ao_of(decor, (), 0.8, 0.4, None))]
    finish_arena("dune_colosseum", parts, cover, crowd(rng, seats, 2.1))
    return {"radius": 17, "obstacles": [{"x": x, "z": z, "r": r, "h": h} for x, z, r, h, _ in DUNE_OBSTACLES],
            "spikes": [], "pits": [{"x": 0, "z": 0, "r": 2.6}], "vents": []}


# --------------------------------------------------------------------------
# grand_reactor
# --------------------------------------------------------------------------

PLATE = (0.44, 0.45, 0.47)
PLATE_D = (0.32, 0.33, 0.36)
CORE = (0.30, 1.0, 0.55)
EMBER = (1.0, 0.45, 0.08)
REACTOR_OBSTACLES = [(8.5, 8.5, 1.0, 3.0), (-8.5, 8.5, 1.0, 3.0), (8.5, -8.5, 1.0, 3.0), (-8.5, -8.5, 1.0, 3.0),
                     (13.6, 4.4, 1.0, 3.0)]
VENTS = [(0.0, 9.0), (9.0, 0.0), (0.0, -9.0), (-9.0, 0.0)]


def reactor_floor_color(p, c):
    r = math.hypot(p.x, p.z)
    cell = (math.floor(p.x / 2.6) + math.floor(p.z / 2.6)) % 2
    c = shade(c, 1.0 if cell else 0.9)
    if 4.8 < r < 5.5:
        c = mix(c, (0.20, 0.55, 0.42), 0.55)
    for x, z in VENTS:
        d = math.hypot(p.x - x, p.z - z)
        if d < 3.4:
            c = mix(c, (0.55, 0.30, 0.14), 0.6 * (1 - d / 3.4))
    return c


def vent(r=1.5):
    """Решётка над пламенем; сам огонь — частицы в игре."""
    g = lathe([(r * 0.93, 0.008), (0.0, 0.008)], 24, (0.55, 0.14, 0.03), GLOW)
    g += lathe([(r * 0.55, 0.012), (0.0, 0.012)], 16, EMBER, GLOW)
    for i in range(-3, 4):
        x = i * r / 3.6
        length = 2 * math.sqrt(max(r * r - x * x, 0.04))
        g += box((x, 0.022, 0), (0.13, 0.03, length), IRON, METAL)
    g += box((0, 0.026, 0), (2 * r, 0.03, 0.14), IRON, METAL)
    rim = lathe([(r + 0.45, 0.0), (r + 0.36, 0.06), (r + 0.02, 0.06), (r - 0.05, 0.0)], 24, MUSTARD, MATTE)
    rim.f = [(idx, IRON if int((math.degrees(math.atan2(rim.fc(idx).x, rim.fc(idx).z)) + 360) / 15) % 2 else c, k)
             for idx, c, k in rim.f]
    g += rim
    return g


def coil_pillar(rng):
    g = lathe([(1.0, 0.0), (0.98, 0.35), (0.72, 0.5)], 10, PLATE_D, MATTE)
    g += lathe([(0.48, 0.5), (0.48, 2.5)], 10, CORE, GLOW)
    for y in (0.75, 1.15, 1.55, 1.95, 2.35):
        g += torus((0, y, 0), 0.60, 0.11, 12, 4, (0.72, 0.42, 0.20), METAL)
    for i in range(4):
        x, _, z = polar(45 + i * 90, 0.74)
        g += tube([(x, 0.4, z), (x, 2.7, z)], 0.07, 5, IRON, METAL)
    g += lathe([(0.55, 2.5), (0.86, 2.68), (0.86, 2.9), (0.5, 3.05), (0.0, 3.08)], 10, PLATE_D, METAL, cap0=True)
    g += ellipsoid((0, 3.1, 0), (0.2, 0.2, 0.2), 8, 4, CORE, GLOW)
    return g


def hall_wall(rng, width, idx):
    h = 3.1
    col = shade((0.36, 0.40, 0.42), rng.uniform(0.85, 1.15))
    g = box((0, h / 2, 0.4), (width + 0.05, h, 0.6), col)
    g += box((0, 0.22, 0.06), (width + 0.06, 0.44, 0.12), IRON, METAL)
    g += box((-width / 2, h / 2, 0.06), (0.34, h + 0.25, 0.2), PLATE_D, METAL, 0.05)
    g += box((0, h + 0.06, 0.25), (width + 0.06, 0.16, 0.7), MUSTARD)
    if idx % 3 == 0:
        g += box((0, 1.75, 0.08), (width * 0.62, 1.25, 0.08), IRON, METAL)
        for i in range(4):
            g += box((0, 1.33 + i * 0.28, 0.035), (width * 0.54, 0.11, 0.05), CORE, GLOW)
    elif idx % 3 == 1:
        for y, c in ((1.1, (0.62, 0.36, 0.18)), (2.2, TEAL)):
            g += tube([(-width / 2, y, -0.04), (width / 2, y, -0.04)], 0.17, 8, c, METAL, caps=False)
            g += torus((0, 0, 0), 0.19, 0.05, 8, 4, IRON, METAL).rot(rz=90).move(0.3, y, -0.04)
    else:
        for i in range(5):
            g += box((-width * 0.3 + i * width * 0.15, 1.7, 0.08), (0.18, 2.0, 0.08), shade(col, 0.6))
        g += box((0, 2.75, 0.05), (0.7, 0.2, 0.08), (1.0, 0.72, 0.25), GLOW)
    return g


def big_core(rng):
    g = lathe([(3.4, 0.0), (3.4, 2.0), (2.7, 2.6)], 16, PLATE_D, MATTE)
    g += lathe([(2.1, 2.6), (2.5, 6.0), (2.1, 9.4)], 16, CORE, GLOW)
    for y in (3.6, 5.4, 7.2, 8.8):
        g += torus((0, y, 0), 2.6, 0.24, 16, 5, IRON, METAL)
    for i in range(6):
        x, _, z = polar(i * 60, 2.75)
        g += beam((x, 2.0, z), (x, 10.0, z), 0.16, IRON)
    g += lathe([(2.9, 9.4), (2.6, 10.6), (1.2, 11.6), (0.0, 11.8)], 16, PLATE_D, METAL, cap0=True)
    return g


def cooling_tower(col, h):
    g = lathe([(5.0, 0.0), (3.4, h * 0.55), (3.2, h * 0.75), (3.8, h)], 12, col, MATTE)
    g += lathe([(3.85, h - 0.2), (3.85, h + 0.1)], 12, (0.45, 0.9, 0.6), GLOW)
    return g


def grand_reactor():
    rng = random.Random(37)
    R = 19.0
    wall_r = 19.2

    floor = floor_disc(23.0, R, PLATE, PLATE_D, reactor_floor_color, seg=56, step=1.35, seed=6.0)
    # швы и решётки кладём после расчёта AO диска, иначе вокруг них тёмные пятна
    seams = Geo()
    for i in range(16):
        seams += box((0, 0.006, 11.8), (0.06, 0.008, 12.6), IRON, METAL).rot(ry=i * 22.5)
    for x, z in VENTS:
        seams += vent().move(x, 0, z)

    walls = Geo()
    for k, (a, span) in enumerate(around_gates(8.5, 7.0)):
        walls += place(hall_wall(rng, math.radians(span) * wall_r, k), a, wall_r)
    for a in (0, 180):
        walls += place(gate_frame(PLATE_D, IRON, MUSTARD), a, wall_r)
    st, seats = stands(20.4, 3, 64, (0.34, 0.37, 0.40), (0.18, 0.22, 0.25))

    decor = Geo()
    top_r = seats[-1][0] + 1.3
    for a in (0, 180):
        decor += place(big_core(rng), a, 33)
    for a in (58, 122, 238, 302):
        decor += place(big_core(rng).scale(0.6), a, 29)
    for i in range(10):
        a = 18 + i * 36
        mast = lattice(9.0, 0.45, IRON, 3)
        lamp = box((0, 9.2, -0.2), (1.5, 0.6, 0.35), IRON, METAL)
        for x in (-0.45, 0.0, 0.45):
            lamp += box((x, 9.2, -0.39), (0.34, 0.4, 0.05), (0.85, 1.0, 0.92), GLOW)
        decor += place(mast + lamp, a, top_r + 0.4)
    for a in (-11, 11, 169, 191):
        decor += place(pole_banner(5.4, CLOTH, WHITE), a, wall_r + 0.95)
        decor += place(torch(), a + (3.2 if a in (11, 191) else -3.2), wall_r - 0.02, 3.0)
    for i in range(12):
        a = i * 30 + rng.uniform(-6, 6)
        col = mix((0.10, 0.20, 0.20), (0.18, 0.22, 0.30), rng.random())
        if i % 3 == 0:
            decor += place(cooling_tower(col, rng.uniform(13, 18)), a, rng.uniform(42, 52))
        else:
            h = rng.uniform(7, 16)
            m = box((0, h / 2, 0), (rng.uniform(5, 9), h, 4), col)
            for _ in range(7):
                m += box((rng.uniform(-2.2, 2.2), rng.uniform(1.5, h - 1), -2.05), (0.45, 0.6, 0.05),
                         rng.choice(((1.0, 0.72, 0.30), CORE)), GLOW)
            decor += place(m, a, rng.uniform(38, 50))

    cover = Geo()
    for x, z, r, h in REACTOR_OBSTACLES:
        cover += coil_pillar(rng).move(x, 0, z)

    floor_ao = ao_of(floor, [walls, cover], 1.3, 0.72, None) + [1.0] * len(seams.v)
    parts = [("floor", floor + seams, floor_ao),
             ("walls", walls, ao_of(walls, (), 0.9, 0.65)),
             ("stands", st, ao_of(st, (), 1.1, 0.6)),
             ("decor", decor, ao_of(decor, (), 0.8, 0.4, None))]
    finish_arena("grand_reactor", parts, cover, crowd(rng, seats, 2.3, dim=0.85))
    return {"radius": 19, "obstacles": [{"x": x, "z": z, "r": r, "h": h} for x, z, r, h in REACTOR_OBSTACLES],
            "spikes": [], "pits": [], "vents": [{"x": x, "z": z, "r": 1.5} for x, z in VENTS]}


ARENAS = {"scrap_pit": scrap_pit, "dune_colosseum": dune_colosseum, "grand_reactor": grand_reactor}



def write_meta(meta):
    """Обновляет data/gen/arena_meta.lua, сохраняя строки других арен."""
    p = path("data", "gen", "arena_meta.lua")
    blocks = {}
    if os.path.exists(p):
        cur = None
        for line in open(p, encoding="utf-8").read().split("\n"):
            if line.startswith("\t") and not line.startswith("\t\t") and "= {" in line:
                cur = line.split("=")[0].strip()
                blocks[cur] = [line]
            elif cur and line.startswith("\t\t"):
                blocks[cur].append(line)
            else:
                cur = None
    for k, v in meta.items():
        blocks[k] = ["\t%s = %s," % (k, lua_value(v).replace("{  }", "{}"))]
    text = "-- Пишет tools/blender/gl_arena.py.\nreturn {\n"
    text += "".join("\n".join(b) + "\n" for b in blocks.values()) + "}\n"
    write("data/gen/arena_meta.lua", text)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    write_sky()
    meta = {}
    for aid in (args or ARENAS):
        meta[aid] = ARENAS[aid]()
    write_meta(meta)


if __name__ == "__main__":
    main()
