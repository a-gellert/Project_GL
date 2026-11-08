#!/usr/bin/env python3
"""Assemble a Poki/HTML5 bundle from a Bob archive + wasm-web engine.

Usage:
  python tools/make_web_bundle.py [archive_dir] [engine_dir] [out_dir]
Defaults: build/verify2 build/wasm-web dist/web
"""
import json
import os
import shutil
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ARCHIVE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "build", "verify2")
ENGINE = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "build", "wasm-web")
OUT = sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, "dist", "web")
TEMPLATE = os.path.join(ROOT, "dist", "Project_GL")

os.makedirs(os.path.join(OUT, "archive"), exist_ok=True)
for name in ("index.html", "dmloader.js"):
    shutil.copy2(os.path.join(TEMPLATE, name), os.path.join(OUT, name))

shutil.copy2(os.path.join(ENGINE, "dmengine.wasm"), os.path.join(OUT, "Project_GL.wasm"))
shutil.copy2(os.path.join(ENGINE, "dmengine.js"), os.path.join(OUT, "Project_GL_wasm.js"))

# dmloader embeds the expected engine sizes; keep it in sync with the Bob build.
wasm_size = os.path.getsize(os.path.join(OUT, "Project_GL.wasm"))
wasmjs_size = os.path.getsize(os.path.join(OUT, "Project_GL_wasm.js"))
loader_path = os.path.join(OUT, "dmloader.js")
with open(loader_path, encoding="utf-8") as f:
    loader = f.read()
import re
loader = re.sub(r"wasm_size:\s*\d+", f"wasm_size: {wasm_size}", loader)
loader = re.sub(r"wasmjs_size:\s*\d+", f"wasmjs_size: {wasmjs_size}", loader)
with open(loader_path, "w", encoding="utf-8") as f:
    f.write(loader)

pieces = [
    ("game.projectc", "game0.projectc"),
    ("game.arci", "game0.arci"),
    ("game.arcd", "game0.arcd"),
    ("game.dmanifest", "game0.dmanifest"),
]
content = []
total = 0
for src, dst in pieces:
    s = os.path.join(ARCHIVE, src)
    d = os.path.join(OUT, "archive", dst)
    shutil.copy2(s, d)
    size = os.path.getsize(d)
    total += size
    content.append({"name": src, "size": size, "pieces": [{"name": dst, "offset": 0}]})

with open(os.path.join(OUT, "archive", "archive_files.json"), "w", encoding="utf-8") as f:
    json.dump({"content": content, "total_size": total}, f, separators=(",", ":"))
print("web bundle ->", OUT, "archive bytes", total)
