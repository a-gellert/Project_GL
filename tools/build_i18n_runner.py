raise SystemExit(
    "LEGACY GENERATOR DISABLED: modules/i18n.lua is now the source of truth.\n"
    "This old script would overwrite it with the outdated dictionary in\n"
    "tools/build_i18n_data.py. Edit modules/i18n.lua and run\n"
    "`python tools/update_font_chars.py` instead."
)

import json, os, struct

from build_i18n_data import translations

LANGUAGES = [
    {"id": "ru", "name": "Русский", "short": "RU"},
    {"id": "en", "name": "English", "short": "EN"},
    {"id": "es", "name": "Español", "short": "ES"},
    {"id": "pt", "name": "Português", "short": "PT"},
    {"id": "de", "name": "Deutsch", "short": "DE"},
    {"id": "fr", "name": "Français", "short": "FR"},
    {"id": "it", "name": "Italiano", "short": "IT"},
    {"id": "tr", "name": "Türkçe", "short": "TR"},
    {"id": "vi", "name": "Tiếng Việt", "short": "VI"},
    {"id": "ja", "name": "日本語", "short": "JA"},
    {"id": "zh", "name": "简体中文", "short": "ZH"},
    {"id": "ko", "name": "한국어", "short": "KO"},
]

# 1. Check glyphs against TTF
with open('assets/fonts/game_font.ttf', 'rb') as f:
    data = f.read()

numTables = struct.unpack('>H', data[4:6])[0]
cmap_offset = None
for i in range(numTables):
    tag = data[12 + i*16 : 16 + i*16]
    if tag == b'cmap':
        cmap_offset = struct.unpack('>I', data[12 + i*16 + 8 : 12 + i*16 + 12])[0]
        break

numSubtables = struct.unpack('>H', data[cmap_offset + 2 : cmap_offset + 4])[0]
chars_in_ttf = set()
for i in range(numSubtables):
    platId, encId, off = struct.unpack('>HHI', data[cmap_offset + 4 + i*8 : cmap_offset + 4 + (i+1)*8])
    sub_off = cmap_offset + off
    fmt = struct.unpack('>H', data[sub_off:sub_off+2])[0]
    if fmt == 4:
        segCountX2 = struct.unpack('>H', data[sub_off+6:sub_off+8])[0]
        segCount = segCountX2 // 2
        endCodes = [struct.unpack('>H', data[sub_off+14 + j*2 : sub_off+16 + j*2])[0] for j in range(segCount)]
        startCodes = [struct.unpack('>H', data[sub_off+16 + segCountX2 + j*2 : sub_off+18 + segCountX2 + j*2])[0] for j in range(segCount)]
        for s, e in zip(startCodes, endCodes):
            for c in range(s, e + 1):
                chars_in_ttf.add(chr(c))
    elif fmt == 12:
        numGroups = struct.unpack('>I', data[sub_off+12:sub_off+16])[0]
        for g in range(numGroups):
            startChar, endChar, _ = struct.unpack('>III', data[sub_off+16 + g*12 : sub_off+16 + (g+1)*12])
            for c in range(startChar, endChar + 1):
                chars_in_ttf.add(chr(c))

all_used_chars = set()
for c in range(32, 127):
    all_used_chars.add(chr(c))
for c in "•»—«»▶★✓[]{}()%+×-=_/\\:;,.!?\"'0123456789🌐":
    all_used_chars.add(c)

for key, lang_map in translations.items():
    for lang, val in lang_map.items():
        for ch in val:
            all_used_chars.add(ch)

for l in LANGUAGES:
    for ch in l["name"]:
        all_used_chars.add(ch)
    for ch in l["short"]:
        all_used_chars.add(ch)

# Check missing
missing_chars = [c for c in all_used_chars if c not in chars_in_ttf]
if missing_chars:
    print("Warning, chars not in TTF:", missing_chars)
    # Remove chars not in TTF so Bob doesn't complain
    for c in missing_chars:
        all_used_chars.remove(c)

