#!/usr/bin/env python3
"""Частицы боя: python tools/gen_fx.py → assets/fx/*.particlefx и assets/fx/fx.go.

Частицы — плоские картинки. Объект с эффектом поворачивают лицом к камере, поэтому «вверх» у эмиттера —
вверх по экрану, а направленные вспышки доворачивают вокруг оси взгляда (modules/view/fx.lua).
"""
import os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "fx")


def curve(key, pts, spread=0.0, tag="properties"):
    s = f"  {tag} {{\n    key: {key}\n"
    for i, (x, y) in enumerate(pts):
        a = pts[min(i + 1, len(pts) - 1)]
        b = pts[max(i - 1, 0)]
        dx, dy = a[0] - b[0], a[1] - b[1]
        if len(pts) == 1:
            dx, dy = 1.0, 0.0  # с нулевой касательной движок делит на ноль, и частиц не видно
        n = (dx * dx + dy * dy) ** 0.5 or 1.0
        s += f"    points {{\n      x: {x}\n      y: {y}\n      t_x: {dx / n:.4f}\n      t_y: {dy / n:.4f}\n    }}\n"
    if tag == "properties":
        s += f"    spread: {spread}\n"
    return s + "  }\n"


def emitter(id, img, n, life, speed, size, *, shape="CONE", dims=(20, 20, 0), loop=False, dur=0.06, rate=None, color=(1, 1, 1), color2=None,
            scale=((0, 1), (1, 0.2)), alpha=((0, 1), (0.6, 1), (1, 0)), grav=0.0, drag=0.0, spin=0.0, spread=0.35, stretch=False, add=False, delay=0.0, pos=(0, 0, 0), rot360=True, world=True, angle=None):
    c2 = color2 or color
    s = "emitters {\n"
    s += f'  id: "{id}"\n  mode: {"PLAY_MODE_LOOP" if loop else "PLAY_MODE_ONCE"}\n  duration: {dur}\n  space: {"EMISSION_SPACE_WORLD" if world else "EMISSION_SPACE_EMITTER"}\n'
    s += f"  position {{\n    x: {pos[0]}\n    y: {pos[1]}\n    z: {pos[2]}\n  }}\n  rotation {{\n    w: 1.0\n  }}\n"
    s += f'  tile_source: "/assets/fx/fx.atlas"\n  animation: "{img}"\n  material: "/builtins/materials/particlefx.material"\n'
    s += f"  blend_mode: {'BLEND_MODE_ADD' if add else 'BLEND_MODE_ALPHA'}\n"
    s += f"  particle_orientation: {'PARTICLE_ORIENTATION_MOVEMENT_DIRECTION' if stretch else 'PARTICLE_ORIENTATION_DEFAULT'}\n"
    s += f"  max_particle_count: {max(4, int(n * 1.6) if not loop else int((rate or n) * life * 1.7) + 2)}\n  type: EMITTER_TYPE_{shape}\n  start_delay: {delay}\n"
    s += curve("EMITTER_KEY_SPAWN_RATE", [(0, rate or n / dur)])
    s += curve("EMITTER_KEY_SIZE_X", [(0, dims[0])]) + curve("EMITTER_KEY_SIZE_Y", [(0, dims[1])]) + curve("EMITTER_KEY_SIZE_Z", [(0, dims[2])])
    s += curve("EMITTER_KEY_PARTICLE_LIFE_TIME", [(0, life)], life * spread)
    s += curve("EMITTER_KEY_PARTICLE_SPEED", [(0, speed)], speed * 0.45)
    s += curve("EMITTER_KEY_PARTICLE_SIZE", [(0, size)], size * 0.3)
    for k, v in zip(("RED", "GREEN", "BLUE"), color):
        s += curve(f"EMITTER_KEY_PARTICLE_{k}", [(0, 1.0)])
    s += curve("EMITTER_KEY_PARTICLE_ALPHA", [(0, 1.0)])
    s += curve("EMITTER_KEY_PARTICLE_ROTATION", [(0, 0.0)], 180.0 if rot360 and not stretch else 0.0)
    if spin:
        s += curve("EMITTER_KEY_PARTICLE_ANGULAR_VELOCITY", [(0, 0.0)], spin)
    s += curve("PARTICLE_KEY_SCALE", scale, tag="particle_properties")
    for k, a, b in zip(("RED", "GREEN", "BLUE"), color, c2):
        s += curve(f"PARTICLE_KEY_{k}", ((0, a), (1, b)), tag="particle_properties")
    s += curve("PARTICLE_KEY_ALPHA", alpha, tag="particle_properties")
    s += curve("PARTICLE_KEY_ROTATION", ((0, 0.0),), tag="particle_properties")
    if grav:
        s += f"  modifiers {{\n    type: MODIFIER_TYPE_ACCELERATION\n    position {{\n    }}\n    rotation {{\n      z: 1.0\n      w: 0.0\n    }}\n    properties {{\n      key: MODIFIER_KEY_MAGNITUDE\n      points {{\n        x: 0.0\n        y: {grav}\n        t_x: 1.0\n        t_y: 0.0\n      }}\n    }}\n  }}\n"
    if drag:
        s += f"  modifiers {{\n    type: MODIFIER_TYPE_DRAG\n    properties {{\n      key: MODIFIER_KEY_MAGNITUDE\n      points {{\n        x: 0.0\n        y: {drag}\n        t_x: 1.0\n        t_y: 0.0\n      }}\n    }}\n  }}\n"
    return s + "}\n"


