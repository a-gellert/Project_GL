#!/usr/bin/env python3
"""Generate entities/character/character.collection for the skinned
Shieldwall character model.

The character is now one model component (assets/models/shieldwall/character.go)
with all body/weapon/shield/helmet/back variants baked into one GLB.  The
collection keeps the same root/shadow contract used by
modules/character_builder.lua.  Run: python tools/gen_character_collection.py
"""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "entities", "character", "character.collection")


def v3(name, x, y, z):
    return f"  {name} {{\n    x: {x}\n    y: {y}\n    z: {z}\n  }}\n"


def main():
    out = 'name: "character"\n'
    out += "embedded_instances {\n  id: \"root\"\n"
    for child in ("shadow_soft", "shadow", "model"):
        out += f'  children: "{child}"\n'
    out += '  data: ""\n' + v3("position", 0, 0, 0) + v3("scale3", 1, 1, 1) + "}\n"

    out += "instances {\n  id: \"shadow_soft\"\n"
    out += '  prototype: "/assets/models/generated/char_shadow.go"\n'
    out += v3("position", 0, 0.012, 0) + v3("scale3", 1.75, 1, 2.15) + "}\n"

    out += "instances {\n  id: \"shadow\"\n"
    out += '  prototype: "/assets/models/generated/char_shadow.go"\n'
    out += v3("position", 0, 0.024, 0) + v3("scale3", 1.12, 1, 1.46) + "}\n"

    out += "instances {\n  id: \"model\"\n"
    out += '  prototype: "/assets/models/shieldwall/character.go"\n'
    # The Blender characters face -Y; glTF turns that into +Z.  Rotate the
    # model 180 degrees so it matches the game's face=0 -> -Z convention.
    out += "  rotation {\n    x: 0\n    y: 1\n    z: 0\n    w: 0\n  }\n"
    out += v3("position", 0, 0, 0) + v3("scale3", 1, 1, 1) + "}\n"

    out += "scale_along_z: 1\n"
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(out)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
