#!/usr/bin/env python3
"""Keep the DF font character set in sync with the localization dictionary.

The game ships one distance-field font with an explicit character set. Adding
translations without regenerating that set produces tofu boxes at runtime, so
the release build runs this script before Bob.

Usage:
  python tools/update_font_chars.py           # add missing glyphs
  python tools/update_font_chars.py --check   # fail when glyphs are missing
"""
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
I18N = ROOT / "modules" / "i18n.lua"
FONT = ROOT / "assets" / "fonts" / "game_font.font"
TTF = ROOT / "assets" / "fonts" / "game_font.ttf"

CHARS_RE = re.compile(r'^(characters:\s*")(.*)("\s*)$', re.MULTILINE)


def ttf_codepoints() -> set[int]:
    data = TTF.read_bytes()
    num_tables = struct.unpack_from(">H", data, 4)[0]
    cmap_offset = None
    for i in range(num_tables):
        tag = data[12 + i * 16:16 + i * 16]
        if tag == b"cmap":
            cmap_offset = struct.unpack_from(">I", data, 12 + i * 16 + 8)[0]
            break
    if cmap_offset is None:
        raise SystemExit(f"no cmap table in {TTF}")

    count = struct.unpack_from(">H", data, cmap_offset + 2)[0]
    codepoints = set()
    for i in range(count):
        _platform, _encoding, offset = struct.unpack_from(">HHI", data, cmap_offset + 4 + i * 8)
        sub = cmap_offset + offset
        fmt = struct.unpack_from(">H", data, sub)[0]
        if fmt == 4:
            seg_x2 = struct.unpack_from(">H", data, sub + 6)[0]
            seg_count = seg_x2 // 2
            ends = struct.unpack_from(f">{seg_count}H", data, sub + 14)
            starts = struct.unpack_from(f">{seg_count}H", data, sub + 16 + seg_x2)
            for start, end in zip(starts, ends):
                codepoints.update(range(start, end + 1))
        elif fmt == 12:
            groups = struct.unpack_from(">I", data, sub + 12)[0]
            for g in range(groups):
                start, end, _gid = struct.unpack_from(">III", data, sub + 16 + g * 12)
                codepoints.update(range(start, end + 1))
    return codepoints


def unescape(value: str) -> str:
    out = []
    i = 0
    while i < len(value):
        ch = value[i]
        if ch == "\\" and i + 1 < len(value):
            nxt = value[i + 1]
            out.append({"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"'}.get(nxt, nxt))
            i += 2
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def escape_char(ch: str) -> str:
    if ch == "\\":
        return "\\\\"
    if ch == '"':
        return '\\"'
    if ch == "\n":
        return "\\n"
    if ch == "\t":
        return "\\t"
    if ch == "\r":
        return "\\r"
    return ch


def dictionary_chars() -> set[str]:
    text = I18N.read_text(encoding="utf-8")
    chars = set()
    # Every quoted string in the module, so language autonyms and any future
    # UI labels are covered as well as the STRINGS table itself.
    for value in re.findall(r'"((?:[^"\\]|\\.)*)"', text):
        chars.update(unescape(value))
    return {c for c in chars if ord(c) >= 32}


def main() -> None:
    check_only = "--check" in sys.argv[1:]
    with open(FONT, "r", encoding="utf-8", newline="") as f:
        font_text = f.read()

    match = CHARS_RE.search(font_text)
    if not match:
        raise SystemExit(f"characters line not found in {FONT}")

    escaped = match.group(2)
    existing = set(unescape(escaped))
    needed = dictionary_chars()

    # A glyph that is not in the TTF can never appear on screen; fail loudly
    # instead of silently shipping tofu.
    ttf = ttf_codepoints()
    unsupported = sorted(c for c in needed if ord(c) not in ttf)
    if unsupported:
        preview = " ".join(f"{c}(U+{ord(c):04X})" for c in unsupported[:20])
        raise SystemExit(f"TTF lacks {len(unsupported)} glyphs: {preview}")

    missing = sorted(needed - existing)
    if not missing:
        print("font charset OK: all localization glyphs present")
        return

    preview = " ".join(f"{c}(U+{ord(c):04X})" for c in missing[:20])
    print(f"font charset missing {len(missing)} glyphs: {preview}{' ...' if len(missing) > 20 else ''}")

    if check_only:
        raise SystemExit(1)

    addition = "".join(escape_char(c) for c in missing)
    updated = font_text[:match.start(2)] + escaped + addition + font_text[match.end(2):]
    with open(FONT, "w", encoding="utf-8", newline="") as f:
        f.write(updated)
    print(f"updated {FONT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
