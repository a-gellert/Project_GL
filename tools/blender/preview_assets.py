# Quick visual QA render of the generated GLB kit.
# blender --background --factory-startup --python tools/blender/preview_assets.py
import bpy, math, os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GEN = os.path.join(ROOT, "assets", "models", "generated")
OUT = os.path.join(ROOT, "assets", "references", "renders")
os.makedirs(OUT, exist_ok=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x = 1200
    sc.render.resolution_y = 900
    sc.render.film_transparent = False
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.09, 0.10, 0.12, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.world = world

def light():
    d = bpy.data.lights.new("sun", 'SUN')
    d.energy = 3.0
    o = bpy.data.objects.new("sun", d)
    bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = (0.7, 0.2, 0.8)
    a = bpy.data.lights.new("fill", 'AREA')
    a.energy = 500
    a.size = 8
    o2 = bpy.data.objects.new("fill", a)
    bpy.context.scene.collection.objects.link(o2)
    o2.location = (-4, -4, 6)
    o2.rotation_euler = (0.8, 0, -0.6)

def ground():
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    p = bpy.context.object
    m = bpy.data.materials.new("g"); m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.43, 0.31, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    p.data.materials.append(m)

def cam(loc, look, ortho=None):
    c = bpy.data.cameras.new("c")
    o = bpy.data.objects.new("c", c)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    d = Vector(look) - Vector(loc)
    o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.camera = o
    if ortho:
        c.type = 'ORTHO'; c.ortho_scale = ortho
    return o

def imp(name, loc=(0, 0, 0), rot=(0, 0, 0), scale=1):
    bpy.ops.import_scene.gltf(filepath=os.path.join(GEN, name + ".glb"))
    objs = [o for o in bpy.context.selected_objects if o.type == 'MESH']
    for o in objs:
        o.location = Vector(loc) + o.location
        o.rotation_euler = rot
        o.scale = (scale, scale, scale)
    return objs

def render(path, res=(1200, 900)):
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = res
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

# 1. assembled character
reset(); light(); ground()
imp("char_torso", (0, 0, 1.18))
imp("char_head", (0, 0, 1.74))
imp("helm_welding", (0, 0, 1.86))
imp("char_belt", (0, 0, 0.86))
imp("char_leg", (-0.14, 0, 0.82))
imp("char_leg", (0.14, 0, 0.82))
imp("char_arm", (0.38, 0, 1.42))
imp("char_arm", (-0.38, 0, 1.42))
imp("char_pad", (0.36, 0, 1.50))
imp("char_pad", (-0.36, 0, 1.50))
imp("weapon_machete", (0.38, 0.55, 1.42))
imp("shield_stop", (-0.38, 0.60, 1.42), rot=(math.pi / 2, 0, 0))
cam((3.5, -6.5, 2.6), (0, 0, 1.1), ortho=4.4)
render(os.path.join(OUT, "char_kit.png"))

# 2. weapons & shields
reset(); light(); ground()
weapons = ["weapon_pipe", "weapon_machete", "weapon_bat", "weapon_saw",
           "weapon_shiv", "weapon_claw", "weapon_hammer", "weapon_crossbow"]
for i, n in enumerate(weapons):
    imp(n, ((i % 4 - 1.5) * 1.5, (i // 4) * 1.6 - 0.8, 0.3), rot=(0, 0, 0))
for i, n in enumerate(["shield_stop", "shield_manhole", "shield_door", "shield_round"]):
    imp(n, ((i - 1.5) * 1.5, 2.2, 0.7), rot=(0, 0, 0))
cam((0, -7.5, 4.2), (0, 0.4, 0.3), ortho=8)
render(os.path.join(OUT, "weapons_kit.png"))

# 3. environment kit
reset(); light(); ground()
env = ["env_wall", "env_stand", "env_gate", "env_barrel", "env_block",
       "env_rock", "env_tire", "env_spike", "env_torch", "env_statue",
       "env_scrap_pile"]
for i, n in enumerate(env):
    imp(n, ((i % 6 - 2.5) * 3.4, (i // 6) * 5.5 - 2.5, 0), scale=1.2)
cam((0, -18, 11), (0, 1, 1.5), ortho=23)
render(os.path.join(OUT, "env_kit.png"), (1200, 900))

# 4. camp kit (two rows so tall pieces never hide the small props)
reset(); light(); ground()
back = ["camp_banner", "camp_forge", "camp_tent", "camp_ring"]
front = ["camp_crate", "camp_rack", "camp_firewood", "camp_dummy"]
for i, n in enumerate(back):
    imp(n, ((i - 1.5) * 6.2, 4.6, 0), scale=1.1)
for i, n in enumerate(front):
    imp(n, ((i - 1.5) * 6.2, -4.2, 0), scale=1.1)
cam((0, -21, 15), (0, 0.2, 1.4), ortho=27)
render(os.path.join(OUT, "camp_kit.png"))
print("renders ->", OUT)
