"""
Rig the post-apocalyptic Shieldwall-style template characters and export one
skinned GLB for Defold.

The source scene (postapoc_shieldwall_assets.blend, scene "PostApoc_Web") is a
showcase built from separate low-poly mesh objects.  This script:

  * copies the template meshes into a clean export scene
  * bakes their material colours into vertex colours (COLOR_0)
  * builds a common humanoid armature
  * skins every body part to the rig (rigid weights, split elbows/knees)
  * builds weapon / shield / helmet / back meshes on the same skeleton
  * creates a shared animation set (idle, walk, run, attacks, block, hit, death)
  * exports assets/models/shieldwall/characters.glb

Run from Blender (the .blend must be open):
    exec(open("D:/GodotProjects/Project_GL/tools/blender/rig_shieldwall.py").read())
"""

import bpy
import json
import math
import os

from mathutils import Euler, Matrix, Quaternion, Vector

ROOT_DIR = r"D:/GodotProjects/Project_GL"
OUT_DIR = os.path.join(ROOT_DIR, "assets", "models", "shieldwall")
GLB_PATH = os.path.join(OUT_DIR, "characters.glb")
BLEND_PATH = os.path.join(ROOT_DIR, "postapoc_shieldwall_assets_rigged.blend")

os.makedirs(OUT_DIR, exist_ok=True)

SCENE_NAME = "ShieldwallExport"
COLL_NAME = "ShieldwallRig"
MAT_NAME = "M_Character"

DEG = math.pi / 180.0


# ---------------------------------------------------------------------------
# Source groups
# ---------------------------------------------------------------------------

BODY_GROUPS = {
    "scrapper": (["Scrapper_", "Scrap_"], ["Scrap_Mask", "Scrap_Visor"]),
    "raider": (["Raider_"], ["Raider_P", "Raider_Mask", "Raider_GogL", "Raider_GogR", "Raider_Spk"]),
    "juggernaut": (["Juggernaut_", "Jug_"], ["Jug_Helmet", "Jug_Slit"]),
    "warlord": (["Warlord_", "War_"], ["War_PipeL", "War_PipeR", "War_Skull", "War_EyeL", "War_EyeR"]),
    "egyptian": (["Egyptian_", "Egy_"],
                 ["Egy_Khopesh", "Egy_Shield", "Egy_NemesCap", "Egy_Uraeus",
                  "Egy_Headband", "Egy_FlapL", "Egy_FlapR"]),
    "hoplite": (["Hoplite_", "Hop_"],
                ["Hop_Spear", "Hop_Shield", "Hop_HelmetDome", "Hop_HelmetBack",
                 "Hop_CrestHolder", "Hop_Plume", "Hop_CheekL", "Hop_CheekR",
                 "Hop_LambdaL", "Hop_LambdaR"]),
}

# name -> (source object prefixes / exact names, target bone, kind)
EQUIPMENT = {
    # weapons (right hand)
    "weapon_pipe": (["Raider_P"], "hand_r", "weapon"),
    "weapon_spear": (["Hop_SpearShaft", "Hop_SpearHead"], "hand_r", "weapon"),
    "weapon_khopesh": (["Egy_KhopeshHandle", "Egy_KhopeshStraight", "Egy_KhopeshHook"], "hand_r", "weapon"),
    "weapon_bat": (["Display_SpikedBat"], "hand_r", "weapon"),
    "weapon_saw": (["Display_SawAxe_Shaft", "Display_SawAxe_Blade"], "hand_r", "weapon"),
    "weapon_hammer": (["Display_MaceShaft", "Display_ConcreteHead"], "hand_r", "weapon"),
    # shields (left hand)
    "shield_round": (["Hop_Shield", "Hop_LambdaL", "Hop_LambdaR"], "hand_l", "shield"),
    "shield_egyptian": (["Egy_ShieldBase", "Egy_ShieldRim"], "hand_l", "shield"),
    "shield_stop": (["Display_StopSign"], "hand_l", "shield", ["Display_StopSign_Border"]),
    "shield_door": (["Display_CarDoor"], "hand_l", "shield"),
    "shield_manhole": (["Display_SpikedLid", "Display_LidHub"], "hand_l", "shield"),
    # helmets (head)
    "helm_centurion": (["Hop_HelmetDome", "Hop_HelmetBack", "Hop_CrestHolder",
                        "Hop_Plume", "Hop_CheekL", "Hop_CheekR"],
                       "head", "helmet"),
    "helm_welding": (["Jug_Helmet", "Jug_Slit"], "head", "helmet"),
    "helm_goggles": (["Raider_GogL", "Raider_GogR", "Raider_Mask",
                      "Raider_Spk_0", "Raider_Spk_1", "Raider_Spk_2"], "head", "helmet"),
    "helm_bandana": (["Scrap_Mask", "Scrap_Visor"], "head", "helmet"),
    "helm_egyptian": (["Egy_NemesCap", "Egy_Uraeus", "Egy_Headband",
                       "Egy_FlapL", "Egy_FlapR"], "head", "helmet"),
    "helm_warlord": (["War_Skull", "War_EyeL", "War_EyeR"], "head", "helmet"),
}

