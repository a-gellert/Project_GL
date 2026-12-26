"""Следы клинка: assets/models/fx/trails.glb, меш trail_<клип> на каждый удар.

position — точка рукояти, normal — направление клинка, color.r — время клипа
(0..1, то же, что cursor), color.g — доля длины клинка. Треугольники в таком
виде вырождены (их разворачивает вершинный шейдер), поэтому GLB пишется
напрямую, без Blender.
"""

import json
import struct

from mathutils import Vector

from gl_anims import FPS, mat_lerp, BONES
from gl_common import b2g

CLIPS = ["%s_%s" % (f, d) for f in ("1h", "2h", "dual") for d in ("right", "left", "over", "thrust")] + \
        ["2h_spin", "1h_jump"]


def samples(rig, frames, t0, t1, slot):
    out = []
    n = max(4, int((t1 - t0) * 90) + 1)
    for i in range(n):
        t = t0 + (t1 - t0) * i / (n - 1)
        x = t * FPS
        i0 = min(int(x), len(frames) - 1)
        i1 = min(i0 + 1, len(frames) - 1)
        f = {b: mat_lerp(frames[i0][b], frames[i1][b], x - i0) for b in BONES}
        m = rig.fk(f)[slot]
        d = (m.to_3x3() @ rig.rest[slot].to_3x3().inverted() @ Vector((0, -1, 0))).normalized()
        out.append((t, b2g(m.translation), b2g(d)))
    return out


def write_glb(filepath, meshes):
    """meshes = [(имя, [pos], [normal], [color4], [индексы])]."""
    blob = bytearray()
    gltf = {"asset": {"version": "2.0", "generator": "gl_trails"}, "scene": 0, "scenes": [{"nodes": []}],
            "nodes": [], "meshes": [], "accessors": [], "bufferViews": [], "materials": [{"name": "M_trail"}]}

    def add(data, ctype, type_, count, extra=None):
        while len(blob) % 4:
            blob.append(0)
        gltf["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        blob.extend(data)
        a = {"bufferView": len(gltf["bufferViews"]) - 1, "componentType": ctype, "type": type_, "count": count}
        a.update(extra or {})
        gltf["accessors"].append(a)
        return len(gltf["accessors"]) - 1

    for name, pos, nrm, col, idx in meshes:
        fl = lambda rows: b"".join(struct.pack("<%df" % len(r), *r) for r in rows)
        attrs = {
            "POSITION": add(fl(pos), 5126, "VEC3", len(pos), {"min": [min(p[i] for p in pos) for i in range(3)],
                                                            "max": [max(p[i] for p in pos) for i in range(3)]}),
            "NORMAL": add(fl(nrm), 5126, "VEC3", len(nrm)),
            "COLOR_0": add(fl(col), 5126, "VEC4", len(col)),
        }
        ia = add(struct.pack("<%dH" % len(idx), *idx), 5123, "SCALAR", len(idx))
        gltf["meshes"].append({"name": name, "primitives": [{"attributes": attrs, "indices": ia, "material": 0}]})
        gltf["nodes"].append({"name": name, "mesh": len(gltf["meshes"]) - 1})
        gltf["scenes"][0]["nodes"].append(len(gltf["nodes"]) - 1)
    while len(blob) % 4:
        blob.append(0)
    gltf["buffers"] = [{"byteLength": len(blob)}]
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(filepath, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def build(rig, clips, filepath):
    meshes = []
    for name in CLIPS:
        frames, meta = clips[name]
        dur = (len(frames) - 1) / FPS
        t0 = max(0.0, meta["hit"] - 0.08)
        t1 = min(dur, meta["hit_end"] + 0.04)
        slots = ["handslot.r"]
        if name == "dual_left":
            slots = ["handslot.l"]
        elif name in ("dual_over", "dual_thrust"):
            slots = ["handslot.r", "handslot.l"]
        pos, nrm, col, idx = [], [], [], []
        for slot in slots:
            s = samples(rig, frames, t0, t1, slot)
            base = len(pos)
            for t, p, d in s:
                for g in (0.35, 1.0):
                    pos.append(tuple(p))
                    nrm.append(tuple(d))
                    col.append((t / dur, g, 1.0, 1.0))
            for i in range(len(s) - 1):
                a = base + i * 2
                idx += [a, a + 1, a + 3, a, a + 3, a + 2]
        meshes.append(("trail_" + name, pos, nrm, col, idx))
    write_glb(filepath, meshes)
