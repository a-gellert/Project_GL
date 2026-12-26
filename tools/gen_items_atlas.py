#!/usr/bin/env python3
"""Атлас картинок вещей: python tools/gen_items_atlas.py (после рендера assets/icons/items)."""
import glob, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
names = sorted(os.path.basename(f) for f in glob.glob(os.path.join(ROOT, "assets/icons/items/*.png")))
rows = [f"/assets/icons/items/{n}" for n in names] or ["/assets/ui/i_lock.png"]
with open(os.path.join(ROOT, "assets/icons/items.atlas"), "w", newline="\n") as f:
    f.write("".join(f'images {{\n  image: "{r}"\n}}\n' for r in rows) + "margin: 0\nextrude_borders: 1\ninner_padding: 1\n")
print(len(names), "картинок вещей")
