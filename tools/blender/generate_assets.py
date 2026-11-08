# Project_GL — procedural low-poly asset kit (Blender 4.x/5.x)
# Run:
#   blender --background --factory-startup --python tools/blender/generate_assets.py
#
# Style: Synty POLYGON / faceted flat-shaded, no textures. Tinted assets carry
# no vertex colours and are recoloured by Defold via modules/palette.lua.
# Environment hero modules bake their palette into COLOR_0 and use palette_vc.

import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Matrix, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "generated")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

# Palette copied from modules/palette.lua (sRGB 0..1).
PALETTE = {
    "tan": (196, 140, 98), "pale": (222, 196, 170), "dark_soot": (92, 66, 52),
    "mutant_pale": (170, 190, 150), "mutant_green": (110, 150, 80),
    "rags": (140, 120, 92), "leather": (110, 72, 44), "leather_dark": (70, 48, 32),
    "cloth_red": (150, 52, 40), "cloth_blue": (60, 80, 110),
    "rust": (150, 78, 40), "rust_dark": (100, 52, 30), "steel": (150, 152, 156),
    "steel_dark": (88, 92, 98), "brass": (190, 150, 70), "tire": (40, 38, 38),
    "copper": (176, 100, 60), "wood": (128, 92, 56),
    "sand": (206, 170, 118), "sand_dark": (170, 132, 86), "concrete": (150, 144, 136),
    "wall": (118, 98, 82), "crowd": (80, 66, 60), "barrel": (70, 92, 70),
    "barrel_red": (140, 50, 36), "spark": (255, 210, 90), "fire": (255, 120, 30),
    "bone": (220, 210, 180), "gold": (230, 180, 60),
}

def col(name):
    c = PALETTE[name]
    return (c[0] / 255.0, c[1] / 255.0, c[2] / 255.0, 1.0)

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    return scene

MAT_TINT = None
MAT_VC = None

def make_materials():
    global MAT_TINT, MAT_VC
    MAT_TINT = bpy.data.materials.new("palette_tint")
    MAT_TINT.use_nodes = True
    bsdf = MAT_TINT.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
    bsdf.inputs["Roughness"].default_value = 0.9
    bsdf.inputs["Metallic"].default_value = 0.0

    MAT_VC = bpy.data.materials.new("palette_vertex")
    MAT_VC.use_nodes = True
    bsdf = MAT_VC.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
    bsdf.inputs["Roughness"].default_value = 0.9
    nodes = MAT_VC.node_tree.nodes
    links = MAT_VC.node_tree.links
    attr = nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])

def apply_color(obj, rgb):
    me = obj.data
    attr = me.color_attributes.get("Col")
    if attr is None:
        attr = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='CORNER')
    if len(rgb) == 3:
        rgb = (rgb[0], rgb[1], rgb[2], 1.0)
    for i in range(len(me.loops)):
        attr.data[i].color = rgb

def finish(obj, color_name=None, mat=None):
    obj.data.materials.clear()
    obj.data.materials.append(mat or MAT_TINT)
    for p in obj.data.polygons:
        p.use_smooth = False
    if color_name:
        apply_color(obj, col(color_name))
    return obj

def mesh_obj(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj

def bevel(obj, offset=0.01, segments=1):
    if offset <= 0:
        return obj
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=offset,
                    offset_type='OFFSET', segments=segments, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    bm.to_mesh(me)
    bm.free()
    return obj

def box(name, center, size, color=None, rot=(0, 0, 0), bev=0.008, taper=1.0):
    cx, cy, cz = center
    sx, sy, sz = size[0] / 2.0, size[1] / 2.0, size[2] / 2.0
    tx, ty = sx * taper, sy * taper
    v = [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
         (-tx, -ty, sz), (tx, -ty, sz), (tx, ty, sz), (-tx, ty, sz)]
    f = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2),
         (2, 6, 7, 3), (3, 7, 4, 0)]
    obj = mesh_obj(name, v, f)
    obj.location = center
    obj.rotation_euler = Euler(rot)
    if bev > 0:
        bevel(obj, bev)
    return finish(obj, color)

def cyl(name, center, radius, depth, sides=8, color=None, axis='Z', rot=(0, 0, 0), bev=0.0):
    if axis == 'Y':
        rot = (math.pi / 2, 0, 0)
    elif axis == 'X':
        rot = (0, math.pi / 2, 0)
    v, f = [], []
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a) * radius, math.sin(a) * radius, -depth / 2))
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a) * radius, math.sin(a) * radius, depth / 2))
    for i in range(sides):
        j = (i + 1) % sides
        f.append((i, j, sides + j, sides + i))
    f.append(tuple(range(sides - 1, -1, -1)))
    f.append(tuple(range(sides, sides * 2)))
    obj = mesh_obj(name, v, f)
    obj.location = center
    obj.rotation_euler = Euler(rot)
    if bev > 0:
        bevel(obj, bev, 1)
    return finish(obj, color)

def cone(name, center, r1, r2, depth, sides=8, color=None, rot=(0, 0, 0)):
    v, f = [], []
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a) * r1, math.sin(a) * r1, -depth / 2))
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a) * r2, math.sin(a) * r2, depth / 2))
    for i in range(sides):
        j = (i + 1) % sides
        f.append((i, j, sides + j, sides + i))
    f.append(tuple(range(sides - 1, -1, -1)))
    f.append(tuple(range(sides, sides * 2)))
    obj = mesh_obj(name, v, f)
    obj.location = center
    obj.rotation_euler = Euler(rot)
    return finish(obj, color)