sorted_chars = sorted(list(all_used_chars))
escaped_chars = []
for ch in sorted_chars:
    if ch == '\\':
        escaped_chars.append('\\\\')
    elif ch == '"':
        escaped_chars.append('\\"')
    elif ord(ch) < 32:
        continue
    else:
        escaped_chars.append(ch)

characters_str = "".join(escaped_chars)

# Write font
font_content = f'''font: "/assets/fonts/game_font.ttf"
material: "/builtins/fonts/font-df.material"
size: 38
outline_alpha: 1.0
outline_width: 2.0
shadow_blur: 0
output_format: TYPE_DISTANCE_FIELD
render_mode: MODE_MULTI_LAYER
characters: "{characters_str}"
'''

with open('assets/fonts/game_font.font', 'w', encoding='utf-8') as f:
    f.write(font_content)

# Write modules/i18n.lua
lua_code = []
lua_code.append('-- Comprehensive 12-language localization module for Project_GL')
lua_code.append('-- Languages: en, es, pt, tr, vi, ru, de, fr, it, ja, zh, ko')
lua_code.append('local profile = require("modules.profile")')
lua_code.append('')
lua_code.append('local M = {}')
lua_code.append('')
lua_code.append('M.LANGUAGES = {')
for l in LANGUAGES:
    lua_code.append(f'\t{{ id = "{l["id"]}", name = "{l["name"]}", short = "{l["short"]}" }},')
lua_code.append('}')
lua_code.append('')
lua_code.append('M.SUPPORTED = {')
for l in LANGUAGES:
    lua_code.append(f'\t{l["id"]} = true,')
lua_code.append('}')
lua_code.append('')
lua_code.append('local STRINGS = {')
for key, lang_map in sorted(translations.items()):
    lua_code.append(f'\t["{key}"] = {{')
    for lang, val in sorted(lang_map.items()):
        escaped_val = val.replace('\\', '\\\\').replace('"', '\\"')
        lua_code.append(f'\t\t{lang} = "{escaped_val}",')
    lua_code.append('\t},')