# bone hierarchy: name, parent, head, tail
BONES = [
    ("root", None, (0.0, 0.0, 0.0), (0.0, 0.0, 0.16)),
    ("pelvis", "root", (0.0, 0.0, 0.86), (0.0, 0.0, 0.98)),
    ("spine", "pelvis", (0.0, 0.0, 0.98), (0.0, 0.0, 1.16)),
    ("chest", "spine", (0.0, 0.0, 1.16), (0.0, 0.0, 1.38)),
    ("neck", "chest", (0.0, 0.0, 1.38), (0.0, 0.0, 1.50)),
    ("head", "neck", (0.0, 0.0, 1.50), (0.0, 0.0, 1.90)),
    ("upper_arm_l", "chest", (-0.36, 0.0, 1.16), (-0.63, 0.0, 1.16)),
    ("forearm_l", "upper_arm_l", (-0.63, 0.0, 1.16), (-0.84, 0.0, 1.16)),
    ("hand_l", "forearm_l", (-0.84, 0.0, 1.16), (-1.00, 0.0, 1.16)),
    ("upper_arm_r", "chest", (0.36, 0.0, 1.16), (0.63, 0.0, 1.16)),
    ("forearm_r", "upper_arm_r", (0.63, 0.0, 1.16), (0.84, 0.0, 1.16)),
    ("hand_r", "forearm_r", (0.84, 0.0, 1.16), (1.00, 0.0, 1.16)),
    ("thigh_l", "pelvis", (-0.17, 0.0, 0.86), (-0.17, 0.0, 0.50)),
    ("shin_l", "thigh_l", (-0.17, 0.0, 0.50), (-0.17, 0.0, 0.16)),
    ("foot_l", "shin_l", (-0.17, 0.0, 0.16), (-0.17, -0.18, 0.05)),
    ("thigh_r", "pelvis", (0.17, 0.0, 0.86), (0.17, 0.0, 0.50)),
    ("shin_r", "thigh_r", (0.17, 0.0, 0.50), (0.17, 0.0, 0.16)),
    ("foot_r", "shin_r", (0.17, 0.0, 0.16), (0.17, -0.18, 0.05)),
]

HAND_R = Vector((0.84, 0.0, 1.16))
HAND_L = Vector((-0.84, 0.0, 1.16))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def log(*args):
    print("[shieldwall]", *args, flush=True)


def clear_export_scene():
    old = bpy.data.scenes.get(SCENE_NAME)
    if old:
        bpy.data.scenes.remove(old)
    scene = bpy.data.scenes.new(SCENE_NAME)
    coll = bpy.data.collections.new(COLL_NAME)
    scene.collection.children.link(coll)
    bpy.context.window.scene = scene
    return scene, coll


def source_material_color(mat):
    if mat and mat.use_nodes:
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            c = bsdf.inputs["Base Color"].default_value
            return (c[0], c[1], c[2], 1.0)
    if mat:
        c = mat.diffuse_color
        return (c[0], c[1], c[2], 1.0)
    return (0.8, 0.8, 0.8, 1.0)


def material_colors(mesh):
    return [source_material_color(m) for m in mesh.materials]


def pick_sources(prefixes, excludes):
    out = []
    for obj in bpy.data.objects:
        if obj.type != "MESH":
            continue
        if any(obj.name.startswith(p) for p in prefixes) and not any(obj.name.startswith(e) for e in excludes):
            out.append(obj)
    return out