def wedge(name, center, size, color=None, rot=(0, 0, 0)):
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    v = [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
         (-sx * 0.35, -sy, sz), (sx * 0.35, -sy, sz), (sx * 0.35, sy * 0.35, sz), (-sx * 0.35, sy * 0.35, sz)]
    f = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    obj = mesh_obj(name, v, f)
    obj.location = center
    obj.rotation_euler = Euler(rot)
    bevel(obj, 0.01)
    return finish(obj, color)

def disc(name, center, radius, thickness, sides=12, color=None):
    v = [(0, 0, thickness / 2)]
    f = []
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a) * radius, math.sin(a) * radius, thickness / 2))
    for i in range(1, sides + 1):
        f.append((0, i, (i % sides) + 1))
    base = len(v)
    v.append((0, 0, -thickness / 2))
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a) * radius, math.sin(a) * radius, -thickness / 2))
    for i in range(sides):
        f.append((base, base + 1 + (i + 1) % sides, base + 1 + i))
    for i in range(sides):
        a = 1 + i
        b = 1 + (i + 1) % sides
        f.append((a, b, base + 1 + (i + 1) % sides, base + 1 + i))
    obj = mesh_obj(name, v, f)
    obj.location = center
    return finish(obj, color)

def join(objs, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name + "_mesh"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj

# ---------------------------------------------------------------------------
# Character body kit (origin = pivot, dimensions in metres)
# ---------------------------------------------------------------------------

def build_body():
    objs = []
    # Faceted torso: broad shoulders, narrow waist, chest plate & straps.
    objs.append(box("torso_core", (0, 0, 0.02), (0.56, 0.30, 0.66), None, taper=0.72, bev=0.035))
    objs.append(box("chest_plate", (0, -0.145, 0.10), (0.42, 0.08, 0.34), None, rot=(0.12, 0, 0), bev=0.02))
    objs.append(box("back_plate", (0, 0.145, 0.06), (0.44, 0.07, 0.40), None, rot=(-0.08, 0, 0), bev=0.02))
    for s in (-1, 1):
        objs.append(box("strap", (s * 0.17, -0.175, 0.19), (0.09, 0.035, 0.38), None, rot=(0, 0, s * 0.18), bev=0.006))
    objs.append(box("collar", (0, -0.01, 0.36), (0.36, 0.28, 0.08), None, bev=0.02))
    obj = join(objs, "char_torso")
    return finish(obj)

def build_head():
    objs = []
    objs.append(box("skull", (0, 0, 0.02), (0.30, 0.28, 0.34), None, taper=0.86, bev=0.045))
    objs.append(box("jaw", (0, -0.10, -0.10), (0.26, 0.16, 0.16), None, bev=0.025))
    objs.append(box("brow", (0, -0.145, 0.08), (0.29, 0.06, 0.08), None, bev=0.01))
    for s in (-1, 1):
        objs.append(box("eye", (s * 0.075, -0.165, 0.055), (0.055, 0.035, 0.04), None, bev=0.005))
    obj = join(objs, "char_head")
    return finish(obj)

def build_leg():
    objs = []
    objs.append(box("thigh", (0, 0, -0.22), (0.20, 0.24, 0.42), None, taper=0.86, bev=0.02))
    objs.append(box("shin", (0, -0.015, -0.58), (0.16, 0.20, 0.34), None, taper=0.88, bev=0.02))
    objs.append(box("boot", (0, -0.04, -0.77), (0.20, 0.32, 0.16), None, bev=0.025))
    objs.append(box("knee", (0, -0.12, -0.40), (0.18, 0.08, 0.12), None, bev=0.015))
    obj = join(objs, "char_leg")
    return finish(obj)

def build_arm():
    objs = []
    objs.append(box("upper", (0, 0.12, 0), (0.14, 0.30, 0.15), None, bev=0.02))
    objs.append(box("fore", (0, 0.36, 0), (0.12, 0.26, 0.13), None, bev=0.02))
    objs.append(box("wrap", (0, 0.30, 0), (0.145, 0.11, 0.155), None, bev=0.01))
    objs.append(box("hand", (0, 0.52, 0), (0.13, 0.12, 0.13), None, bev=0.02))
    obj = join(objs, "char_arm")
    return finish(obj)

def build_belt():
    objs = []
    objs.append(box("belt", (0, 0, 0), (0.62, 0.36, 0.14), None, bev=0.015))
    objs.append(box("buckle", (0, -0.19, 0), (0.12, 0.035, 0.10), "brass", bev=0.008))
    objs.append(box("pouch", (0.24, -0.17, -0.02), (0.12, 0.09, 0.13), None, bev=0.012))
    obj = join(objs, "char_belt")
    return finish(obj)

def build_pad():
    objs = []
    objs.append(box("pad", (0, 0, 0), (0.27, 0.38, 0.15), None, taper=0.7, bev=0.025))
    for i in range(3):
        objs.append(cone("spike", (-0.06 + i * 0.06, 0.0, 0.10), 0.035, 0.0, 0.16, 5, None, (0, 0, 0)))
    obj = join(objs, "char_pad")
    return finish(obj)

def build_shadow():
    obj = disc("char_shadow", (0, 0, 0), 0.5, 0.02, 16)
    return finish(obj)

# ---------------------------------------------------------------------------
# Helmets / backs
# ---------------------------------------------------------------------------

def build_helmet_goggles():
    objs = []
    objs.append(box("cap", (0, 0, 0.03), (0.38, 0.36, 0.20), None, taper=0.82, bev=0.02))
    objs.append(box("band", (0, -0.02, -0.06), (0.40, 0.38, 0.08), None, bev=0.01))
    for s in (-1, 1):
        objs.append(cyl("goggle", (s * 0.10, -0.19, 0.02), 0.07, 0.07, 8, None, 'Y'))
    objs.append(box("strap", (0, 0.0, -0.01), (0.42, 0.40, 0.035), None, bev=0.005))
    return finish(join(objs, "helm_goggles"))

def build_helmet_centurion():
    objs = []
    objs.append(box("helm", (0, 0, 0.02), (0.40, 0.38, 0.26), None, taper=0.86, bev=0.025))
    objs.append(box("cheek_l", (-0.17, -0.06, -0.10), (0.08, 0.28, 0.22), None, rot=(0, 0, 0.1), bev=0.01))
    objs.append(box("cheek_r", (0.17, -0.06, -0.10), (0.08, 0.28, 0.22), None, rot=(0, 0, -0.1), bev=0.01))
    objs.append(box("crest", (0, 0.02, 0.22), (0.10, 0.46, 0.12), None, rot=(0.1, 0, 0), bev=0.01))
    for i in range(5):
        objs.append(cone("crest_tooth", (0, -0.18 + i * 0.09, 0.31), 0.04, 0.0, 0.12, 4, None, (0, 0, 0)))
    return finish(join(objs, "helm_centurion"))

def build_helmet_welding():
    objs = []
    objs.append(box("mask", (0, -0.03, 0.0), (0.42, 0.30, 0.38), None, taper=0.92, bev=0.03))
    objs.append(box("visor", (0, -0.19, 0.06), (0.28, 0.04, 0.09), None, bev=0.008))
    objs.append(box("grill", (0, -0.18, -0.10), (0.20, 0.035, 0.12), None, bev=0.005))
    for i in range(3):
        objs.append(box("grill_bar", (0, -0.205, -0.15 + i * 0.05), (0.21, 0.01, 0.015), None, bev=0.002))
    return finish(join(objs, "helm_welding"))

def build_helmet_bandana():
    objs = []
    objs.append(box("bandana", (0, 0, 0), (0.36, 0.34, 0.12), None, bev=0.02))
    objs.append(box("knot", (0, 0.18, 0), (0.10, 0.08, 0.10), None, bev=0.01))
    objs.append(box("tail", (0.10, 0.24, -0.03), (0.08, 0.14, 0.05), None, rot=(0.2, 0.2, 0.4), bev=0.005))
    return finish(join(objs, "helm_bandana"))

def build_back_quiver():
    objs = []
    objs.append(cyl("quiver", (0, 0, 0), 0.12, 0.62, 8))
    objs.append(cyl("rim", (0, 0, 0.29), 0.135, 0.06, 8))
    for i in range(4):
        a = i / 4 * math.pi * 2
        objs.append(cyl("dart", (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.42), 0.018, 0.36, 4))
    return finish(join(objs, "back_quiver"))

def build_back_pack():
    objs = []
    objs.append(box("pack", (0, 0, 0), (0.46, 0.24, 0.60), None, bev=0.025))
    objs.append(box("flap", (0, -0.10, 0.22), (0.48, 0.08, 0.18), None, bev=0.015))
    for i in range(3):
        objs.append(cyl("junk", (-0.15 + i * 0.15, 0.02, 0.36), 0.055, 0.30, 6, None, 'Z'))
    return finish(join(objs, "back_pack"))

# ---------------------------------------------------------------------------
# Weapons: grip at origin, blade along +Y (Defold -Z forward)
# ---------------------------------------------------------------------------

def build_weapon_pipe():
    objs = []
    objs.append(cyl("shaft", (0, 0.38, 0), 0.06, 0.78, 7, None, 'Y'))
    objs.append(cyl("elbow", (0, -0.02, 0), 0.065, 0.16, 7, None, 'Z'))
    objs.append(cyl("grip", (0, 0.02, 0), 0.075, 0.20, 7, None, 'Y'))
    return finish(join(objs, "weapon_pipe"))

def build_weapon_machete():
    objs = []
    objs.append(box("blade", (0, 0.42, 0.02), (0.045, 0.62, 0.16), None, taper=0.55, bev=0.008))
    objs.append(box("tip", (0, 0.78, 0.0), (0.04, 0.18, 0.10), None, taper=0.2, bev=0.006))
    objs.append(cyl("grip", (0, 0.02, 0), 0.045, 0.22, 6, None, 'Y'))
    objs.append(box("guard", (0, 0.13, 0), (0.14, 0.03, 0.05), None, bev=0.004))
    return finish(join(objs, "weapon_machete"))

def build_weapon_bat():
    objs = []
    objs.append(cyl("bat", (0, 0.36, 0), 0.055, 0.78, 7, None, 'Y'))
    objs.append(cyl("head", (0, 0.66, 0), 0.095, 0.36, 7, None, 'Y'))
    for i in range(6):
        a = i / 6 * math.pi * 2
        objs.append(cone("nail", (math.cos(a) * 0.10, 0.68 + (i % 3) * 0.08, math.sin(a) * 0.10),
                         0.018, 0.0, 0.14, 4, None, (0, 0, 0)))
    return finish(join(objs, "weapon_bat"))

def build_weapon_saw():
    objs = []
    objs.append(cyl("handle", (0, 0.04, 0), 0.045, 0.30, 6, None, 'Y'))
    objs.append(cyl("arm", (0, 0.36, 0), 0.035, 0.34, 6, None, 'Y'))
    # saw disc: thin cylinder + triangular teeth in the XZ plane
    objs.append(cyl("blade_disc", (0, 0.58, 0), 0.29, 0.05, 14, None, 'Y'))
    for i in range(14):
        a = i / 14 * math.pi * 2
        tooth = cone("tooth", (math.cos(a) * 0.33, 0.58, math.sin(a) * 0.33),
                     0.055, 0.0, 0.09, 4, None, (0, -a, 0))
        objs.append(tooth)
    objs.append(cyl("hub", (0, 0.58, 0), 0.07, 0.10, 8, None, 'Y'))
    return finish(join(objs, "weapon_saw"))

def build_weapon_shiv():
    objs = []
    objs.append(box("blade", (0, 0.28, 0.01), (0.035, 0.38, 0.09), None, taper=0.3, bev=0.004))
    objs.append(cyl("grip", (0, 0.04, 0), 0.035, 0.16, 5, None, 'Y'))
    return finish(join(objs, "weapon_shiv"))

def build_weapon_claw():
    objs = []
    objs.append(box("palm", (0, 0.12, 0), (0.20, 0.16, 0.12), None, bev=0.015))
    for i in range(3):
        objs.append(cone("claw", (-0.06 + i * 0.06, 0.30, 0.02), 0.035, 0.0, 0.30, 5, None, (math.pi / 2, 0, 0)))
    return finish(join(objs, "weapon_claw"))

def build_weapon_hammer():
    objs = []
    objs.append(cyl("handle", (0, 0.32, 0), 0.05, 0.66, 7, None, 'Y'))
    objs.append(box("head", (0, 0.70, 0), (0.30, 0.22, 0.24), None, bev=0.02))
    for s in (-1, 1):
        objs.append(cone("spike", (s * 0.17, 0.70, 0), 0.04, 0.0, 0.16, 5, None, (0, s * math.pi / 2, 0)))
    return finish(join(objs, "weapon_hammer"))

def build_weapon_spatha():
    objs = []
    objs.append(box("blade", (0, 0.42, 0.01), (0.08, 0.62, 0.14), None, taper=0.45, bev=0.01))
    objs.append(cyl("grip", (0, 0.02, 0), 0.045, 0.22, 6, None, 'Y'))
    objs.append(box("guard", (0, 0.14, 0), (0.22, 0.04, 0.06), None, bev=0.008))
    return finish(join(objs, "weapon_spatha"))

def build_weapon_crossbow():
    objs = []
    objs.append(box("stock", (0, 0.26, 0), (0.10, 0.62, 0.12), None, bev=0.012))
    objs.append(box("bow", (0, 0.46, 0), (0.66, 0.06, 0.06), None, bev=0.008))
    objs.append(box("prod", (0, 0.46, 0.0), (0.02, 0.02, 0.34), None, bev=0.004))
    objs.append(cyl("grip", (0, 0.05, -0.04), 0.04, 0.22, 6, None, 'Z'))
    objs.append(box("rail", (0, 0.50, 0.01), (0.06, 0.36, 0.04), None, bev=0.004))
    return finish(join(objs, "weapon_crossbow"))

# Shields: front face toward +Y (Defold -Z)
def shield_base(name, color):
    return finish(join([box("face", (0, 0, 0), (0.62, 0.06, 0.62), None, bev=0.02)], name), color)

def build_shield_stop():
    objs = []
    # octagonal sign
    r = 0.34
    v = []
    for i in range(8):
        a = math.pi / 8 + i / 8 * math.pi * 2
        v.append((math.cos(a) * r, 0, math.sin(a) * r))
    v2 = [(x, 0.07, z) for x, _, z in v]
    verts = v + v2
    f = [tuple(range(8)), tuple(range(15, 7, -1))]
    for i in range(8):
        f.append((i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i))
    sign = mesh_obj("sign", verts, f)
    finish(sign)
    objs.append(sign)
    objs.append(cyl("handle", (0, 0.10, 0), 0.035, 0.30, 6, None, 'X'))
    return finish(join(objs, "shield_stop"))

def build_shield_manhole():
    objs = []
    objs.append(disc("disc", (0, 0.02, 0), 0.34, 0.07, 16))
    objs.append(cyl("rim", (0, 0.02, 0), 0.37, 0.09, 16, None, 'Y'))
    for i in range(3):
        objs.append(box("rib", (0, 0.07, -0.14 + i * 0.14), (0.48, 0.02, 0.035), None, bev=0.003))
    objs.append(box("handle", (0, 0.12, 0), (0.10, 0.08, 0.20), None, bev=0.008))
    return finish(join(objs, "shield_manhole"))

def build_shield_door():
    objs = []
    objs.append(box("door", (0, 0, 0), (0.56, 0.09, 0.72), None, bev=0.025))
    objs.append(box("window", (-0.10, 0.06, 0.20), (0.22, 0.03, 0.20), None, bev=0.01))
    objs.append(box("handle", (0.16, 0.09, 0.0), (0.08, 0.06, 0.16), None, bev=0.01))
    return finish(join(objs, "shield_door"))

def build_shield_round():
    objs = []
    objs.append(disc("disc", (0, 0.0, 0), 0.32, 0.06, 12))
    objs.append(cyl("boss", (0, 0.05, 0), 0.10, 0.10, 8, None, 'Y'))
    for i in range(6):
        a = i / 6 * math.pi * 2
        objs.append(cyl("rivet", (math.cos(a) * 0.24, 0.06, math.sin(a) * 0.24), 0.025, 0.04, 6, None, 'Y'))
    return finish(join(objs, "shield_round"))

# ---------------------------------------------------------------------------
# Environment hero modules
# ---------------------------------------------------------------------------

def build_env_wall():
    objs = []
    objs.append(box("wall", (0, 0, 1.2), (1.0, 0.32, 2.4), "wall", bev=0.01))
    for i in range(4):
        objs.append(box("rib", (-0.375 + i * 0.25, -0.17, 1.2), (0.07, 0.06, 2.2), "rust_dark", bev=0.004))
    objs.append(box("top", (0, 0, 2.46), (1.02, 0.38, 0.14), "rust", bev=0.008))
    for i in range(4):
        objs.append(cone("spike", (-0.36 + i * 0.24, 0, 2.64), 0.045, 0.0, 0.22, 5, "steel_dark"))
    objs.append(box("post", (-0.48, 0, 1.2), (0.10, 0.42, 2.5), "steel_dark", bev=0.008))
    return finish(join(objs, "env_wall"))

def build_env_stand():
    objs = []
    # base structure / two tiers / crowd
    objs.append(box("base", (0, 0, 1.2), (1.0, 3.2, 2.4), "concrete", bev=0.01))
    objs.append(box("tier1", (0, -0.4, 2.6), (1.0, 2.2, 0.6), "wall", bev=0.008))
    objs.append(box("tier2", (0, 0.2, 3.5), (1.0, 2.0, 0.6), "wall", bev=0.008))
    objs.append(box("roof", (0, 0, 4.4), (1.0, 3.4, 0.22), "rust_dark", bev=0.01))
    # crowd silhouettes, two rows
    for row in range(2):
        z = 2.95 + row * 0.9
        for i in range(6):
            x = -0.40 + i * 0.16
            c = random.choice(["crowd", "rags", "leather", "cloth_red", "cloth_blue"])
            objs.append(box("body", (x, -0.5 + random.random() * 0.6, z), (0.10, 0.10, 0.34), c, bev=0.004))
            objs.append(box("head", (x, -0.5 + random.random() * 0.6, z + 0.24), (0.09, 0.09, 0.09), c, bev=0.003))
            if random.random() < 0.55:
                objs.append(box("arm", (x + (0.09 if i % 2 else -0.09), -0.5, z + 0.18), (0.04, 0.04, 0.24), c, rot=(0, 0.4 if i % 2 else -0.4, 0), bev=0.002))
    return finish(join(objs, "env_stand"))

def build_env_gate():
    objs = []
    objs.append(box("left", (-2.2, 0, 2.0), (0.6, 0.9, 4.0), "concrete", bev=0.015))
    objs.append(box("right", (2.2, 0, 2.0), (0.6, 0.9, 4.0), "concrete", bev=0.015))
    objs.append(box("top", (0, 0, 4.25), (5.2, 0.9, 0.7), "rust_dark", bev=0.015))
    objs.append(box("sign", (0, -0.5, 4.6), (3.6, 0.12, 1.1), "cloth_red", bev=0.01))
    for i in range(7):
        objs.append(box("tooth", (-2.4 + i * 0.8, -0.2, 3.75), (0.22, 0.22, 0.5), "steel_dark", rot=(0, 0, math.pi / 4), bev=0.004))
    return finish(join(objs, "env_gate"))

def build_env_floor():
    # disc with radial facets and a few sand patches (vertex coloured)
    sides = 40
    v, f = [(0, 0, 0)], []
    for i in range(sides):
        a = i / sides * math.pi * 2
        v.append((math.cos(a), math.sin(a), 0))
    for i in range(1, sides + 1):
        f.append((0, i, (i % sides) + 1))
    # slightly raise center for a shallow bowl
    v[0] = (0, 0, 0.001)
    obj = mesh_obj("env_floor", v, f)
    finish(obj, "sand_dark")
    # patches as separate flat faces slightly above
    for i in range(14):
        a = random.random() * math.pi * 2
        d = random.random() * 0.8
        cx, cy = math.cos(a) * d, math.sin(a) * d
        s = 0.04 + random.random() * 0.10
        box("patch", (cx, cy, 0.004), (s, s, 0.002), "sand", bev=0.0).rotation_euler[2] = random.random() * 3
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.name.startswith("patch"):
            o.select_set(True)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = "env_floor"
    return obj

def build_env_barrel():
    objs = []
    objs.append(cyl("barrel", (0, 0, 0.6), 0.42, 1.2, 9))
    objs.append(cyl("hoop1", (0, 0, 0.25), 0.44, 0.08, 9))
    objs.append(cyl("hoop2", (0, 0, 0.95), 0.44, 0.08, 9))
    return finish(join(objs, "env_barrel"))

def build_env_block():
    objs = []
    objs.append(box("block", (0, 0, 0.55), (1.7, 0.9, 1.1), None, bev=0.03))
    objs.append(box("top", (0, 0, 1.12), (1.8, 1.0, 0.12), None, bev=0.015))
    for s in (-1, 1):
        objs.append(box("stripe", (s * 0.55, -0.47, 0.72), (0.28, 0.03, 0.30), "cloth_red", rot=(0, 0, 0.2), bev=0.004))
    return finish(join(objs, "env_block"))

def build_env_rock():
    objs = []
    base = box("rock", (0, 0, 0.35), (1.2, 1.0, 0.7), None, taper=0.55, bev=0.06)
    base.rotation_euler[2] = 0.4
    objs.append(base)
    objs.append(box("chip", (0.35, 0.2, 0.15), (0.4, 0.35, 0.30), None, rot=(0.2, 0.1, 0.8), bev=0.02))
    return finish(join(objs, "env_rock"))

def build_env_tire():
    objs = []
    objs.append(cyl("outer", (0, 0, 0.16), 0.42, 0.32, 12))
    objs.append(cyl("inner", (0, 0, 0.16), 0.24, 0.34, 12))
    return finish(join(objs, "env_tire"))

def build_env_spike():
    objs = []
    objs.append(cone("stake", (0, 0, 0.9), 0.09, 0.0, 1.8, 6, None, (0, 0, 0)))
    objs.append(cyl("base", (0, 0, 0.05), 0.12, 0.10, 6))
    return finish(join(objs, "env_spike"))

def build_env_torch():
    objs = []
    objs.append(cyl("post", (0, 0, 1.2), 0.07, 2.4, 6, "wood"))
    objs.append(box("basket", (0, 0, 2.45), (0.26, 0.26, 0.26), "steel_dark", bev=0.01))
    objs.append(cone("flame", (0, 0, 2.75), 0.16, 0.0, 0.42, 6, "fire"))
    return finish(join(objs, "env_torch"))

def build_env_statue():
    objs = []
    objs.append(box("plinth", (0, 0, 0.5), (0.8, 0.8, 1.0), "concrete", bev=0.02))
    objs.append(box("body", (0, 0, 1.35), (0.42, 0.30, 0.9), "steel_dark", rot=(0, 0, 0.1), bev=0.02))
    objs.append(box("head", (0, 0, 1.92), (0.24, 0.22, 0.24), "steel_dark", bev=0.02))
    objs.append(box("arm", (0.28, 0, 1.55), (0.22, 0.18, 0.50), "steel_dark", rot=(0, 0.4, 0), bev=0.015))
    return finish(join(objs, "env_statue"))

def build_env_scrap_pile():
    # A chunky heap of salvaged car parts, sheets and pipe offcuts.
    objs = []
    objs.append(box("sheet", (-0.20, 0, 0.62), (1.45, 0.07, 1.24), "steel_dark", rot=(0.16, 0, -0.10), bev=0.01))
    objs.append(box("sheet2", (0.34, 0.16, 0.42), (0.95, 0.06, 0.84), "rust", rot=(-0.14, 0.18, 0.42), bev=0.008))
    objs.append(box("door", (0.08, 0.52, 0.52), (0.92, 0.10, 0.98), "barrel_red", rot=(0.10, 0, 0.20), bev=0.015))
    objs.append(box("window", (0.18, 0.585, 0.80), (0.42, 0.035, 0.30), "steel_dark", rot=(0.10, 0, 0.20), bev=0.005))
    objs.append(cyl("pipe", (-0.40, -0.42, 0.18), 0.09, 1.25, 6, "rust_dark", axis='X'))
    objs.append(cyl("pipe2", (0.36, -0.34, 0.15), 0.07, 1.00, 6, "copper", axis='Y'))
    objs.append(cyl("tire", (0.42, -0.06, 0.16), 0.32, 0.22, 10, "tire"))
    objs.append(cyl("hub", (-0.46, 0.34, 0.12), 0.24, 0.08, 8, "steel"))
    objs.append(box("plate", (-0.10, -0.30, 0.08), (0.60, 0.44, 0.14), "steel_dark", rot=(0, 0, 0.25), bev=0.008))
    return finish(join(objs, "env_scrap_pile"))

# ---------------------------------------------------------------------------
# Camp hero modules
# ---------------------------------------------------------------------------

def build_camp_forge():
    objs = []
    objs.append(box("base", (0, 0, 0.8), (2.0, 2.0, 1.6), "concrete", bev=0.03))
    objs.append(box("top", (0, 0, 1.65), (1.6, 1.6, 0.18), "steel_dark", bev=0.015))
    objs.append(box("coals", (0, 0, 1.78), (1.2, 1.2, 0.12), "fire", bev=0.01))
    for i in range(6):
        objs.append(cone("coal", (-0.4 + i * 0.16, 0, 1.9 + (i % 2) * 0.05), 0.08, 0.0, 0.12, 4, "spark"))
    objs.append(box("anvil_base", (-1.8, 0, 0.5), (0.5, 0.5, 1.0), "steel_dark", bev=0.02))
    objs.append(box("anvil", (-1.8, 0, 1.1), (1.0, 0.55, 0.30), "steel", bev=0.02))
    objs.append(box("anvil_horn", (-2.45, 0, 1.1), (0.4, 0.3, 0.24), "steel", rot=(0, 0.3, 0), bev=0.02))
    return finish(join(objs, "camp_forge"))

def build_camp_tent():
    objs = []
    objs.append(box("tent", (0, 0, 1.6), (4.0, 3.0, 3.2), "cloth_blue", bev=0.02))
    objs.append(box("roof", (0, 0, 3.35), (4.4, 3.4, 0.35), "cloth_red", rot=(0.0, 0, 0), bev=0.02))
    for i in range(4):
        objs.append(cyl("pole", (-1.8 + i * 1.2, -1.3, 1.6), 0.06, 3.2, 5, "wood"))
    objs.append(box("counter", (0, -1.55, 0.55), (3.2, 0.4, 0.9), "wood", bev=0.02))
    return finish(join(objs, "camp_tent"))

def build_camp_ring():
    objs = []
    for i in range(4):
        a = i / 4 * math.pi * 2
        objs.append(cyl("post", (math.cos(a) * 3.0, math.sin(a) * 3.0, 0.8), 0.12, 1.6, 6, "wood"))
    for i in range(4):
        a1 = i / 4 * math.pi * 2
        a2 = (i + 1) / 4 * math.pi * 2
        x1, y1 = math.cos(a1) * 3.0, math.sin(a1) * 3.0
        x2, y2 = math.cos(a2) * 3.0, math.sin(a2) * 3.0
        cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
        length = math.hypot(x2 - x1, y2 - y1)
        objs.append(box("rope", (cx, cy, 1.15), (length, 0.05, 0.05), "rags", rot=(0, 0, math.atan2(y2 - y1, x2 - x1)), bev=0.0))
    return finish(join(objs, "camp_ring"))

def build_camp_dummy():
    objs = []
    objs.append(cyl("post", (0, 0, 0.8), 0.10, 1.6, 6, "wood"))
    objs.append(box("body", (0, 0, 1.35), (0.55, 0.35, 0.65), "rags", bev=0.02))
    objs.append(cyl("head", (0, 0, 1.82), 0.18, 0.24, 8, "rags"))
    objs.append(box("cross", (0, 0, 1.55), (0.9, 0.10, 0.10), "wood", bev=0.005))
    return finish(join(objs, "camp_dummy"))

def build_camp_crate():
    objs = []
    objs.append(box("crate", (0, 0, 0.42), (0.95, 0.85, 0.84), "wood", bev=0.02))
    objs.append(box("lid", (0, 0, 0.87), (1.00, 0.90, 0.10), "wood", bev=0.012))
    for sx in (-1, 1):
        for sy in (-1, 1):
            objs.append(box("brace", (sx * 0.42, sy * 0.37, 0.42), (0.12, 0.09, 0.80), "steel_dark", bev=0.006))
    objs.append(box("stripe", (0, -0.44, 0.52), (0.62, 0.03, 0.16), "cloth_red", bev=0.004))
    objs.append(box("latch", (0, -0.46, 0.80), (0.16, 0.05, 0.18), "brass", bev=0.006))
    return finish(join(objs, "camp_crate"))

def build_camp_rack():
    # A-frame weapon rack with three chunky silhouettes hanging off the bar.
    objs = []
    for s in (-1, 1):
        objs.append(box("post", (s * 0.72, 0, 0.85), (0.12, 0.12, 1.70), "wood", rot=(0, 0, s * 0.10), bev=0.01))
        objs.append(box("foot", (s * 0.72, 0, 0.07), (0.52, 0.52, 0.14), "wood", bev=0.012))
    objs.append(cyl("bar", (0, 0, 1.46), 0.06, 1.52, 6, "steel_dark", axis='X'))
    objs.append(cyl("pipe", (-0.44, -0.11, 0.92), 0.055, 1.02, 6, "rust"))
    objs.append(box("machete", (0.0, -0.11, 0.98), (0.24, 0.05, 0.86), "steel", taper=0.82, bev=0.006))
    objs.append(box("machete_grip", (0.0, -0.11, 0.42), (0.10, 0.08, 0.22), "leather_dark", bev=0.006))
    objs.append(cyl("bat", (0.44, -0.11, 0.92), 0.07, 1.00, 7, "wood"))
    objs.append(box("peg", (0, 0.02, 1.20), (0.10, 0.30, 0.10), "steel_dark", bev=0.004))
    return finish(join(objs, "camp_rack"))

def build_camp_banner():
    # Tall clan banner: weighted base, timber pole, red cloth with a brass sun.
    objs = []
    objs.append(box("base", (0, 0, 0.11), (0.70, 0.70, 0.22), "concrete", bev=0.02))
    objs.append(cyl("pole", (0, 0, 1.72), 0.07, 3.22, 6, "wood"))
    objs.append(cyl("cap", (0, 0, 3.34), 0.10, 0.16, 6, "brass"))
    objs.append(box("arm", (0.46, 0, 3.08), (0.92, 0.08, 0.08), "wood", bev=0.006))
    objs.append(box("cloth", (0.52, 0, 2.18), (1.04, 0.045, 1.62), "cloth_red", bev=0.006))
    objs.append(cyl("sun", (0.52, -0.05, 2.32), 0.20, 0.05, 8, "brass", axis='Y'))
    objs.append(box("emblem", (0.52, -0.06, 1.92), (0.42, 0.03, 0.10), "brass", bev=0.003))
    for i in range(3):
        objs.append(box("tatter", (0.14 + i * 0.38, 0, 1.30), (0.28, 0.045, 0.26), "cloth_red", rot=(0, 0, 0.12 * (1 if i % 2 else -1)), bev=0.004))
    return finish(join(objs, "camp_banner"))

def build_camp_firewood():
    # Stacked logs, X-aligned so the cut ends read from the camp camera.
    objs = []
    rows = [
        (-0.28, 0.12, "wood"), (0.0, 0.12, "rags"), (0.28, 0.12, "wood"),
        (-0.14, 0.34, "leather"), (0.14, 0.34, "wood"),
        (0.0, 0.56, "rags"),
    ]
    for y, z, c in rows:
        objs.append(cyl("log", (0, y, z), 0.12, 1.10, 7, c, axis='X'))
    for s in (-1, 1):
        objs.append(box("chock", (s * 0.55, 0, 0.06), (0.12, 0.42, 0.12), "wood", bev=0.008))
    return finish(join(objs, "camp_firewood"))

# ---------------------------------------------------------------------------
# FX
# ---------------------------------------------------------------------------

def build_fx_shard():
    v = [(0, 0, 0.18), (0.11, 0, -0.08), (-0.055, 0.10, -0.08), (-0.055, -0.10, -0.08)]
    f = [(0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)]
    obj = mesh_obj("fx_shard", v, f)
    return finish(obj)

# ---------------------------------------------------------------------------
# Export
# ---------------------------------------------------------------------------

ASSETS = []  # (name, object, vertex_colored)

def keep(name, obj, vc=False):
    obj.hide_set(False)
    ASSETS.append((name, obj, vc))
    return obj

def export_one(name, obj, vc):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_vertex_color='ACTIVE' if vc else 'NONE',
        export_all_vertex_colors=False,
        export_materials='EXPORT',
        export_cameras=False,
        export_lights=False,
        export_animations=False,
    )
    return path

