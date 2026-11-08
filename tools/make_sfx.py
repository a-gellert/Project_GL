#!/usr/bin/env python3
"""Procedural combat SFX. No external samples, tiny WAVs for the web build.
Run: python tools/make_sfx.py
"""
import math
import os
import random
import struct
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "sounds")
os.makedirs(OUT, exist_ok=True)
SR = 22050
random.seed(11)


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.92 / peak
    data = b"".join(struct.pack("<h", int(max(-1, min(1, s * scale)) * 32767)) for s in samples)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print(name, len(samples) / SR, "s", os.path.getsize(path), "bytes")


def env(i, n, attack=0.005, decay=0.6):
    t = i / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    return a * math.exp(-t / decay)


def noise_lp(n, cutoff=0.15):
    out, y = [], 0.0
    for _ in range(n):
        y += (random.uniform(-1, 1) - y) * cutoff
        out.append(y)
    return out


def whoosh(dur, cutoff, gain=1.0):
    n = int(SR * dur)
    nz = noise_lp(n, cutoff)
    out = []
    for i in range(n):
        t = i / n
        e = math.sin(math.pi * t) ** 1.6
        out.append(nz[i] * e * gain)
    return out


def tone(dur, f0, f1, decay, kind="sine", gain=1.0):
    n = int(SR * dur)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * (i / n)
        phase += 2 * math.pi * f / SR
        if kind == "square":
            s = 1.0 if math.sin(phase) > 0 else -1.0
        elif kind == "saw":
            s = 2 * ((phase / (2 * math.pi)) % 1) - 1
        else:
            s = math.sin(phase)
        out.append(s * math.exp(-t / decay) * gain)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out


def hit_flesh():
    n = int(SR * 0.18)
    thud = tone(0.18, 130, 55, 0.05, "sine", 1.2)
    crunch = noise_lp(n, 0.30)
    crunch = [crunch[i] * math.exp(-(i / SR) / 0.045) * 0.8 for i in range(n)]
    return mix(thud, crunch)


def hit_block():
    return mix(
        tone(0.22, 1600, 900, 0.035, "square", 0.35),
        tone(0.22, 2400, 1500, 0.025, "sine", 0.30),
        tone(0.12, 220, 120, 0.02, "sine", 0.6),
    )


def parry():
    return mix(
        tone(0.45, 2100, 1900, 0.16, "sine", 0.55),
        tone(0.45, 3200, 2800, 0.10, "sine", 0.30),
        tone(0.2, 900, 700, 0.05, "square", 0.12),
    )


def slam():
    n = int(SR * 0.55)
    boom = tone(0.55, 95, 30, 0.20, "sine", 1.2)
    nz = noise_lp(n, 0.08)
    nz = [nz[i] * math.exp(-(i / SR) / 0.16) * 0.9 for i in range(n)]
    return mix(boom, nz, tone(0.4, 300, 80, 0.08, "saw", 0.12))


def death():
    return mix(
        tone(0.6, 160, 55, 0.22, "saw", 0.5),
        tone(0.6, 90, 40, 0.25, "sine", 0.7),
        [s * 0.3 for s in noise_lp(int(SR * 0.6), 0.05)],
    )


def ui_click():
    return tone(0.06, 900, 700, 0.012, "sine", 0.5)


def main():
    write("swing_light", whoosh(0.18, 0.22, 0.9))
    write("swing_heavy", whoosh(0.30, 0.10, 1.1))
    write("hit_flesh", hit_flesh())
    write("hit_block", hit_block())
    write("parry", parry())
    write("slam", slam())
    write("dash", whoosh(0.22, 0.35, 0.7))
    write("death", death())
    write("ui_click", ui_click())


if __name__ == "__main__":
    main()