def world_bbox(points):
    mn = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    mx = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    return mn, mx


def bone_for_part(name):
    n = name.lower()
    side = "l" if ("_l" in n or "left" in n or "arml" in n or "legl" in n or "handl" in n or "bootl" in n or "footl" in n) else None
    if side is None:
        side = "r" if ("_r" in n or "right" in n or "armr" in n or "legr" in n or "handr" in n or "bootr" in n or "footr" in n) else None

    if any(k in n for k in ("head", "skull", "mask", "visor", "goggle", "gog", "eye", "brow",
                            "mouth", "nemes", "uraeus", "headband", "helmet", "cheek", "crest",
                            "plume", "lambda", "flap")):
        return "head"
    if "spk" in n:
        return "head"
    if "hand" in n:
        return "hand_l" if side == "l" else "hand_r"
    if "bracer" in n:
        return "forearm_l" if side == "l" else "forearm_r"
    if "sleeve" in n:
        return "upper_arm_l" if side == "l" else "upper_arm_r"
    if "arm" in n:
        return "__arm_split__" + (side or "r")
    if "boot" in n or "foot" in n:
        return "foot_l" if side == "l" else "foot_r"
    if "shin" in n or "knee" in n:
        return "shin_l" if side == "l" else "shin_r"
    if "leg" in n:
        return "__leg_split__" + (side or "r")
    if any(k in n for k in ("kilt", "apron", "loin", "belt", "pteruge")):
        return "pelvis"
    return "chest"


def weights_for_vertex(part_name, co):
    target = bone_for_part(part_name)
    if target.startswith("__arm_split__"):
        side = target[-1]
        elbow = 0.63
        if side == "l":
            return {"forearm_l": 1.0} if co.x < -elbow else {"upper_arm_l": 1.0}
        return {"forearm_r": 1.0} if co.x > elbow else {"upper_arm_r": 1.0}
    if target.startswith("__leg_split__"):
        side = target[-1]
        return {"shin_" + side: 1.0} if co.z < 0.50 else {"thigh_" + side: 1.0}
    return {target: 1.0}


def obj_matrix(obj):
    """World matrix that also works for objects outside the active view layer."""
    m = Matrix.Translation(obj.location)
    if obj.rotation_mode == "QUATERNION":
        m = m @ obj.rotation_quaternion.to_matrix().to_4x4()
    else:
        m = m @ obj.rotation_euler.to_matrix().to_4x4()
    m = m @ Matrix.Diagonal(obj.scale).to_4x4()
    if obj.parent:
        m = obj.parent.matrix_world @ m
    return m


def build_combined(name, sources, weight_fn, coll, mat, translation=None, rotation=None):
    """Merge world-space source meshes into one vertex-coloured mesh."""
    verts = []
    faces = []
    loop_cols = []
    groups = {}

    for src in sources:
        me = src.data
        mw = obj_matrix(src)
        off = len(verts)
        colors = material_colors(me)
        for v in me.vertices:
            verts.append(mw @ v.co)
        for poly in me.polygons:
            faces.append(tuple(off + i for i in poly.vertices))
            c = colors[poly.material_index] if poly.material_index < len(colors) else (0.8, 0.8, 0.8, 1.0)
            for _ in range(len(poly.loop_indices)):
                loop_cols.append(c)
        for i, v in enumerate(me.vertices):
            co = mw @ v.co
            for bone, weight in weight_fn(src.name, co).items():
                groups.setdefault(bone, []).append((off + i, weight))

    if translation is not None:
        verts = [v + translation for v in verts]
    if rotation is not None:
        verts = [rotation @ v for v in verts]

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    mesh.validate()
    mesh.update()
    mesh.materials.append(mat)
    for poly in mesh.polygons:
        poly.material_index = 0
        poly.use_smooth = False

    attr = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for i, c in enumerate(loop_cols):
        if i < len(attr.data):
            attr.data[i].color = c
    idx = mesh.color_attributes.find("Col")
    mesh.color_attributes.active_color_index = idx
    mesh.color_attributes.render_color_index = idx

    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    for bone, pairs in groups.items():
        vg = obj.vertex_groups.new(name=bone)
        for index, weight in pairs:
            vg.add([index], weight, "REPLACE")
    return obj