lua_code.append('}')
lua_code.append('')
lua_code.append('''local current_lang = "en"

local WEAPON_KEYS = {
\trusty_pipe = "w_pipe",
\tspring_machete = "w_machete",
\tnail_bat = "w_club",
\tsaw_blade = "w_saw",
\trebar_dart = "w_darts",
\tharpoon = "w_harpoons",
\tspring_crossbow = "w_crossbow",
}

local SHIELD_KEYS = {
\tround = "s_round",
\tdoor = "s_door",
}

local MOD_KEYS = {
\tbarbed_wire = "mod_bleed",
\tbattery = "mod_shock",
\tpropane = "mod_burn",
}

local MOD_DESC_KEYS = {
\tbarbed_wire = "mod_bleed_desc",
\tbattery = "mod_shock_desc",
\tpropane = "mod_burn_desc",
}

local ARMOR_KEYS = {
\trags = "a_rags",
\ttire_vest = "a_vest",
\tsheet_steel = "a_plate",
\tcyber_barbarian = "a_cyber",
}

local ARENA_KEYS = {
\t[1] = "arena_1",
\t[2] = "arena_2",
\t[3] = "arena_3",
\tscrap_pit = "arena_1",
\tdune_colosseum = "arena_2",
\tgrand_reactor = "arena_3",
}

local CHALLENGE_KEYS = {
\tdarts_runners = "ch_darts",
\tshield_60 = "ch_survive",
}

local CHALLENGE_DESC_KEYS = {
\tdarts_runners = "ch_darts_desc",
\tshield_60 = "ch_survive_desc",
}

local NPC_KEYS = {
\tblacksmith = "name_vulcan",
\ttrainer = "name_cassius",
\tmerchant = "name_shaitan",
\tboss_tier_1 = "boss_butcher",
\tboss_tier_2 = "boss_queen",
\tboss_tier_3 = "boss_reactor",
\trunner = "name_runner",
\traider = "name_raider",
}

local function normalize_lang(code)
\tif not code or code == "" then return nil end
\tcode = string.lower(code)
\tif string.sub(code, 1, 2) == "zh" then return "zh" end
\tif string.sub(code, 1, 2) == "pt" then return "pt" end
\tif string.sub(code, 1, 2) == "es" then return "es" end
\tif string.sub(code, 1, 2) == "ja" then return "ja" end
\tif string.sub(code, 1, 2) == "ko" then return "ko" end
\tlocal sub = string.sub(code, 1, 2)
\tif sub == "be" or sub == "uk" or sub == "kk" then return "ru" end
\tif M.SUPPORTED[sub] then return sub end
\treturn nil
end

function M.detect_language()
\tlocal p = profile.data
\tif p and p.lang and M.SUPPORTED[p.lang] then
\t\treturn p.lang
\tend

\tif html5 then
\t\tlocal ok, nav_lang = pcall(function()
\t\t\treturn html5.run("navigator.language || (navigator.languages && navigator.languages[0]) || ''")
\t\tend)
\t\tif ok and nav_lang and nav_lang ~= "" then
\t\t\tlocal norm = normalize_lang(nav_lang)
\t\t\tif norm then return norm end
\t\tend
\tend

\tlocal info = sys.get_sys_info()
\tif info then
\t\tlocal norm = normalize_lang(info.language)
\t\tif norm then return norm end
\t\tnorm = normalize_lang(info.device_language)
\t\tif norm then return norm end
\tend

\treturn "en"
end

function M.init()
\tcurrent_lang = M.detect_language()
\tif profile.data and not profile.data.lang then
\t\tprofile.data.lang = current_lang
\tend
end

function M.set_language(lang)
\tif M.SUPPORTED[lang] then
\t\tcurrent_lang = lang
\t\tif profile.data then
\t\t\tprofile.data.lang = lang
\t\t\tprofile.save()
\t\tend
\t\treturn true
\tend
\treturn false
end

function M.get_language()
\treturn current_lang
end

function M.cycle_language()
\tlocal idx = 1
\tfor i, l in ipairs(M.LANGUAGES) do
\t\tif l.id == current_lang then
\t\t\tidx = i
\t\t\tbreak
\t\tend
\tend
\tlocal next_idx = (idx % #M.LANGUAGES) + 1
\tlocal next_lang = M.LANGUAGES[next_idx].id
\tM.set_language(next_lang)
\treturn next_lang
end

function M.t(key, ...)
\tlocal row = STRINGS[key]
\tif not row then
\t\treturn key
\tend
\tlocal text = row[current_lang] or row["en"] or row["ru"] or key
\tif select("#", ...) > 0 then
\t\treturn string.format(text, ...)
\tend
\treturn text
end

M.get = M.t

function M.weapon_title(id)
\tlocal key = WEAPON_KEYS[id]
\treturn key and M.t(key) or id
end

function M.shield_title(id)
\tlocal key = SHIELD_KEYS[id]
\treturn key and M.t(key) or id
end

function M.mod_title(id)
\tlocal key = MOD_KEYS[id]
\treturn key and M.t(key) or id
end

function M.mod_desc(id)
\tlocal key = MOD_DESC_KEYS[id]
\treturn key and M.t(key) or ""
end

function M.armor_title(id)
\tlocal key = ARMOR_KEYS[id]
\treturn key and M.t(key) or id
end

function M.arena_title(id)
\tlocal key = ARENA_KEYS[id]
\treturn key and M.t(key) or id
end

function M.challenge_title(id)
\tlocal key = CHALLENGE_KEYS[id]
\treturn key and M.t(key) or id
end

function M.challenge_desc(id)
\tlocal key = CHALLENGE_DESC_KEYS[id]
\treturn key and M.t(key) or ""
end

function M.npc_name(id)
\tlocal key = NPC_KEYS[id]
\treturn key and M.t(key) or id
end

M.init()

return M
''')

with open('modules/i18n.lua', 'w', encoding='utf-8') as f:
    f.write('\n'.join(lua_code))

print(f"Generated modules/i18n.lua! Total subset glyphs: {len(all_used_chars)}")
