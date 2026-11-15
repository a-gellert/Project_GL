#!/usr/bin/env python3
"""Assemble the distributable HTML5/Poki folder from a Bob bundle.

Bob with `--platform wasm-web ... resolve build bundle` produces a folder that
already contains the correct Lua 5.1 archive, engine and loader. This script
finds that folder, copies only the files a portal needs, and replaces the
generated index.html with the branded template in tools/web/index.html.

Usage:
  python tools/make_web_bundle.py [bundle_dir] [out_dir]

Defaults:
  bundle_dir = dist/html5bundle
  out_dir    = dist/web
"""
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUNDLE = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dist" / "html5bundle"
OUT = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "dist" / "web"
TEMPLATE = ROOT / "tools" / "web" / "index.html"
FAVICON = ROOT / "tools" / "web" / "favicon.png"


def find_web_root(folder: Path) -> Path:
    """Bob may write into <bundle>/<ProjectName>/ or directly into <bundle>."""
    if (folder / "index.html").is_file() and (folder / "dmloader.js").is_file():
        return folder
    if folder.is_dir():
        for entry in sorted(folder.iterdir()):
            if entry.is_dir() and (entry / "index.html").is_file() and (entry / "dmloader.js").is_file():
                return entry
    raise SystemExit(f"No HTML5 bundle found under {folder}")


def main() -> None:
    if not BUNDLE.exists():
        raise SystemExit(f"Bundle folder does not exist: {BUNDLE}")
    if not TEMPLATE.is_file():
        raise SystemExit(f"HTML template missing: {TEMPLATE}")

    src = find_web_root(BUNDLE)
    wasm = sorted(src.glob("*.wasm"))
    if not wasm:
        raise SystemExit(f"No .wasm engine in {src}")
    engine = wasm[0].stem
    wasm_js = src / f"{engine}_wasm.js"
    if not wasm_js.is_file():
        raise SystemExit(f"Missing JS loader: {wasm_js}")

    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / "archive").mkdir(parents=True)

    shutil.copy2(src / "dmloader.js", OUT / "dmloader.js")
    shutil.copy2(src / wasm[0].name, OUT / wasm[0].name)
    shutil.copy2(wasm_js, OUT / wasm_js.name)

    archive = src / "archive"
    if not archive.is_dir():
        raise SystemExit(f"Missing archive folder: {archive}")
    for item in archive.iterdir():
        if item.is_file():
            shutil.copy2(item, OUT / "archive" / item.name)

    template = TEMPLATE.read_text(encoding="utf-8").replace("__ENGINE__", engine)
    (OUT / "index.html").write_text(template, encoding="utf-8")

    if FAVICON.is_file():
        shutil.copy2(FAVICON, OUT / "favicon.png")

    total = sum(p.stat().st_size for p in OUT.rglob("*") if p.is_file())
    print(f"web bundle -> {OUT}")
    print(f"  engine: {engine}")
    print(f"  files:  {sum(1 for p in OUT.rglob('*') if p.is_file())}")
    print(f"  bytes:  {total}")


if __name__ == "__main__":
    main()
