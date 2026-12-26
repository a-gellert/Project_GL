"""Клипы бойца: переработка анимаций KayKit (CC0) и удары/стойки, собранные
по ключевым позам через обратную кинематику.

Кадр клипа = {кость: basis-матрица}. Частота 24 кадра в секунду.
"""

import math

import bpy
from mathutils import Matrix, Quaternion, Vector

from gl_common import SRC, V, b2g, clamp, g2b, lerp, smooth

FPS = 24
BONES = ["root", "hips", "spine", "chest", "head"]
for _s in (".l", ".r"):
    BONES += [b + _s for b in ("upperarm", "lowerarm", "wrist", "hand", "handslot", "upperleg", "lowerleg",
                               "foot", "toes")]


class Rig:
    def __init__(self, arm):
        self.arm = arm
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.parent = {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}
        self.order = []

        def walk(b):
            self.order.append(b.name)
            for c in b.children:
                walk(c)
        for b in arm.data.bones:
            if not b.parent:
                walk(b)

    def fk(self, frame):
        out = {}
        for n in self.order:
            p = self.parent[n]
            basis = frame.get(n, Matrix())
            if p is None:
                out[n] = self.rest[n] @ basis
            else:
                out[n] = out[p] @ self.rest[p].inverted() @ self.rest[n] @ basis
        return out

    def pos(self, n):
        return self.rest[n].translation.copy()


# --------------------------------------------------------------------------
# источник
# --------------------------------------------------------------------------

