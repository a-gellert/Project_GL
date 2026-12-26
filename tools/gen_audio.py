#!/usr/bin/env python3
"""Собирает main/audio.go из assets/audio/*.ogg и списка звуков в modules/platform/audio.lua."""
import os, re
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
src = open(os.path.join(ROOT, "modules/platform/audio.lua"), encoding="utf-8").read()
block = src[src.index("local SFX = {"):src.index("}\n\nlocal function silent")]
names = []
for n, c in re.findall(r"(\w+) = \{ (\d+), ", block):
    names += [n] if c == "1" else [f"{n}{i}" for i in range(1, int(c) + 1)]
out, miss = "", []
for n in names + ["music_camp", "music_fight", "music_fight2", "amb_crowd"]:
    f = f"/assets/audio/{n}.ogg"
    if not os.path.exists(ROOT + f):
        miss.append(n)
        f = "/assets/sounds/ui_click.wav"
    loop = 1 if n.startswith(("music", "amb")) else 0
    out += f'embedded_components {{\n  id: "{n}"\n  type: "sound"\n  data: "sound: \\"{f}\\"\\n"\n  "looping: {loop}\\n"\n  "group: \\"master\\"\\n"\n  "gain: 1.0\\n"\n  ""\n}}\n'
open(os.path.join(ROOT, "main/audio.go"), "w", newline="\n").write(out)
print(len(names), "звуков", "нет файлов: " + " ".join(miss) if miss else "все на месте")
