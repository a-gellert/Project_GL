"""Боец целиком: скелет, клипы, все детали.

  blender --background --factory-startup --python tools/blender/gl_fighter.py
      [-- --no-anims] [--blend=путь.blend]

Пишет assets/models/fighter/fighter.glb, fighter_anims.glb, fighter.model,
fighter.go, data/gen/anim_meta.lua, data/gen/fighter_parts.lua.
"""

import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import bpy

import gl_anims
import gl_armor
import gl_body
import gl_trails
import gl_weapons
from gl_common import Geo, V, bake_ao, export_glb, glb_stats, lua_value, make_object, path, vc_material

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

ALL = {}
ALL.update(gl_body.BODY_PARTS)
ALL.update(gl_armor.ARMOR_PARTS)
ALL.update(gl_weapons.WEAPON_PARTS)


def occluders(name, geos):
    head, up, low = geos["head"], geos["body_upper"], geos["body_lower"]
    if name == "body_upper":
        return [head], None
    if name == "body_lower":
        return [], 0.0
    if name == "head":
        return [up], None
    if name.startswith(("face", "hair", "beard", "helm")):
        return [head], None
    if name.startswith(("torso", "back", "arm")):
        return [up], None
    if name.startswith(("legs", "boots")):
        return [low], 0.0
    return [], None


def main():
    t0 = time.time()
    arm, src = gl_anims.load_source()
    rig = gl_anims.Rig(arm)
    mat = vc_material("M_fighter")
    geos = {n: f() for n, f in ALL.items()}
    objects = []
    for name, g in geos.items():
        occ, ground = occluders(name, geos)
        strength = 0.55 if name.startswith(("face", "w_", "s_")) else 0.68
        ao = bake_ao(g, occ, dist=0.20, strength=strength, ground=ground)
        ob = make_object(name, g, ao=ao, arm=arm, mat=mat)
        objects.append(ob)
    print("[gl] meshes %d, %.1fs" % (len(objects), time.time() - t0))
    out = path("assets", "models", "fighter", "fighter.glb")
    export_glb(out, [arm] + objects, animations=False)

    if "--no-anims" not in ARGS:
        clips = gl_anims.build(rig, src)
        meta = gl_anims.meta_of(rig, clips)
        gl_anims.make_actions(arm, clips)
        # маленький треугольник, чтобы у файла клипов был скин
        g = Geo()
        g.v = [V(0, 0.5, 0), V(0.001, 0.5, 0), V(0, 0.501, 0)]
        g.f = [((0, 1, 2), (1, 1, 1), 7)]
        g.weight("hips")
        dummy = make_object("skin_stub", g, arm=arm, mat=mat)
        export_glb(path("assets", "models", "fighter", "fighter_anims.glb"), [arm, dummy], animations=True)
        bpy.data.objects.remove(dummy)
        with open(path("data", "gen", "anim_meta.lua"), "w", encoding="utf-8", newline="\n") as f:
            f.write("-- создано tools/blender/gl_fighter.py, не править руками\nreturn {\n")
            for name in sorted(meta):
                f.write('  ["%s"] = %s,\n' % (name, lua_value(meta[name])))
            f.write("}\n")
        gl_trails.build(rig, clips, path("assets", "models", "fx", "trails.glb"))
        print("[gl] clips %d, %.1fs" % (len(clips), time.time() - t0))

    stats = glb_stats(out)
    total = sum(v[0] for v in stats.values())
    print("[gl] parts:", len(stats), "tris total", total)
    for n in sorted(stats):
        print("[gl]   %-18s %5d %s" % (n, stats[n][0], "" if stats[n][1] == 1 else "PRIMS=%d" % stats[n][1]))
    with open(path("data", "gen", "fighter_parts.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("-- создано tools/blender/gl_fighter.py: меши fighter.glb и их треугольники\nreturn {\n")
        for n in sorted(stats):
            f.write("  %s = %d,\n" % (n, stats[n][0]))
        f.write("}\n")
    for a in ARGS:
        if a.startswith("--blend="):
            bpy.ops.wm.save_as_mainfile(filepath=a[8:])
    print("[gl] done %.1fs" % (time.time() - t0))


main()