def write_defold_wrappers():
    for name, _, vc in ASSETS:
        if name == "char_shadow":
            mat = "shadow"
        elif vc:
            mat = "palette_vc"
        else:
            mat = "palette"
        model = f'''mesh: "/assets/models/generated/{name}.glb"
name: "{{{{NAME}}}}"
materials {{
  name: "default"
  material: "/assets/materials/{mat}.material"
}}
skeleton: ""
animations: ""
default_animation: ""
'''
        with open(os.path.join(OUT, name + ".model"), "w", encoding="utf-8") as f:
            f.write(model)
        go = f'''components {{
  id: "model"
  component: "/assets/models/generated/{name}.model"
}}
'''
        with open(os.path.join(OUT, name + ".go"), "w", encoding="utf-8") as f:
            f.write(go)

def main():
    reset_scene()
    make_materials()

    # body kit
    keep("char_torso", build_body())
    keep("char_head", build_head())
    keep("char_leg", build_leg())
    keep("char_arm", build_arm())
    keep("char_belt", build_belt())
    keep("char_pad", build_pad())
    keep("char_shadow", build_shadow())

    # helmets / backs
    keep("helm_goggles", build_helmet_goggles())
    keep("helm_centurion", build_helmet_centurion())
    keep("helm_welding", build_helmet_welding())
    keep("helm_bandana", build_helmet_bandana())
    keep("back_quiver", build_back_quiver())
    keep("back_pack", build_back_pack())

    # weapons / shields
    for name, fn in [
        ("weapon_pipe", build_weapon_pipe), ("weapon_machete", build_weapon_machete),
        ("weapon_bat", build_weapon_bat), ("weapon_saw", build_weapon_saw),
        ("weapon_shiv", build_weapon_shiv), ("weapon_claw", build_weapon_claw),
        ("weapon_hammer", build_weapon_hammer), ("weapon_spatha", build_weapon_spatha),
        ("weapon_crossbow", build_weapon_crossbow),
        ("shield_stop", build_shield_stop), ("shield_manhole", build_shield_manhole),
        ("shield_door", build_shield_door), ("shield_round", build_shield_round),
    ]:
        keep(name, fn())

    # environment (vertex-coloured hero modules)
    keep("env_wall", build_env_wall(), True)
    keep("env_stand", build_env_stand(), True)
    keep("env_gate", build_env_gate(), True)
    keep("env_floor", build_env_floor(), True)
    keep("env_torch", build_env_torch(), True)
    keep("env_barrel", build_env_barrel())
    keep("env_block", build_env_block(), True)
    keep("env_rock", build_env_rock())
    keep("env_tire", build_env_tire())
    keep("env_spike", build_env_spike())
    keep("env_statue", build_env_statue(), True)
    keep("env_scrap_pile", build_env_scrap_pile(), True)

    # camp modules
    keep("camp_forge", build_camp_forge(), True)
    keep("camp_tent", build_camp_tent(), True)
    keep("camp_ring", build_camp_ring(), True)
    keep("camp_dummy", build_camp_dummy(), True)
    keep("camp_crate", build_camp_crate(), True)
    keep("camp_rack", build_camp_rack(), True)
    keep("camp_banner", build_camp_banner(), True)
    keep("camp_firewood", build_camp_firewood(), True)

    # fx
    keep("fx_shard", build_fx_shard())

    for name, obj, vc in ASSETS:
        export_one(name, obj, vc)
        print("exported", name)

    write_defold_wrappers()
    blend = os.path.join(ROOT, "assets", "blender", "Project_GL_assets.blend")
    os.makedirs(os.path.dirname(blend), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    print(f"done: {len(ASSETS)} assets -> {OUT}")

if __name__ == "__main__":
    main()