E = emitter
WARM, HOT, SAND, WHITE = (1.0, 0.72, 0.25), (1.0, 0.42, 0.12), (0.86, 0.70, 0.48), (1, 1, 1)
STEEL, WOOD = (1.0, 0.86, 0.55), (0.62, 0.42, 0.24)
FX = {
    # попадание: вспышка, осколки по ходу удара, пыль
    "hit": [
        E("flash", "star", 1, 0.11, 0, 0.85, shape="SPHERE", dims=(0.01, 0, 0), color=(1, 0.95, 0.75), color2=WARM, scale=((0, 0.6), (0.4, 1.1), (1, 0.7)), spread=0),
        E("chips", "shard", 9, 0.42, 5.2, 0.12, dims=(0.25, 0.4, 0), color=(0.95, 0.30, 0.18), color2=(0.6, 0.12, 0.08), grav=13, spin=500),
        E("puff", "puff", 3, 0.42, 1.2, 0.42, dims=(0.2, 0.2, 0), color=SAND, alpha=((0, 0.55), (1, 0)), scale=((0, 0.6), (1, 1.3)), drag=2),
    ],
    "hit_big": [
        E("flash", "star", 1, 0.15, 0, 1.55, shape="SPHERE", dims=(0.01, 0, 0), color=(1, 0.97, 0.8), color2=HOT, scale=((0, 0.6), (0.35, 1.15), (1, 0.6)), spread=0),
        E("ring", "ring", 1, 0.24, 0, 1.7, shape="SPHERE", dims=(0.01, 0, 0), color=WARM, scale=((0, 0.3), (1, 1.2)), alpha=((0, 0.8), (1, 0)), spread=0),
        E("chips", "shard", 18, 0.6, 7.5, 0.16, dims=(0.35, 0.5, 0), color=(0.98, 0.34, 0.18), color2=(0.6, 0.12, 0.08), grav=14, spin=600),
        E("puff", "puff", 6, 0.55, 2.2, 0.62, dims=(0.3, 0.3, 0), color=SAND, alpha=((0, 0.6), (1, 0)), scale=((0, 0.6), (1, 1.5)), drag=2.5),
    ],
    "sparks": [
        E("flash", "star", 1, 0.09, 0, 0.6, shape="SPHERE", dims=(0.01, 0, 0), color=(1, 1, 0.9), color2=STEEL, scale=((0, 0.7), (1, 0.8)), spread=0),
        E("sparks", "streak", 14, 0.32, 7.5, 0.34, dims=(0.5, 0.35, 0), color=(1, 0.93, 0.6), color2=HOT, grav=12, stretch=True, add=True),
    ],
    "wood": [
        E("chips", "shard", 12, 0.5, 5.5, 0.13, dims=(0.4, 0.3, 0), color=WOOD, color2=(0.4, 0.26, 0.14), grav=13, spin=600),
        E("puff", "puff", 3, 0.4, 1.0, 0.4, dims=(0.2, 0.2, 0), color=SAND, alpha=((0, 0.5), (1, 0)), scale=((0, 0.6), (1, 1.3))),
    ],
    "parry": [
        E("flash", "star", 1, 0.16, 0, 1.5, shape="SPHERE", dims=(0.01, 0, 0), color=(1, 1, 1), color2=(0.6, 0.9, 1.0), scale=((0, 0.5), (0.3, 1.2), (1, 0.7)), spread=0),
        E("ring", "ring", 1, 0.32, 0, 2.3, shape="SPHERE", dims=(0.01, 0, 0), color=(0.75, 0.95, 1.0), scale=((0, 0.2), (1, 1.2)), alpha=((0, 0.95), (1, 0)), spread=0),
        E("sparks", "streak", 24, 0.42, 9.5, 0.42, shape="SPHERE", dims=(0.2, 0, 0), color=(1, 1, 0.85), color2=(0.4, 0.8, 1.0), grav=8, stretch=True, add=True),
    ],
    "dust": [
        E("puff", "puff", 7, 0.6, 1.9, 0.5, shape="SPHERE", dims=(0.5, 0, 0), color=SAND, alpha=((0, 0.6), (1, 0)), scale=((0, 0.5), (1, 1.5)), drag=3),
    ],
    "step": [
        E("puff", "puff", 2, 0.45, 0.7, 0.26, shape="SPHERE", dims=(0.15, 0, 0), color=SAND, alpha=((0, 0.42), (1, 0)), scale=((0, 0.5), (1, 1.4)), drag=2),
    ],
    "slam": [
        E("ring", "ring", 1, 0.3, 0, 2.6, shape="SPHERE", dims=(0.01, 0, 0), color=SAND, scale=((0, 0.2), (1, 1.2)), alpha=((0, 0.6), (1, 0)), spread=0),
        E("puff", "puff", 14, 0.8, 3.2, 0.7, shape="SPHERE", dims=(0.8, 0, 0), color=SAND, alpha=((0, 0.7), (1, 0)), scale=((0, 0.5), (1, 1.6)), drag=3),
        E("stones", "shard", 12, 0.7, 6, 0.12, dims=(0.9, 0.3, 0), color=(0.55, 0.43, 0.30), grav=14, spin=500),
    ],
    "break": [
        E("flash", "star", 1, 0.14, 0, 1.6, shape="SPHERE", dims=(0.01, 0, 0), color=WHITE, color2=WARM, scale=((0, 0.6), (0.4, 1.1), (1, 0.6)), spread=0),
        E("bits", "shard", 26, 0.85, 7.0, 0.26, shape="SPHERE", dims=(0.5, 0, 0), color=(0.75, 0.72, 0.70), color2=(0.45, 0.42, 0.40), grav=14, spin=700),
        E("sparks", "streak", 16, 0.4, 8, 0.36, shape="SPHERE", dims=(0.3, 0, 0), color=(1, 0.93, 0.6), color2=HOT, grav=10, stretch=True, add=True),
    ],
    "death": [
        E("puff", "puff", 12, 0.75, 2.4, 0.62, shape="SPHERE", dims=(0.6, 0, 0), color=SAND, alpha=((0, 0.7), (1, 0)), scale=((0, 0.5), (1, 1.5)), drag=2.5),
        E("bolts", "chip", 12, 0.9, 6.5, 0.12, dims=(0.5, 0.5, 0), color=(1, 0.78, 0.30), color2=(0.7, 0.45, 0.12), grav=14, spin=700),
    ],
    "gift": [
        E("confetti", "confetti", 40, 1.5, 6.5, 0.16, dims=(1.6, 1.2, 0), color=(1, 0.8, 0.25), color2=(1, 0.5, 0.2), grav=7, spin=600, dur=0.25, alpha=((0, 1), (0.8, 1), (1, 0)), scale=((0, 1), (1, 0.7))),
        E("confetti2", "confetti", 30, 1.5, 6.0, 0.16, dims=(1.6, 1.2, 0), color=(0.35, 0.8, 0.95), color2=(0.5, 0.9, 0.5), grav=7, spin=600, dur=0.25, alpha=((0, 1), (0.8, 1), (1, 0)), scale=((0, 1), (1, 0.7))),
    ],
    "heal": [
        E("plus", "chip", 14, 0.9, 1.6, 0.13, dims=(0.9, 0.6, 0), color=(0.55, 1, 0.35), color2=(0.2, 0.8, 0.3), dur=0.5, add=True),
    ],
    "level": [
        E("ring", "ring", 1, 0.5, 0, 3.2, shape="SPHERE", dims=(0.01, 0, 0), color=(1, 0.85, 0.3), scale=((0, 0.2), (1, 1.2)), alpha=((0, 0.9), (1, 0)), spread=0),
        E("up", "streak", 30, 0.8, 4.5, 0.35, shape="BOX", dims=(1.3, 1.0, 0), color=(1, 0.95, 0.6), color2=(1, 0.6, 0.1), dur=0.4, stretch=True, add=True),
    ],
    "burn": [
        E("fire", "flame", 9, 0.42, 1.7, 0.42, dims=(0.5, 0.4, 0), color=(1, 0.55, 0.10), color2=(0.85, 0.14, 0.05), dur=0.2, rot360=False, alpha=((0, 0.95), (0.6, 0.8), (1, 0))),
        E("core", "flame", 5, 0.32, 1.4, 0.24, dims=(0.35, 0.3, 0), color=(1, 0.92, 0.45), color2=(1, 0.55, 0.10), dur=0.2, rot360=False),
    ],
    # столб огня из решётки: красные языки, внутри жёлтые, снизу отсвет
    "vent": [
        E("glow", "soft", 0, 0.45, 0.6, 3.6, loop=True, dur=1, rate=7, dims=(0.6, 0.2, 0), color=(1, 0.42, 0.10), color2=(1, 0.25, 0.05), add=True, alpha=((0, 0), (0.4, 0.40), (1, 0))),
        E("fire", "flame", 0, 0.62, 4.2, 1.25, loop=True, dur=1, rate=44, dims=(2.3, 0.4, 0), color=(1, 0.50, 0.08), color2=(0.80, 0.12, 0.05), rot360=False, scale=((0, 0.6), (0.35, 1.1), (1, 0.25)), alpha=((0, 0.9), (0.6, 0.85), (1, 0))),
        E("core", "flame", 0, 0.42, 3.4, 0.75, loop=True, dur=1, rate=30, dims=(1.7, 0.3, 0), color=(1, 0.93, 0.50), color2=(1, 0.60, 0.12), rot360=False, scale=((0, 0.7), (0.3, 1.0), (1, 0.2))),
        E("sparks", "soft", 0, 0.9, 5.5, 0.12, loop=True, dur=1, rate=16, dims=(1.7, 0.4, 0), color=(1, 0.8, 0.3), color2=(1, 0.3, 0.05), add=True),
    ],
    "vent_warn": [
        E("smoke", "puff", 0, 0.8, 1.6, 0.5, loop=True, dur=1, rate=12, dims=(1.4, 0.2, 0), color=(0.9, 0.55, 0.3), color2=(0.4, 0.35, 0.32), alpha=((0, 0.0), (0.2, 0.5), (1, 0)), scale=((0, 0.5), (1, 1.6))),
    ],
}
os.makedirs(OUT, exist_ok=True)
for name, ems in FX.items():
    open(os.path.join(OUT, name + ".particlefx"), "w", newline="\n").write("".join(ems))
LOOPS = ("vent", "vent_warn")
open(os.path.join(OUT, "fx.go"), "w", newline="\n").write("".join(f'components {{\n  id: "{n}"\n  component: "/assets/fx/{n}.particlefx"\n}}\n' for n in FX if n not in LOOPS))
for n in LOOPS:
    open(os.path.join(OUT, n + ".go"), "w", newline="\n").write(f'components {{\n  id: "fx"\n  component: "/assets/fx/{n}.particlefx"\n}}\n')
print(len(FX), "эффектов")
