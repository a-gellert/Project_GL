"""Картинки предметов для магазина: assets/icons/items/<меш>.png, 160x160, прозрачный фон.

blender --background --factory-startup --python tools/blender/gl_icons.py -- [меш...]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
from mathutils import Vector

from gl_common import GLOW, METAL, PAINT, Geo, V, bake_ao, g2b, make_object, path
import gl_armor
import gl_body
import gl_weapons as W

# те же цвета по умолчанию, что в gl_fighter.material: 1 акцент, 2 ткань, 3 краска, 4 кожа, 5 волосы
TINTS = {1: (0.96, 0.55, 0.10), 2: (0.75, 0.12, 0.09), 3: (0.75, 0.12, 0.09), 4: (0.93, 0.74, 0.58),
         5: (0.36, 0.20, 0.10)}


def linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def material(name, rough, metal, glow=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if glow:
        nt.links.new(attr.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 1.0
    return m


def one_side(g, keep):
    out = Geo()
    out.v = g.v
    out.f = [f for f in g.f if keep(g.fc(f[0]))]
    used = sorted({i for f in out.f for i in f[0]})
    remap = {i: n for n, i in enumerate(used)}
    out.v = [g.v[i] for i in used]
    out.f = [(tuple(remap[i] for i in idx), c, k) for idx, c, k in out.f]
    return out


def catalog():
    """имя -> (geo, азимут, возвышение)."""
    out = {}
    for name, fn in gl_armor.ARMOR_PARTS.items():
        g = fn().copy()
        az, el = 32.0, 14.0
        if name.startswith("arm_"):
            # одна (правая) рука, опущенная по диагонали
            g = one_side(g, lambda p: p.x < 0).rot(rz=48)
            az, el = 18.0, 18.0
        elif name.startswith("back_"):
            az = 205.0
        out[name] = (g, az, el)
    for name, fn in gl_body.BODY_PARTS.items():
        if name.startswith(("face_", "hair_", "beard_")):
            out[name] = (gl_body.BODY_PARTS["head"]() + fn(), 24.0, 8.0)
    weapons = dict(W.ONE)
    weapons["w_claw_r"] = W._claw
    weapons["w_claw_l"] = lambda: W._claw().mirror_x()
    weapons["w_knife_r"] = W._knife
    weapons["w_knife_l"] = W._knife
    for name, fn in weapons.items():
        # чуть толще (тонкое в 160 px не читается), плоскостью к камере, по диагонали
        g = fn().scale(1.6, 1.6, 1.0).rot(rz=90).rot(ry=90).rot(rz=45)
        out[name] = (g, 12.0, 10.0)
    out["w_net"] = (W.net_bundle(), 25.0, 20.0)
    for name, fn in W.SHIELDS.items():
        out[name] = (fn(), 26.0, 10.0)
    return out


def render(name, g, az, el):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    g = g.copy()
    g.w = None
    ao = bake_ao(g, (), 0.12, 0.6)
    faces = []
    for idx, c, k in g.f:
        cols = c if isinstance(c, list) else [c] * len(idx)
        t = TINTS.get(k, (1.0, 1.0, 1.0))
        faces.append((idx, [linear(tuple(a * b for a, b in zip(x, t))) for x in cols], k))
    g.f = faces
    ob = make_object(name, g, ao, None, material("matte", 0.65, 0.0), sharp=55.0)
    me = ob.data
    me.materials.append(material("metal", 0.32, 0.65))
    me.materials.append(material("glow", 0.5, 0.0, True))
    for poly, (_, _, code) in zip(me.polygons, g.f):
        poly.material_index = 1 if code in (METAL, PAINT) else 2 if code == GLOW else 0

    scene = bpy.context.scene
    a, e = math.radians(az), math.radians(el)
    to_cam = g2b(V(math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
    rot = to_cam.to_track_quat("Z", "Y")
    right, up = rot @ Vector((1, 0, 0)), rot @ Vector((0, 1, 0))
    pts = [g2b(v) for v in g.v]
    xs, ys = [p.dot(right) for p in pts], [p.dot(up) for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    size = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.1
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = size
    cam_ob = bpy.data.objects.new("cam", cam)
    scene.collection.objects.link(cam_ob)
    cam_ob.rotation_euler = rot.to_euler()
    cam_ob.location = right * cx + up * cy + to_cam * 10
    scene.camera = cam_ob

    for direction, energy, color in (((-0.5, 0.75, 0.55), 3.4, (1.0, 0.94, 0.84)),
                                     ((0.8, 0.25, -0.5), 2.2, (1.0, 0.72, 0.45))):
        light = bpy.data.lights.new("sun", "SUN")
        light.energy, light.color = energy, color
        lo = bpy.data.objects.new("sun", light)
        lo.rotation_euler = g2b(Vector(direction)).to_track_quat("Z", "Y").to_euler()
        scene.collection.objects.link(lo)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.55, 0.62, 0.8, 1)
    bg.inputs["Strength"].default_value = 0.75
    scene.world = world

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 160
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = path("assets", "icons", "items", name + ".png")
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    items = catalog()
    for name in (args or sorted(items)):
        render(name, *items[name])
    print("[icons] %d" % len(args or items))


if __name__ == "__main__":
    main()
