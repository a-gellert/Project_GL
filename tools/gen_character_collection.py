#!/usr/bin/env python3
"""Generate entities/character/character.collection from the procedural asset kit.

The collection keeps the same socket contract used by modules/character_builder.lua:
root / leg_l / leg_r / arm_r / arm_l / head / helmet / back + variant slots.
Run: python tools/gen_character_collection.py
"""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "entities", "character", "character.collection")
GO = "/assets/models/generated/{}.go"

BODY = {
    "shadow": ("char_shadow", (0, 0.02, 0)),
    "leg_l_mesh": ("char_leg", (0, 0, 0)),
    "leg_r_mesh": ("char_leg", (0, 0, 0)),
    "torso": ("char_torso", (0, 0, 0)),
    "belt": ("char_belt", (0, 0, 0)),
    "head": ("char_head", (0, 0, 0)),
    "pad_l": ("char_pad", (0, 0, 0)),
    "pad_r": ("char_pad", (0, 0, 0)),
    "arm_r_mesh": ("char_arm", (0, 0, 0)),
    "arm_l_mesh": ("char_arm", (0, 0, 0)),
}

WEAPONS = [
    "weapon_pipe", "weapon_machete", "weapon_bat", "weapon_saw",
    "weapon_shiv", "weapon_claw", "weapon_hammer",
]
SHIELDS = ["shield_stop", "shield_manhole", "shield_door", "shield_round"]
HELMETS = ["helm_goggles", "helm_centurion", "helm_welding"]
BACKS = ["back_quiver", "back_pack"]


def v3(name, x, y, z):
    return f"  {name} {{\n    x: {x}\n    y: {y}\n    z: {z}\n  }}\n"


def inst(name, asset, pos=(0, 0, 0), scale=(1, 1, 1), children=None):
    children = children or []
    s = f'instances {{\n  id: "{name}"\n  prototype: "{GO.format(asset)}"\n'
    for c in children:
        s += f'  children: "{c}"\n'
    s += v3("position", *pos) + v3("scale3", *scale) + "}\n"
    return s


def pivot(name, pos=(0, 0, 0), children=None, scale=(1, 1, 1)):
    children = children or []
    s = f'embedded_instances {{\n  id: "{name}"\n'
    for c in children:
        s += f'  children: "{c}"\n'
    s += '  data: ""\n' + v3("position", *pos) + v3("scale3", *scale) + "}\n"
    return s


def main():
    out = 'name: "character"\n'
    root_children = ["shadow", "leg_l", "leg_r", "torso", "belt", "head", "pad_l", "pad_r",
                     "back", "arm_r", "arm_l"]
    out += pivot("root", (0, 0, 0), root_children)

    out += inst("shadow", "char_shadow", (0, 0.02, 0))
    out += pivot("leg_l", (-0.14, 0.82, 0), ["leg_l_mesh"])
    out += inst("leg_l_mesh", "char_leg")
    out += pivot("leg_r", (0.14, 0.82, 0), ["leg_r_mesh"])
    out += inst("leg_r_mesh", "char_leg")
    out += inst("torso", "char_torso", (0, 1.18, 0))
    out += inst("belt", "char_belt", (0, 0.86, 0))
    out += inst("head", "char_head", (0, 1.74, 0), children=["helmet"])
    out += pivot("helmet", (0, 0.12, 0), HELMETS)
    for h in HELMETS:
        out += inst(h, h, (0, 0, 0))
    out += inst("pad_l", "char_pad", (-0.36, 1.5, 0))
    out += inst("pad_r", "char_pad", (0.36, 1.5, 0))
    out += pivot("back", (0, 1.25, 0.24), BACKS)
    for b in BACKS:
        out += inst(b, b, (0, 0, 0))

    out += pivot("arm_r", (0.38, 1.42, 0), ["arm_r_mesh"] + WEAPONS)
    out += inst("arm_r_mesh", "char_arm")
    for w in WEAPONS:
        out += inst(w, w, (0, 0, -0.55))

    out += pivot("arm_l", (-0.38, 1.42, 0), ["arm_l_mesh"] + SHIELDS)
    out += inst("arm_l_mesh", "char_arm")
    for s in SHIELDS:
        out += inst(s, s, (0, 0, -0.55))

    out += "scale_along_z: 1\n"
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(out)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