def load_source():
    """Импортирует KayKit, возвращает (арматура, {имя: [кадры]}). Служебные
    кости и меши удаляются."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SRC + "/kaykit_skeletons_warrior.glb")
    scene = bpy.context.scene
    scene.render.fps = FPS
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    if not arm.animation_data:
        arm.animation_data_create()
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
    clips = {}
    for a in list(bpy.data.actions):
        arm.animation_data.action = a
        if len(a.slots):
            arm.animation_data.action_slot = a.slots[0]
        for pb in arm.pose.bones:
            pb.matrix_basis = Matrix()
        s, e = a.frame_range
        frames = []
        for f in range(int(round(s)), max(int(round(e)), int(round(s))) + 1):
            scene.frame_set(f)
            frames.append({n: arm.pose.bones[n].matrix_basis.copy() for n in BONES})
        clips[a.name] = frames
    arm.animation_data_clear()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for o in list(bpy.data.objects):
        if o is not arm:
            bpy.data.objects.remove(o)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for d in list(coll):
            coll.remove(d)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix()
        pb.custom_shape = None
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for b in list(arm.data.edit_bones):
        if b.name not in BONES:
            arm.data.edit_bones.remove(b)
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.name = "Rig"
    arm.data.name = "Rig"
    return arm, clips


def mat_lerp(a, b, t):
    la, qa, _ = a.decompose()
    lb, qb, _ = b.decompose()
    return Matrix.LocRotScale(la.lerp(lb, t), qa.slerp(qb, t), None)


def retime(frames, dur=None, start=0, end=None):
    """Отрезок исходного клипа [start, end] (кадры), растянутый на dur секунд."""
    end = len(frames) - 1 if end is None else min(end, len(frames) - 1)
    if dur is None:
        dur = (end - start) / FPS
    n = max(2, int(round(dur * FPS)) + 1)
    out = []
    for i in range(n):
        x = start + (end - start) * i / (n - 1)
        i0 = int(x)
        i1 = min(i0 + 1, len(frames) - 1)
        t = x - i0
        out.append({b: mat_lerp(frames[i0][b], frames[i1][b], t) for b in BONES})
    return out


def shift_hips(rig, frame, delta):
    """Сдвиг таза в модельных координатах (Blender)."""
    n = "hips"
    par = rig.rest["root"] @ frame["root"]
    m = par @ rig.rest["root"].inverted() @ rig.rest[n] @ frame[n]
    m2 = Matrix.Translation(delta) @ m
    frame[n] = (par @ rig.rest["root"].inverted() @ rig.rest[n]).inverted() @ m2


def rotate_bone(rig, frame, name, rot):
    """Поворачивает кость вокруг её начала в модельных осях."""
    pose = rig.fk(frame)
    p = rig.parent[name]
    base = pose[p] @ rig.rest[p].inverted() @ rig.rest[name]
    m = pose[name]
    t = m.translation
    m2 = Matrix.Translation(t) @ rot @ Matrix.Translation(-t) @ m
    frame[name] = base.inverted() @ m2


def ground(rig, frames, strict=True):
    """Ступни и тело не уходят под пол."""
    for f in frames:
        pose = rig.fk(f)
        low = 10.0
        for b in ("toes.l", "toes.r", "foot.l", "foot.r"):
            low = min(low, pose[b].translation.z - 0.026)
        # голова и спина у лежащих
        head_c = pose["head"] @ rig.rest["head"].inverted() @ Vector((0, 0, 1.53))
        low = min(low, head_c.z - 0.27)
        low = min(low, pose["chest"].translation.z - 0.20, pose["hips"].translation.z - 0.17)
        for b in ("hand.l", "hand.r"):
            low = min(low, pose[b].translation.z - 0.07)
        if low < -0.005:
            shift_hips(rig, f, Vector((0, 0, -low)))


def drop_drift(rig, frames, axes=(0, 1)):
    """Убирает горизонтальный дрейф таза относительно первого кадра."""
    base = rig.fk(frames[0])["hips"].translation.copy()
    for f in frames:
        h = rig.fk(f)["hips"].translation
        d = Vector((0, 0, 0))
        for a in axes:
            d[a] = base[a] - h[a]
        shift_hips(rig, f, d)


def limit_drift(rig, frames, radius):
    """Сжимает горизонтальный уход таза до radius метров."""
    base = rig.fk(frames[0])["hips"].translation.copy()
    far = max((rig.fk(f)["hips"].translation - base).to_2d().length for f in frames)
    if far <= radius:
        return
    k = radius / far
    for f in frames:
        h = rig.fk(f)["hips"].translation
        shift_hips(rig, f, Vector(((base.x - h.x) * (1 - k), (base.y - h.y) * (1 - k), 0)))


# --------------------------------------------------------------------------
# позы
# --------------------------------------------------------------------------

def sph(az, el):
    a, e = math.radians(az), math.radians(el)
    return V(math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))


def frame_of(x, p):
    x = x.normalized()
    y = p - x * p.dot(x)
    if y.length < 1e-4:
        y = Vector((0, 0, 1)) - x * x.z
        if y.length < 1e-4:
            y = Vector((0, 1, 0)) - x * x.y
    y.normalize()
    z = x.cross(y)
    return Matrix(((x.x, y.x, z.x), (x.y, y.y, z.y), (x.z, y.z, z.z)))


def two_bone(S, T, l1, l2, pole):
    d = T - S
    dist = clamp(d.length, abs(l1 - l2) + 0.012, l1 + l2 - 0.0015)
    u = d.normalized()
    pp = pole - u * pole.dot(u)
    pp.normalize()
    ca = clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
    sa = math.sqrt(1 - ca * ca)
    E = S + u * (l1 * ca) + pp * (l1 * sa)
    return E, S + u * dist


class Poser:
    def __init__(self, rig):
        self.rig = rig

    def set(self, frame, pose, name, D, pos=None):
        """Кость получает поворот D (дельта от покоя) в модельных осях."""
        rig = self.rig
        p = rig.parent[name]
        base = pose[p] @ rig.rest[p].inverted() @ rig.rest[name] if p else rig.rest[name]
        loc = base.translation if pos is None else pos
        m = Matrix.Translation(loc) @ (D @ rig.rest[name].to_3x3()).to_4x4()
        frame[name] = base.inverted() @ m
        pose[name] = m
        return m

    def head_of(self, pose, name):
        rig = self.rig
        p = rig.parent[name]
        return (pose[p] @ rig.rest[p].inverted() @ rig.rest[name]).translation

    def arm(self, frame, pose, s, target, blade, edge, pole, shield=False):
        rig = self.rig
        up, lo, wr, hd, sl = [b + s for b in ("upperarm", "lowerarm", "wrist", "hand", "handslot")]
        S = self.head_of(pose, up)
        l1 = (rig.pos(lo) - rig.pos(up)).length
        l2 = (rig.pos(wr) - rig.pos(lo)).length
        hold = (rig.pos(sl) - rig.pos(wr))
        f = (target - S).normalized()
        for _ in range(3):
            W = target - f * hold.length
            E, W2 = two_bone(S, W, l1, l2, pole)
            f = (W2 - E).normalized()
        back = Vector((0, 1, 0))
        Du = frame_of(E - S, pole) @ frame_of(rig.pos(lo) - rig.pos(up), back).inverted()
        Dl = frame_of(W2 - E, pole) @ frame_of(rig.pos(wr) - rig.pos(lo), back).inverted()
        self.set(frame, pose, up, Du)
        self.set(frame, pose, lo, Dl)
        self.set(frame, pose, wr, Dl)
        self.set(frame, pose, hd, Dl)
        if shield:
            # лицо щита (+Z покоя) -> blade, верх (-Y покоя) -> вверх
            fwd = blade.normalized()
            upv = Vector((0, 0, 1)) - fwd * fwd.z
            upv.normalize()
            rest = frame_of(Vector((0, 0, 1)), Vector((0, -1, 0)))
            Ds = frame_of(fwd, upv) @ rest.inverted()
        else:
            Ds = frame_of(blade, edge) @ frame_of(Vector((0, -1, 0)), Vector((1, 0, 0))).inverted()
        self.set(frame, pose, sl, Ds)

    def leg(self, frame, pose, s, ankle, yaw):
        rig = self.rig
        up, lo, ft, to = [b + s for b in ("upperleg", "lowerleg", "foot", "toes")]
        S = self.head_of(pose, up)
        l1 = (rig.pos(lo) - rig.pos(up)).length
        l2 = (rig.pos(ft) - rig.pos(lo)).length
        pole = Matrix.Rotation(yaw, 3, "Z") @ Vector((0, -1, 0))
        E, A = two_bone(S, ankle, l1, l2, pole)
        fwd = Vector((0, -1, 0))
        Du = frame_of(E - S, pole) @ frame_of(rig.pos(lo) - rig.pos(up), fwd).inverted()
        Dl = frame_of(A - E, pole) @ frame_of(rig.pos(ft) - rig.pos(lo), fwd).inverted()
        self.set(frame, pose, up, Du)
        self.set(frame, pose, lo, Dl)
        Df = Matrix.Rotation(yaw, 3, "Z")
        self.set(frame, pose, ft, Df)
        self.set(frame, pose, to, Df)

    def build(self, p):
        """p: словарь параметров позы (игровые координаты)."""
        rig = self.rig
        frame = {n: Matrix() for n in BONES}
        pose = {"root": rig.rest["root"].copy()}
        hx, hy, hz = p["hips"]
        hyaw = math.radians(p["hyaw"])
        tw = math.radians(p["twist"])
        lean = math.radians(p["lean"])
        roll = math.radians(p.get("roll", 0.0))

        def D(yaw, pitch=0.0, r=0.0):
            return (Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(pitch, 3, "X") @ Matrix.Rotation(r, 3, "Y"))

        self.set(frame, pose, "hips", D(hyaw), rig.pos("hips") + g2b((hx, hy, hz)))
        self.set(frame, pose, "spine", D(hyaw + tw * 0.45, lean * 0.55, roll * 0.5))
        self.set(frame, pose, "chest", D(hyaw + tw, lean, roll))
        self.set(frame, pose, "head", D((hyaw + tw) * p.get("look", 0.22), lean * 0.25, roll * 0.3))

        off = V(hx, 0, hz)
        base_y = hy

        def hand_target(spec):
            az, r, h = spec
            a = math.radians(az)
            return g2b(V(math.sin(a) * r, h + base_y * 0.6, math.cos(a) * r) + off)

        rh = hand_target(p["rh"])
        rb = sph(*p["rb"])
        re = V(*p.get("re", (0.0, -1.0, 0.3)))
        two = p.get("two", 0.0)
        if two:
            lh = rh + g2b(rb) * two
        else:
            lh = hand_target(p["lh"])
        poles = p.get("pole", ((-0.75, -0.55, -0.35), (0.75, -0.55, -0.35)))
        self.arm(frame, pose, ".r", rh, g2b(rb), g2b(re), g2b(poles[0]))
        if p.get("shield", 0):
            self.arm(frame, pose, ".l", lh, g2b(sph(*p["lb"])), None, g2b(poles[1]), shield=True)
        else:
            lb = sph(*p["lb"]) if not two else rb
            self.arm(frame, pose, ".l", lh, g2b(lb), g2b(V(*p.get("le", (0.0, -1.0, 0.3)))), g2b(poles[1]))

        for s, key in ((".l", "fl"), (".r", "fr")):
            x, z, lift, yaw = p[key]
            ankle = rig.pos("foot" + s) + g2b((0, lift, z))
            ankle.x = x
            self.leg(frame, pose, s, ankle, math.radians(yaw))
        return frame


def mix(a, b, t):
    out = {}
    for k in set(a) | set(b):
        x, y = a.get(k, b.get(k)), b.get(k, a.get(k))
        if isinstance(x, (int, float)):
            out[k] = lerp(x, y, t)
        elif isinstance(x[0], (int, float)):
            out[k] = tuple(lerp(i, j, t) for i, j in zip(x, y))
        else:
            out[k] = x if t < 0.5 else y
    return out


EASE = {
    "lin": lambda t: t,
    "io": smooth,
    "in": lambda t: t * t,
    "in2": lambda t: t ** 1.6,
    "out": lambda t: 1 - (1 - t) ** 2,
}


def keyed(poser, keys, breathe=0.0):
    """keys = [(время, поза, ease)] → кадры."""
    dur = keys[-1][0]
    n = int(round(dur * FPS)) + 1
    frames = []
    for i in range(n):
        t = i / FPS if i < n - 1 else dur
        k = 0
        while k < len(keys) - 2 and t > keys[k + 1][0]:
            k += 1
        t0, a, _ = keys[k]
        t1, b, ease = keys[k + 1]
        u = clamp((t - t0) / max(t1 - t0, 1e-6))
        p = mix(a, b, EASE[ease](u))
        if breathe:
            ph = math.sin(2 * math.pi * t / dur)
            p["hips"] = (p["hips"][0], p["hips"][1] + 0.010 * ph * breathe, p["hips"][2])
            p["lean"] = p["lean"] + 1.6 * ph * breathe
            p["rh"] = (p["rh"][0], p["rh"][1], p["rh"][2] + 0.012 * ph * breathe)
            if "lh" in p:
                p["lh"] = (p["lh"][0], p["lh"][1], p["lh"][2] + 0.010 * ph * breathe)
        frames.append(poser.build(p))
    return frames


def P(base, **kw):
    d = dict(base)
    d.update(kw)
    return d


# --------------------------------------------------------------------------
# стойки и удары
# --------------------------------------------------------------------------

LX = 0.20

G1 = dict(hips=(0.0, -0.035, 0.0), hyaw=-6, twist=-10, lean=5,
          fl=(LX, 0.11, 0.0, 8), fr=(-LX, -0.09, 0.0, -18),
          rh=(-66, 0.46, 0.86), rb=(-22, 55), re=(0.2, -0.4, 1.0),
          lh=(28, 0.47, 0.88), lb=(12, 0), shield=1)

GD = P(G1, twist=-4, shield=0, rh=(-52, 0.48, 0.86), rb=(-4, 38), lh=(52, 0.48, 0.86), lb=(4, 38),
       le=(-0.2, -0.4, 1.0))

G2 = dict(hips=(0.0, -0.04, 0.0), hyaw=-8, twist=-14, lean=6,
          fl=(LX + 0.01, 0.13, 0.0, 10), fr=(-LX - 0.01, -0.11, 0.0, -24),
          rh=(-32, 0.42, 0.80), rb=(14, 52), re=(0.0, -0.5, 1.0), lh=(0, 0, 0), lb=(0, 0), two=-0.19, shield=0)


def attack(poser, guard, wind, strike, follow, t_wind, t_hit, t_follow, dur, hold=0.05):
    """Замах -> удар -> проводка -> возврат. strike — список промежуточных поз."""
    keys = [(0.0, guard, "io"), (t_wind - 0.06, wind, "out"), (t_wind, mix(wind, guard, -0.06), "io")]
    n = len(strike)
    for i, s in enumerate(strike):
        keys.append((t_wind + (t_hit - t_wind) * (i + 1) / n, s, "in" if i == 0 else "lin"))
    keys.append((t_follow, follow, "out"))
    keys.append((t_follow + hold, mix(follow, guard, 0.06), "io"))
    keys.append((dur, guard, "io"))
    return keyed(poser, keys)


def authored(poser):
    out = {}

    def add(name, frames, **meta):
        out[name] = (frames, meta)

    def loop(name, base, dur=1.6, k=1.0):
        add(name, keyed(poser, [(0.0, base, "io"), (dur, base, "io")], breathe=k), loop=True)

    loop("idle_1h", G1)
    loop("idle_dual", GD, 1.45, 1.1)
    loop("idle_2h", G2, 1.75)

    step = dict(fl=(LX + 0.01, 0.24, 0.0, 6), hips=(0.02, -0.075, 0.10))
    back = dict(hips=(-0.02, -0.055, -0.045))

    def one(prefix, G, shield_keep, t_w, t_h, t_f, dur, extra_l=None):
        """Удары правой одноручным."""
        el = extra_l or {}
        # справа налево
        wind = P(G, twist=-48, lean=-2, rh=(-108, 0.46, 1.12), rb=(-152, 18), re=(1, 0, 0.3), **back)
        wind.update(el.get("wind", {}))
        st = [P(G, twist=-6, lean=10, rh=(-48, 0.60, 1.00), rb=(-52, 6), re=(1, 0, 0.6), **step),
              P(G, twist=30, lean=13, rh=(14, 0.58, 0.93), rb=(38, -4), re=(0.6, 0, -1), **step)]
        fol = P(G, twist=50, lean=10, rh=(52, 0.46, 0.84), rb=(118, -12), re=(0, 0, -1), **step)
        for s in st + [fol]:
            s.update(el.get("strike", {}))
        add(prefix + "_right", attack(poser, G, wind, st, fol, t_w, t_h, t_f, dur), hit=t_w + 0.02, hit_end=t_h + 0.04)
        # сверху
        wind = P(G, twist=-30, lean=-12, rh=(-62, 0.42, 1.40), rb=(0, 148), re=(0, 0.5, 1), **back)
        wind.update(el.get("wind", {}))
        st = [P(G, twist=-12, lean=6, rh=(-32, 0.52, 1.34), rb=(-6, 78), re=(0, -0.2, 1), **step),
              P(G, twist=6, lean=18, rh=(-14, 0.60, 1.00), rb=(-2, 12), re=(0, -1, 0.2), **step)]
        fol = P(G, twist=16, lean=24, rh=(-8, 0.52, 0.66), rb=(2, -42), re=(0, -1, -0.6), **step)
        for s in st + [fol]:
            s.update(el.get("strike", {}))
        add(prefix + "_over", attack(poser, G, wind, st, fol, t_w, t_h, t_f, dur), hit=t_w + 0.04, hit_end=t_h + 0.07)
        # укол
        wind = P(G, twist=-46, lean=2, rh=(-112, 0.40, 0.90), rb=(-2, 4), re=(0, -1, 0), **back)
        wind.update(el.get("wind", {}))
        st = [P(G, twist=8, lean=13, rh=(-22, 0.62, 0.96), rb=(0, 2), re=(0, -1, 0), **step),
              P(G, twist=28, lean=17, rh=(-10, 0.76, 0.98), rb=(2, 0), re=(0, -1, 0), **step)]
        fol = P(G, twist=26, lean=15, rh=(-12, 0.72, 0.96), rb=(2, -2), re=(0, -1, 0), **step)
        for s in st + [fol]:
            s.update(el.get("strike", {}))
        add(prefix + "_thrust", attack(poser, G, wind, st, fol, t_w, t_h, t_f, dur, 0.08), hit=t_w + 0.05,
            hit_end=t_h + 0.08)

    aside = dict(strike=dict(lh=(72, 0.40, 0.84), lb=(70, -5)), wind=dict(lh=(8, 0.48, 0.96), lb=(-6, 0)))
    one("1h", G1, True, 0.30, 0.46, 0.54, 0.86, aside)
    dual_el = dict(strike=dict(lh=(82, 0.46, 0.86), lb=(60, 30)), wind=dict(lh=(30, 0.52, 0.96), lb=(10, 40)))
    one("dual", GD, False, 0.25, 0.39, 0.46, 0.72, dual_el)

    # слева направо (бэкхенд)
    wind = P(G1, twist=48, lean=0, rh=(54, 0.44, 1.10), rb=(138, 16), re=(-1, 0, 0.3), lh=(74, 0.40, 0.90),
             lb=(55, 0), **back)
    st = [P(G1, twist=8, lean=10, rh=(2, 0.60, 1.00), rb=(48, 6), re=(-1, 0, 0.6), lh=(66, 0.44, 0.86), lb=(50, 0),
            **step),
          P(G1, twist=-30, lean=12, rh=(-52, 0.60, 0.94), rb=(-42, -4), re=(-0.6, 0, -1), lh=(52, 0.46, 0.86),
            lb=(35, 0), **step)]
    fol = P(G1, twist=-52, lean=8, rh=(-96, 0.50, 0.90), rb=(-120, -8), re=(0, 0, -1), lh=(36, 0.48, 0.88),
            lb=(20, 0), **step)
    add("1h_left", attack(poser, G1, wind, st, fol, 0.30, 0.46, 0.54, 0.86), hit=0.32, hit_end=0.50)

    # у парного «слева» — зеркальный удар левой
    def mirror(p):
        m = dict(p)
        m["hyaw"], m["twist"] = -p["hyaw"], -p["twist"]
        m["hips"] = (-p["hips"][0], p["hips"][1], p["hips"][2])
        fl, fr = p["fl"], p["fr"]
        m["fl"] = (-fr[0], fr[1], fr[2], -fr[3])
        m["fr"] = (-fl[0], fl[1], fl[2], -fl[3])
        m["rh"], m["lh"] = (-p["lh"][0],) + p["lh"][1:], (-p["rh"][0],) + p["rh"][1:]
        m["rb"], m["lb"] = (-p["lb"][0], p["lb"][1]), (-p["rb"][0], p["rb"][1])
        e, le = p.get("re", (0, -1, 0.3)), p.get("le", (0, -1, 0.3))
        m["re"], m["le"] = (-le[0], le[1], le[2]), (-e[0], e[1], e[2])
        return m

    g_m = mirror(GD)
    wind = mirror(P(GD, twist=-48, lean=-2, rh=(-108, 0.46, 1.12), rb=(-152, 18), re=(1, 0, 0.3), lh=(30, 0.52, 0.96),
                    lb=(10, 40), **back))
    st = [mirror(P(GD, twist=-6, lean=10, rh=(-48, 0.60, 1.00), rb=(-52, 6), re=(1, 0, 0.6), lh=(82, 0.46, 0.86),
                   lb=(60, 30), **step)),
          mirror(P(GD, twist=30, lean=13, rh=(14, 0.58, 0.93), rb=(38, -4), re=(0.6, 0, -1), lh=(82, 0.46, 0.86),
                   lb=(60, 30), **step))]
    fol = mirror(P(GD, twist=50, lean=10, rh=(52, 0.46, 0.84), rb=(118, -12), re=(0, 0, -1), lh=(82, 0.46, 0.86),
                   lb=(60, 30), **step))
    add("dual_left", attack(poser, GD, wind, st, fol, 0.25, 0.39, 0.46, 0.72), hit=0.27, hit_end=0.43)

    # парные сверху и укол — обеими
    wind = P(GD, twist=0, lean=-13, rh=(-64, 0.44, 1.38), rb=(-12, 145), lh=(64, 0.44, 1.38), lb=(12, 145), **back)
    st = [P(GD, twist=0, lean=8, rh=(-34, 0.54, 1.30), rb=(-8, 72), lh=(34, 0.54, 1.30), lb=(8, 72), **step),
          P(GD, twist=0, lean=20, rh=(-20, 0.62, 0.96), rb=(-4, 8), lh=(20, 0.62, 0.96), lb=(4, 8), **step)]
    fol = P(GD, twist=0, lean=27, rh=(-18, 0.52, 0.64), rb=(-2, -40), lh=(18, 0.52, 0.64), lb=(2, -40), **step)
    add("dual_over", attack(poser, GD, wind, st, fol, 0.28, 0.43, 0.50, 0.78), hit=0.32, hit_end=0.50)
    wind = P(GD, twist=0, lean=0, rh=(-105, 0.36, 0.90), rb=(-2, 3), lh=(105, 0.36, 0.90), lb=(2, 3), **back)
    st = [P(GD, twist=0, lean=14, rh=(-24, 0.64, 0.95), rb=(2, 0), lh=(24, 0.64, 0.95), lb=(-2, 0), **step),
          P(GD, twist=0, lean=19, rh=(-13, 0.74, 0.97), rb=(3, 0), lh=(13, 0.74, 0.97), lb=(-3, 0), **step)]
    fol = P(st[1], lean=17)
    add("dual_thrust", attack(poser, GD, wind, st, fol, 0.26, 0.40, 0.47, 0.76, 0.08), hit=0.30, hit_end=0.48)

    # ---------------- две руки
    step2 = dict(fl=(LX + 0.02, 0.27, 0.0, 8), hips=(0.02, -0.085, 0.11))
    back2 = dict(hips=(-0.03, -0.065, -0.055))
    wind = P(G2, twist=-55, lean=-4, rh=(-70, 0.40, 1.08), rb=(-138, 24), re=(1, 0, 0.3), **back2)
    st = [P(G2, twist=-10, lean=11, rh=(-30, 0.52, 0.98), rb=(-48, 8), re=(1, 0, 0.6), **step2),
          P(G2, twist=30, lean=14, rh=(8, 0.54, 0.92), rb=(46, -2), re=(0.6, 0, -1), **step2)]
    fol = P(G2, twist=56, lean=11, rh=(38, 0.42, 0.84), rb=(124, -10), re=(0, 0, -1), **step2)
    add("2h_right", attack(poser, G2, wind, st, fol, 0.42, 0.60, 0.70, 1.10), hit=0.45, hit_end=0.65)
    wind = P(G2, twist=50, lean=-3, rh=(30, 0.38, 1.08), rb=(132, 24), re=(-1, 0, 0.3), **back2)
    st = [P(G2, twist=10, lean=11, rh=(-4, 0.52, 0.98), rb=(46, 8), re=(-1, 0, 0.6), **step2),
          P(G2, twist=-30, lean=13, rh=(-40, 0.54, 0.93), rb=(-46, -2), re=(-0.6, 0, -1), **step2)]
    fol = P(G2, twist=-56, lean=10, rh=(-74, 0.46, 0.88), rb=(-122, -8), re=(0, 0, -1), **step2)
    add("2h_left", attack(poser, G2, wind, st, fol, 0.42, 0.60, 0.70, 1.10), hit=0.45, hit_end=0.65)
    wind = P(G2, twist=-30, lean=-16, rh=(-55, 0.44, 1.36), rb=(-4, 140), re=(0, 0.5, 1), **back2)
    st = [P(G2, twist=-12, lean=6, rh=(-30, 0.52, 1.30), rb=(-4, 74), re=(0, -0.2, 1), **step2),
          P(G2, twist=4, lean=22, rh=(-16, 0.58, 0.94), rb=(0, 6), re=(0, -1, 0.2), **step2)]
    fol = P(G2, twist=10, lean=30, rh=(-12, 0.50, 0.62), rb=(4, -36), re=(0, -1, -0.6), **step2)
    add("2h_over", attack(poser, G2, wind, st, fol, 0.45, 0.62, 0.70, 1.12, 0.09), hit=0.50, hit_end=0.70)
    wind = P(G2, twist=-46, lean=0, rh=(-100, 0.38, 0.88), rb=(-1, 4), re=(0, -1, 0), **back2)
    st = [P(G2, twist=6, lean=14, rh=(-30, 0.56, 0.92), rb=(0, 2), re=(0, -1, 0), **step2),
          P(G2, twist=26, lean=18, rh=(-18, 0.70, 0.94), rb=(1, 0), re=(0, -1, 0), **step2)]
    fol = P(st[1], lean=16)
    add("2h_thrust", attack(poser, G2, wind, st, fol, 0.40, 0.55, 0.62, 1.02, 0.09), hit=0.44, hit_end=0.64)

    # ---------------- защита
    bs = P(G1, hips=(0.0, -0.085, 0.0), twist=-4, lean=9, lh=(9, 0.52, 0.99), lb=(0, 4),
           rh=(-98, 0.44, 0.95), rb=(-14, 46), fl=(LX + 0.02, 0.15, 0.0, 8), fr=(-LX - 0.02, -0.13, 0.0, -22))
    loop("block_shield", bs, 1.2, 0.5)
    b1 = P(G1, hips=(0.0, -0.065, -0.01), twist=-8, lean=2, rh=(-38, 0.52, 1.16), rb=(82, 10), re=(0, 1, 0.4),
           lh=(62, 0.42, 0.82), lb=(40, -5))
    loop("block_1h", b1, 1.2, 0.5)
    b2 = P(G2, hips=(0.0, -0.075, -0.01), twist=-6, lean=3, rh=(-44, 0.50, 1.04), rb=(72, 24), re=(0, 0.4, 1),
           two=0.34, fl=(LX + 0.02, 0.15, 0.0, 8), fr=(-LX - 0.02, -0.13, 0.0, -22))
    loop("block_2h", b2, 1.2, 0.5)
    hit = P(bs, hips=(0.0, -0.12, -0.11), lean=-5, lh=(12, 0.42, 0.97), lb=(2, 16), rh=(-104, 0.44, 0.92))
    add("block_hit", keyed(poser, [(0, bs, "io"), (0.08, hit, "out"), (0.40, bs, "io")]))
    flick = P(b1, twist=14, lean=8, rh=(-12, 0.62, 1.18), rb=(58, 42), hips=(0.01, -0.06, 0.04))
    add("parry", keyed(poser, [(0, b1, "io"), (0.10, flick, "out"), (0.17, flick, "lin"), (0.36, b1, "io")]),
        hit=0.04, hit_end=0.18)

    # ---------------- арбалет
    aim = P(G1, hips=(0.0, -0.05, 0.0), twist=-6, lean=4, shield=0, rh=(-30, 0.40, 1.00), rb=(1, 1),
            re=(1, 0, 0), two=0.24, fl=(LX, 0.14, 0.0, 6), fr=(-LX, -0.12, 0.0, -30))
    loop("aim_bow", aim, 1.4, 0.4)
    kick = P(aim, lean=-6, hips=(0.0, -0.05, -0.05), rh=(-34, 0.34, 1.07), rb=(1, 14))
    add("shoot_bow", keyed(poser, [(0, aim, "io"), (0.08, kick, "out"), (0.55, aim, "io")]), hit=0.04, hit_end=0.10)
    low = P(aim, lean=16, twist=0, rh=(-34, 0.38, 0.86), rb=(12, -62), two=0.30)
    pull = P(low, lean=4, two=0.08)
    add("reload_bow", keyed(poser, [(0, aim, "io"), (0.30, low, "io"), (0.55, low, "io"), (0.95, pull, "io"),
                                    (1.40, aim, "io")]))

    # ---------------- удар щитом
    w = P(bs, twist=-34, lean=0, lh=(34, 0.34, 0.96), lb=(16, 4), hips=(-0.02, -0.07, -0.06))
    s = P(bs, twist=22, lean=16, lh=(-6, 0.72, 1.02), lb=(-6, 2), rh=(-112, 0.46, 0.96), hips=(0.02, -0.08, 0.15),
          fl=(LX, 0.30, 0.0, 4))
    add("1h_bash", keyed(poser, [(0, G1, "io"), (0.26, w, "out"), (0.37, s, "in"), (0.50, s, "lin"),
                                 (0.82, G1, "io")]), hit=0.31, hit_end=0.46)
    return out, {"1h": G1, "2h": G2, "dual": GD}


# --------------------------------------------------------------------------
# всё вместе
# --------------------------------------------------------------------------

def build(rig, src):
    poser = Poser(rig)
    clips, guards = authored(poser)

    def use(name, source, dur=None, start=0, end=None, fix=True, **meta):
        frames = retime(src[source], dur, start, end)
        if fix:
            ground(rig, frames)
        clips[name] = (frames, meta)
        return frames

    use("idle_relax", "Idle", 1.6, loop=True)
    use("walk_f", "Walking_A", loop=True)
    use("walk_b", "Walking_Backwards", loop=True)
    use("run_f", "Running_A", loop=True)
    use("run_b", "Walking_Backwards", 0.66, loop=True)
    use("strafe_l", "Running_Strafe_Left", loop=True)
    use("strafe_r", "Running_Strafe_Right", loop=True)
    use("hit_a", "Hit_A", 0.45)
    use("hit_b", "Hit_B", 0.52)

    st = use("stagger", "Hit_B", 0.80, fix=False)
    for i, f in enumerate(st):
        k = math.sin(math.pi * min(1.0, i / (len(st) - 1) * 1.15)) ** 0.7
        rotate_bone(rig, f, "spine", Matrix.Rotation(-0.28 * k, 4, "X"))
        rotate_bone(rig, f, "chest", Matrix.Rotation(0.22 * math.sin(i * 0.45) * k, 4, "Y"))
        shift_hips(rig, f, Vector((0.04 * math.sin(i * 0.4) * k, 0.10 * k, -0.03 * k)))
    ground(rig, st)

    use("knockdown", "Lie_Down", 0.85, 4, 50)
    use("getup", "Lie_StandUp", 0.95)
    use("death_a", "Death_A", 0.90)
    use("death_b", "Death_B", 1.60, 0, 54)
    # падение с разворотом (анимация скелетов разбрасывает кости, живому не годится)
    dc = use("death_c", "Death_A", 1.30, fix=False)
    for i, f in enumerate(dc):
        t = smooth(min(1.0, i / (len(dc) * 0.75)))
        rotate_bone(rig, f, "hips", Matrix.Rotation(math.radians(125) * t, 4, "Z"))
        rotate_bone(rig, f, "upperarm.l", Matrix.Rotation(0.5 * t, 4, "Y"))
        rotate_bone(rig, f, "head", Matrix.Rotation(0.35 * t, 4, "Y"))
    limit_drift(rig, dc, 0.7)
    ground(rig, dc)
    for n, s in (("dodge_f", "Dodge_Forward"), ("dodge_b", "Dodge_Backward"), ("dodge_l", "Dodge_Left"),
                 ("dodge_r", "Dodge_Right")):
        d = use(n, s, 0.42)
        # перемещает игра: по горизонтали таз остаётся над нулём
        drop_drift(rig, d)

    spin = use("2h_spin", "2H_Melee_Attack_Spin", 1.30, 4, 50, hit=0.34, hit_end=0.95)
    jc = use("1h_jump", "1H_Melee_Attack_Jump_Chop", 1.15, 2, 30, fix=False, hit=0.52, hit_end=0.76)
    drop_drift(rig, jc)
    ground(rig, jc)
    use("kick", "Unarmed_Melee_Attack_Kick", 0.80, hit=0.24, hit_end=0.44)
    use("throw", "Throw", 0.90, 3, 30, hit=0.45, hit_end=0.52)
    use("cheer", "Cheer", loop=True)
    use("taunt", "Taunt", loop=False)
    use("drink", "Use_Item")
    use("interact", "Interact")
    use("sit", "Sit_Floor_Idle", loop=True)

    # первый и последний кадр петель совпадают
    for name, (frames, meta) in clips.items():
        if meta.get("loop"):
            frames[-1] = frames[0]
    for name, (frames, _) in sorted(clips.items()):
        a = rig.fk(frames[0])["hips"].translation
        far = max((rig.fk(f)["hips"].translation - a).to_2d().length for f in frames)
        if far > 0.25:
            print("[gl] hips drift %-12s %.2f" % (name, far))
    return clips


def make_actions(arm, clips):
    """Пишет клипы в action'ы и NLA-дорожки арматуры."""
    if not arm.animation_data:
        arm.animation_data_create()
    ad = arm.animation_data
    for name, (frames, _) in clips.items():
        act = bpy.data.actions.new(name)
        slot = act.slots.new(id_type="OBJECT", name="Rig")
        strip = act.layers.new("L").strips.new(type="KEYFRAME")
        bag = strip.channelbag(slot, ensure=True)
        for b in BONES:
            data = [f[b].decompose() for f in frames]
            prev = None
            quats = []
            for _, q, _s in data:
                if prev is not None and q.dot(prev) < 0:
                    q = -q
                quats.append(q)
                prev = q
            arm.pose.bones[b].rotation_mode = "QUATERNION"
            for path_, size, values in (("location", 3, [d[0] for d in data]), ("rotation_quaternion", 4, quats)):
                for i in range(size):
                    fc = bag.fcurves.new('pose.bones["%s"].%s' % (b, path_), index=i)
                    fc.keyframe_points.add(len(frames))
                    co = []
                    for k, v in enumerate(values):
                        co += [float(k), float(v[i])]
                    fc.keyframe_points.foreach_set("co", co)
                    for kp in fc.keyframe_points:
                        kp.interpolation = "LINEAR"
                    fc.update()
        track = ad.nla_tracks.new()
        track.name = name
        s = track.strips.new(name, 0, act)
        s.name = name
        if hasattr(s, "action_slot"):
            s.action_slot = slot
        track.mute = True


def meta_of(rig, clips):
    """Данные anim_meta: длительность, окно удара, таз."""
    out = {}
    for name in sorted(clips):
        frames, meta = clips[name]
        dur = (len(frames) - 1) / FPS
        m = {"dur": round(dur, 3), "loop": bool(meta.get("loop", False)), "fps": 15}
        if "hit" in meta:
            m["hit"] = round(min(meta["hit"], dur), 3)
            m["hit_end"] = round(min(meta["hit_end"], dur), 3)
        hips = []
        n = max(2, int(round(dur * 15)) + 1)
        for i in range(n):
            x = min(dur, i / 15) * FPS
            i0 = min(int(x), len(frames) - 1)
            i1 = min(i0 + 1, len(frames) - 1)
            a = rig.fk(frames[i0])["hips"].translation
            b = rig.fk(frames[i1])["hips"].translation
            p = b2g(a.lerp(b, x - i0))
            hips += [round(p.x, 3), round(p.y, 3), round(p.z, 3)]
        m["hips"] = hips
        out[name] = m
    return out