def add_armature(coll):
    arm_data = bpy.data.armatures.new("shieldwall_rig")
    arm_obj = bpy.data.objects.new("shieldwall_rig", arm_data)
    coll.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    created = {}
    for name, parent, head, tail in BONES:
        bone = arm_data.edit_bones.new(name)
        bone.head = head
        bone.tail = tail
        bone.roll = 0.0
        created[name] = bone
        if parent:
            bone.parent = created[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm_obj.select_set(False)
    return arm_obj


def attach_armature(obj, arm_obj):
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj
    obj.parent = arm_obj
    obj.parent_type = "OBJECT"
    obj.matrix_parent_inverse = Matrix.Identity(4)


# ---------------------------------------------------------------------------
# Equipment placement
# ---------------------------------------------------------------------------

def place_weapon(obj, forward=False):
    mn, mx = world_bbox([v.co for v in obj.data.vertices])
    ext = mx - mn
    longest = max(range(3), key=lambda i: ext[i])
    if forward:
        # long polearms point forward from the hand instead of down
        if longest == 2:
            rot = Matrix.Rotation(math.pi / 2, 4, "X")   # +Z -> -Y
        elif longest == 1:
            rot = Matrix.Rotation(math.pi, 4, "Z")       # +Y -> -Y
        else:
            rot = Matrix.Rotation(-math.pi / 2, 4, "Z")  # +X -> -Y
        obj.data.transform(rot)
        mn, mx = world_bbox([v.co for v in obj.data.vertices])
        obj.data.transform(Matrix.Translation((-(mn.x + mx.x) * 0.5 + HAND_R.x,
                                               -mx.y + HAND_R.y,
                                               -(mn.z + mx.z) * 0.5 + HAND_R.z)))
        return
    if longest == 2:
        rot = Matrix.Rotation(math.pi / 2, 4, "Y")  # +Z -> +X
    elif longest == 1:
        rot = Matrix.Rotation(-math.pi / 2, 4, "Z")  # +Y -> +X
    else:
        rot = Matrix.Identity(4)
    obj.data.transform(rot)
    mn, mx = world_bbox([v.co for v in obj.data.vertices])
    obj.data.transform(Matrix.Translation((-mn.x, -(mn.y + mx.y) * 0.5 + HAND_R.y,
                                           -(mn.z + mx.z) * 0.5 + HAND_R.z)))
    obj.data.transform(Matrix.Translation((HAND_R.x, 0.0, 0.0)))


def place_shield(obj):
    mn, mx = world_bbox([v.co for v in obj.data.vertices])
    ext = mx - mn
    thinnest = min(range(3), key=lambda i: ext[i])
    if thinnest == 2:
        obj.data.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    elif thinnest == 0:
        obj.data.transform(Matrix.Rotation(math.pi / 2, 4, "Z"))
    mn, mx = world_bbox([v.co for v in obj.data.vertices])
    center = (mn + mx) * 0.5
    obj.data.transform(Matrix.Translation((HAND_L.x - center.x - 0.04,
                                           HAND_L.y - center.y - 0.06,
                                           HAND_L.z - center.z)))


def place_helmet(obj):
    mn, mx = world_bbox([v.co for v in obj.data.vertices])
    center = (mn + mx) * 0.5
    # keep the helmet at its original height, centre it on the rig head
    obj.data.transform(Matrix.Translation((-center.x, -center.y, 0.0)))


# ---------------------------------------------------------------------------
# Generated simple equipment (missing from the template scene)
# ---------------------------------------------------------------------------

def box_mesh(name, boxes, coll, mat):
    """boxes: list of (center, size, color)."""
    verts = []
    faces = []
    cols = []
    for center, size, color in boxes:
        cx, cy, cz = center
        sx, sy, sz = size
        base = len(verts)
        for dx, dy, dz in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
                           (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
            verts.append((cx + dx * sx * 0.5, cy + dy * sy * 0.5, cz + dz * sz * 0.5))
        for f in ((0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1),
                  (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            faces.append(tuple(base + i for i in f))
            cols.extend([color] * 4)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.validate()
    mesh.update()
    mesh.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth = False
    attr = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for i, c in enumerate(cols):
        if i < len(attr.data):
            attr.data[i].color = c
    idx = mesh.color_attributes.find("Col")
    mesh.color_attributes.active_color_index = idx
    mesh.color_attributes.render_color_index = idx
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    return obj


def make_generated_equipment(coll, mat):
    steel = (0.55, 0.58, 0.62, 1.0)
    dark = (0.20, 0.22, 0.25, 1.0)
    wood = (0.42, 0.26, 0.14, 1.0)
    leather = (0.28, 0.16, 0.08, 1.0)
    red = (0.70, 0.12, 0.10, 1.0)

    # All generated weapons are built in hand space, blade along +X.
    def gen(name, boxes, bone):
        obj = box_mesh(name, boxes, coll, mat)
        vg = obj.vertex_groups.new(name=bone)
        vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        return obj

    gen("weapon_machete", [
        ((0.30, 0.0, 0.0), (0.46, 0.05, 0.12), steel),
        ((0.08, 0.0, 0.0), (0.20, 0.05, 0.05), leather),
    ], "hand_r")
    gen("weapon_shiv", [
        ((0.15, 0.0, 0.0), (0.18, 0.025, 0.055), steel),
        ((0.03, 0.0, 0.0), (0.10, 0.035, 0.04), leather),
    ], "hand_r")
    gen("weapon_claw", [
        ((0.10, 0.0, 0.0), (0.28, 0.03, 0.035), dark),
        ((0.24, -0.05, 0.02), (0.22, 0.025, 0.03), dark),
        ((0.24, 0.05, 0.02), (0.22, 0.025, 0.03), dark),
        ((0.24, 0.0, -0.05), (0.20, 0.025, 0.03), dark),
    ], "hand_r")
    gen("weapon_crossbow", [
        ((0.22, 0.0, 0.0), (0.55, 0.07, 0.08), wood),
        ((0.10, 0.0, 0.0), (0.16, 0.05, 0.05), leather),
        ((0.36, 0.0, 0.0), (0.04, 0.55, 0.04), dark),
    ], "hand_r")
    gen("weapon_harpoon", [
        ((0.45, 0.0, 0.0), (0.80, 0.045, 0.045), wood),
        ((0.86, 0.0, 0.0), (0.16, 0.08, 0.04), steel),
        ((0.20, 0.0, 0.0), (0.20, 0.06, 0.06), leather),
    ], "hand_r")
    gen("weapon_dart", [
        ((0.16, 0.0, 0.0), (0.30, 0.025, 0.025), steel),
        ((0.03, 0.0, 0.0), (0.08, 0.04, 0.04), red),
    ], "hand_r")
    gen("back_quiver", [
        ((0.0, 0.0, 0.0), (0.16, 0.16, 0.55), leather),
        ((0.0, 0.0, 0.30), (0.13, 0.13, 0.03), dark),
    ], "chest")
    gen("back_pack", [
        ((0.0, 0.0, 0.0), (0.42, 0.20, 0.46), leather),
        ((0.0, -0.06, 0.16), (0.38, 0.08, 0.12), wood),
    ], "chest")

    # place generated items relative to the rig
    for obj in coll.objects:
        if not obj.name.startswith(("weapon_", "back_")):
            continue
        mn, mx = world_bbox([v.co for v in obj.data.vertices])
        center = (mn + mx) * 0.5
        if obj.name.startswith("back_"):
            obj.data.transform(Matrix.Translation((0.0, 0.30 - center.y, 1.24 - center.z)))
        else:
            obj.data.transform(Matrix.Translation((HAND_R.x - mn.x, HAND_R.y - center.y, HAND_R.z - center.z)))


# ---------------------------------------------------------------------------
# Animation
# ---------------------------------------------------------------------------

BASE_POSE = {
    "upper_arm_l": (0, -72, 10),
    "forearm_l": (0, 0, 30),
    "upper_arm_r": (0, 72, -10),
    "forearm_r": (0, 0, -30),
    "thigh_l": (0, 0, 0),
    "thigh_r": (0, 0, 0),
    "shin_l": (0, 0, 0),
    "shin_r": (0, 0, 0),
    "foot_l": (0, 0, 0),
    "foot_r": (0, 0, 0),
    "spine": (0, 0, 0),
    "chest": (0, 0, 0),
    "neck": (0, 0, 0),
    "head": (0, 0, 0),
    "pelvis": (0, 0, 0),
    "root": (0, 0, 0),
}


def merged(pose):
    out = dict(BASE_POSE)
    out.update(pose or {})
    return out


def bone_quat(pose_bone, angles):
    rx, ry, rz = angles
    q = Euler((rx * DEG, ry * DEG, rz * DEG), "XYZ").to_quaternion()
    rest = pose_bone.bone.matrix_local.to_quaternion()
    return rest.inverted() @ q @ rest


def make_action(arm, name, frames, loop, keys):
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm.animation_data.action = action
    # Blender 5.x action slots: make sure the armature is assigned to a slot
    try:
        if arm.animation_data.action_slot is None and action.slots:
            arm.animation_data.action_slot = action.slots[0]
    except Exception:
        pass

    for frame, pose in keys:
        p = merged(pose)
        for bone_name, angles in p.items():
            pb = arm.pose.bones.get(bone_name)
            if not pb:
                continue
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = bone_quat(pb, angles)
            pb.keyframe_insert("rotation_quaternion", frame=frame)
    action.use_frame_range = True
    action.frame_start = 0
    action.frame_end = frames
    return action


def build_animations(arm):
    arm.animation_data_create()
    clips = {}

    def add(name, frames, loop, keys):
        clips[name] = make_action(arm, name, frames, loop, keys)

    # idle: breathing, slight weapon sway
    add("idle", 60, True, [
        (0, {}),
        (30, {"chest": (0, 0, 2), "head": (0, 0, -2), "forearm_r": (0, 0, -34),
              "forearm_l": (0, 0, 34), "spine": (0, 0, 1)}),
        (60, {}),
    ])

    # walk: contact / passing / contact
    add("walk", 32, True, [
        (0, {"thigh_l": (-30, 0, 0), "thigh_r": (24, 0, 0),
             "shin_l": (24, 0, 0), "shin_r": (6, 0, 0),
             "upper_arm_l": (14, -72, 10), "upper_arm_r": (-14, 72, -10)}),
        (16, {"thigh_l": (24, 0, 0), "thigh_r": (-30, 0, 0),
              "shin_l": (6, 0, 0), "shin_r": (24, 0, 0),
              "upper_arm_l": (-14, -72, 10), "upper_arm_r": (14, 72, -10)}),
        (32, {"thigh_l": (-30, 0, 0), "thigh_r": (24, 0, 0),
              "shin_l": (24, 0, 0), "shin_r": (6, 0, 0),
              "upper_arm_l": (14, -72, 10), "upper_arm_r": (-14, 72, -10)}),
    ])

    # run: bigger step, forward lean
    add("run", 24, True, [
        (0, {"thigh_l": (-48, 0, 0), "thigh_r": (38, 0, 0),
             "shin_l": (44, 0, 0), "shin_r": (12, 0, 0),
             "upper_arm_l": (28, -68, 12), "upper_arm_r": (-28, 68, -12),
             "spine": (12, 0, 0), "chest": (6, 0, 4)}),
        (12, {"thigh_l": (38, 0, 0), "thigh_r": (-48, 0, 0),
              "shin_l": (12, 0, 0), "shin_r": (44, 0, 0),
              "upper_arm_l": (-28, -68, 12), "upper_arm_r": (28, 68, -12),
              "spine": (12, 0, 0), "chest": (6, 0, -4)}),
        (24, {"thigh_l": (-48, 0, 0), "thigh_r": (38, 0, 0),
              "shin_l": (44, 0, 0), "shin_r": (12, 0, 0),
              "upper_arm_l": (28, -68, 12), "upper_arm_r": (-28, 68, -12),
              "spine": (12, 0, 0), "chest": (6, 0, 4)}),
    ])

    # attack 1: right-to-left horizontal slash
    add("attack_1", 22, False, [
        (0, {}),
        (7, {"upper_arm_r": (0, 20, 58), "forearm_r": (0, 0, -48),
             "chest": (0, 0, 16), "spine": (0, 0, 8), "head": (0, 0, -10)}),
        (12, {"upper_arm_r": (0, 82, -62), "forearm_r": (0, 0, -18),
              "chest": (0, 0, -22), "spine": (0, 0, -10), "head": (0, 0, 12)}),
        (16, {"upper_arm_r": (0, 76, -30), "forearm_r": (0, 0, -26),
              "chest": (0, 0, -8)}),
        (22, {}),
    ])

    # attack 2: rising backhand
    add("attack_2", 22, False, [
        (0, {}),
        (7, {"upper_arm_r": (0, 48, -48), "forearm_r": (0, 0, -40),
             "chest": (0, 0, -16), "head": (0, 0, 8)}),
        (12, {"upper_arm_r": (0, 24, 64), "forearm_r": (0, 0, -16),
              "chest": (0, 0, 22), "head": (0, 0, -12)}),
        (22, {}),
    ])

    # attack 3: thrust
    add("attack_3", 20, False, [
        (0, {}),
        (6, {"upper_arm_r": (0, 52, 36), "forearm_r": (0, 0, -62),
             "chest": (0, 0, 14), "spine": (0, 0, 6)}),
        (11, {"upper_arm_r": (0, 68, -78), "forearm_r": (0, 0, -8),
              "chest": (0, 0, -18), "spine": (8, 0, -8)}),
        (20, {}),
    ])

    # heavy overhead
    add("attack_heavy", 28, False, [
        (0, {}),
        (9, {"upper_arm_r": (0, -48, 10), "forearm_r": (0, 0, -18),
             "chest": (-12, 0, 0), "spine": (-8, 0, 0), "head": (10, 0, 0)}),
        (15, {"upper_arm_r": (0, 104, -12), "forearm_r": (0, 0, -12),
              "chest": (22, 0, 0), "spine": (14, 0, 0), "head": (-14, 0, 0)}),
        (28, {}),
    ])

    # block / guard
    add("block", 45, True, [
        (0, {"upper_arm_l": (0, -36, 58), "forearm_l": (0, 0, 48),
             "upper_arm_r": (0, 62, -24), "forearm_r": (0, 0, -54),
             "chest": (-6, 0, -6), "head": (4, 0, 0)}),
        (22, {"upper_arm_l": (0, -34, 60), "forearm_l": (0, 0, 50),
              "upper_arm_r": (0, 64, -26), "forearm_r": (0, 0, -52),
              "chest": (-4, 0, -4), "head": (2, 0, 0)}),
        (45, {"upper_arm_l": (0, -36, 58), "forearm_l": (0, 0, 48),
              "upper_arm_r": (0, 62, -24), "forearm_r": (0, 0, -54),
              "chest": (-6, 0, -6), "head": (4, 0, 0)}),
    ])

    add("hit", 14, False, [
        (0, {}),
        (4, {"chest": (-18, 0, 8), "spine": (-10, 0, 6), "head": (16, 0, -8),
             "upper_arm_l": (0, -58, 18), "upper_arm_r": (0, 58, -18)}),
        (14, {}),
    ])

    add("death", 40, False, [
        (0, {}),
        (8, {"root": (-18, 0, 0), "chest": (-18, 0, 8), "head": (14, 0, 0),
             "upper_arm_l": (0, -48, 24), "upper_arm_r": (0, 48, -24)}),
        (24, {"root": (-82, 0, 0), "chest": (-8, 0, 0), "head": (8, 0, 0),
              "upper_arm_l": (0, -20, 44), "upper_arm_r": (0, 20, -44)}),
        (40, {"root": (-90, 0, 0), "upper_arm_l": (0, -14, 52),
              "upper_arm_r": (0, 14, -52)}),
    ])

    add("aim", 30, True, [
        (0, {"upper_arm_r": (0, 34, -58), "forearm_r": (0, 0, -38),
             "upper_arm_l": (0, -50, 28), "chest": (0, 0, -10), "head": (0, 0, 4)}),
        (15, {"upper_arm_r": (0, 30, -64), "forearm_r": (0, 0, -36),
              "upper_arm_l": (0, -48, 30), "chest": (0, 0, -12), "head": (0, 0, 5)}),
        (30, {"upper_arm_r": (0, 34, -58), "forearm_r": (0, 0, -38),
              "upper_arm_l": (0, -50, 28), "chest": (0, 0, -10), "head": (0, 0, 4)}),
    ])

    add("throw", 16, False, [
        (0, {}),
        (6, {"upper_arm_r": (0, 18, 52), "forearm_r": (0, 0, -66),
             "chest": (0, 0, 16), "spine": (0, 0, 8)}),
        (10, {"upper_arm_r": (0, 80, -50), "forearm_r": (0, 0, -10),
              "chest": (0, 0, -18), "spine": (4, 0, -8)}),
        (16, {}),
    ])

    add("kick", 16, False, [
        (0, {}),
        (6, {"thigh_r": (-58, 0, 0), "shin_r": (22, 0, 0),
             "chest": (-10, 0, 0), "upper_arm_l": (0, -54, 24),
             "upper_arm_r": (0, 54, -24)}),
        (11, {"thigh_r": (-72, 0, 0), "shin_r": (4, 0, 0),
              "chest": (-16, 0, 0)}),
        (16, {}),
    ])

    add("dash", 12, False, [
        (0, {"chest": (18, 0, 0), "spine": (10, 0, 0),
             "upper_arm_l": (0, -54, 34), "upper_arm_r": (0, 54, -34)}),
        (6, {"chest": (24, 0, 0), "spine": (14, 0, 0),
             "thigh_l": (-18, 0, 0), "thigh_r": (26, 0, 0)}),
        (12, {}),
    ])

    return clips


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main():
    scene, coll = clear_export_scene()

    mat = bpy.data.materials.get(MAT_NAME)
    if not mat:
        mat = bpy.data.materials.new(MAT_NAME)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Roughness"].default_value = 0.75

    arm = add_armature(coll)

    # body variants
    body_objs = []
    for variant, (prefixes, excludes) in BODY_GROUPS.items():
        sources = pick_sources(prefixes, excludes)
        if not sources:
            log("missing body", variant)
            continue
        obj = build_combined("body_" + variant, sources,
                             lambda part, co: weights_for_vertex(part, co), coll, mat)
        mn, mx = world_bbox([v.co for v in obj.data.vertices])
        obj.data.transform(Matrix.Translation((-(mn.x + mx.x) * 0.5,
                                               -(mn.y + mx.y) * 0.5,
                                               -mn.z)))
        attach_armature(obj, arm)
        body_objs.append(obj)
        log("body", variant, len(obj.data.vertices), "verts")

    # equipment from template scene
    for name, spec in EQUIPMENT.items():
        prefixes, bone, kind = spec[0], spec[1], spec[2]
        excludes = spec[3] if len(spec) > 3 else []
        sources = pick_sources(prefixes, excludes)
        if not sources:
            log("missing equipment", name)
            continue
        obj = build_combined(name, sources, lambda part, co, b=bone: {b: 1.0}, coll, mat)
        if kind == "weapon":
            place_weapon(obj, name in ("weapon_spear", "weapon_harpoon"))
        elif kind == "shield":
            place_shield(obj)
        else:
            place_helmet(obj)
        attach_armature(obj, arm)
        log("equipment", name, len(obj.data.vertices), "verts")

    # generated equipment
    before = set(o.name for o in coll.objects)
    make_generated_equipment(coll, mat)
    for obj in coll.objects:
        if obj.name not in before and obj.type == "MESH":
            attach_armature(obj, arm)

    build_animations(arm)

    # ensure the export scene is active and select everything
    bpy.context.window.scene = scene
    for obj in coll.objects:
        obj.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    bpy.ops.export_scene.gltf(
        filepath=GLB_PATH,
        export_format="GLB",
        use_selection=True,
        use_active_scene=True,
        export_apply=False,
        export_yup=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_anim_single_armature=True,
        export_force_sampling=True,
        export_bake_animation=True,
        export_optimize_animation_size=False,
        export_skins=True,
        export_def_bones=False,
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_active_vertex_color_when_no_material=True,
        export_normals=True,
        export_tangents=False,
        export_texcoords=False,
        export_materials="EXPORT",
        export_cameras=False,
        export_lights=False,
    )

    summary = {
        "glb": GLB_PATH,
        "blend": BLEND_PATH,
        "bodies": [o.name for o in body_objs],
        "equipment": sorted(o.name for o in coll.objects if o.type == "MESH" and not o.name.startswith("body_")),
        "actions": sorted(a.name for a in bpy.data.actions if a.name in {
            "idle", "walk", "run", "attack_1", "attack_2", "attack_3", "attack_heavy",
            "block", "hit", "death", "aim", "throw", "kick", "dash"
        }),
        "bones": [b[0] for b in BONES],
    }
    log(json.dumps(summary))


main()
