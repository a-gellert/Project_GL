"""Снаряды и пятно под ногами: assets/models/fx/.

  blender --background --factory-startup --python tools/blender/gl_fx.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import bpy

import gl_weapons as W
from gl_common import (GLOW, MATTE, METAL, Geo, Matrix, V, bake_ao, cone, export_glb, loft, make_object, path, ring,
                       tube, vc_material)
from gl_gameobject import write_model


def bolt():
    g = tube([V(0, 0, -0.2), V(0, 0, 0.14)], 0.016, n=5, color=(0.72, 0.56, 0.34))
    g += cone(V(0, 0, 0.12), V(0, 0, 0.23), 0.038, 4, (0.85, 0.87, 0.9), METAL)
    for a in (0, 2.094, 4.189):
        g += tube([V(0, 0, -0.10), V(math.cos(a) * 0.045, math.sin(a) * 0.045, -0.18),
                   V(math.cos(a) * 0.04, math.sin(a) * 0.04, -0.21)], [0.006, 0.016, 0.004], n=3,
                  color=(0.85, 0.15, 0.1))
    return g


def javelin():
    g = W.javelin_geo(6)
    return g.move(0, 0, -0.14)


def net():
    g = Geo()
    rope = (0.80, 0.70, 0.48)
    R = 0.85

    def pt(x, y):
        d2 = (x * x + y * y) / (R * R)
        return V(x, y, -0.22 * d2)
    for i in range(-3, 4):
        u = i * R / 3.6
        half = math.sqrt(max(R * R - u * u, 0.0)) * 0.98
        g += tube([pt(u, -half + 2 * half * k / 5) for k in range(6)], 0.012, n=3, color=rope, caps=False)
        g += tube([pt(-half + 2 * half * k / 5, u) for k in range(6)], 0.012, n=3, color=(0.66, 0.56, 0.37), caps=False)
    g += tube([pt(R * math.cos(a * math.pi / 8), R * math.sin(a * math.pi / 8)) for a in range(17)], 0.02, n=4,
              color=rope, caps=False)
    for k in range(8):
        a = k * math.pi / 4
        g += W.ellipsoid(tuple(pt(R * math.cos(a), R * math.sin(a))), (0.045, 0.045, 0.045), 6, 3, (0.35, 0.35, 0.38),
                         METAL)
    return g


def blob():
    rings = [ring(0, 0.012, 0, r, r, 16) for r in (0.62, 0.36, 0.0)]
    g = loft(list(reversed(rings)), (1, 1, 1), MATTE, flip=False)
    # прозрачность пишется в красный канал
    g.f = [(idx, c, k) for idx, c, k in g.f]
    return g


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = vc_material("M_world")
    for name, fn in (("projectile_bolt", bolt), ("projectile_javelin", javelin), ("projectile_net", net)):
        g = fn()
        ob = make_object(name, g, ao=bake_ao(g, strength=0.4), mat=mat)
        export_glb(path("assets", "models", "fx", name + ".glb"), [ob])
        write_model("assets/models/fx/" + name, "/assets/models/fx/%s.glb" % name,
                    {"M_world": "/assets/materials/gl_world.material"})
        bpy.data.objects.remove(ob)
    g = blob()
    ob = make_object("blob_shadow", g, mat=vc_material("M_blob"))
    # радиальная прозрачность: 0 по краю, 1 в центре
    col = ob.data.color_attributes["Col"]
    for li, loop in enumerate(ob.data.loops):
        co = ob.data.vertices[loop.vertex_index].co
        d = math.hypot(co.x, co.y)
        a = 0.0 if d > 0.5 else (0.55 if d > 0.2 else 0.85)
        col.data[li].color = (a, a, a, 1.0)
    export_glb(path("assets", "models", "fx", "blob_shadow.glb"), [ob])
    write_model("assets/models/fx/blob_shadow", "/assets/models/fx/blob_shadow.glb",
                {"M_blob": "/assets/materials/gl_blob.material"})


main()
