# Scrap Pit — wasteland gladiator arena

A stylised low-poly 3D arena fighter with meta-progression, built with **Defold**
(not Godot — the folder name is historical). Designed for **HTML5 / Poki**:
no textures, flat-shaded POLYGON-style meshes, baked vertex colours, pooled
objects, and a small WebAssembly bundle.

> References and the visual direction live in `assets/references/`
> (`STYLE_GUIDE.md` + 8 concept sheets).

## What is in the game

- **Camp hub** — walk-up interactions with the blacksmith, trainer, merchant and
  arena gate (Roblox-style floating prompts), background gladiators.
- **Modes** — tournament series (5 fights + horde), survival waves, sparring,
  free-for-all arena brawl (4 hidden teams), and fixed challenge runs. Modes are
  data-driven (`data/modes.lua`).
- **Combat** — Warband-inspired melee without direction input: four-step attack
  chain (slash, backhand, thrust, overhead), wind-up/release/recovery, hold guard,
  timed perfect parry, chamber attacks, feints, kicks, block-stun, guard stamina,
  speed/sweet-spot damage bonuses, cut/pierce/blunt armour, dodge dash, charged
  throw, ballistic projectiles, bleed/burn.
- **Progression** — XP/levels, scrap + gears, weapon upgrades, mods, armor
  tiers, trophies, persistent profile (localStorage on HTML5).
- **Localization** — 12 languages (EN, RU, ES, PT, DE, FR, IT, TR, VI, JA, ZH,
  KO) with automatic detection, an in-game picker, and a DF font whose glyph
  set is generated from the dictionary.
- **Settings** — persistent sound on/off, controls reference, pause menu.
- **Poki SDK** — gameplay_start/stop, interstitial, rewarded revive / x2 scrap,
  `measure` analytics, desktop mock mode.
- **Juice** — weapon arcs, directional blood, sparks, dust shockwaves, camera
  punch/shake/FOV kicks, combo counter, hit flash, low-HP vignette, SFX.
- **Light & shadows** — warm directional sun, hemi ambient, rim/spec accents,
  soft two-layer character contact shadows and baked-in prop/arena shadows.

## Controls

| Action | Desktop | Touch |
|---|---|---|
| Move / strafe | WASD (W forward, S backpedal, A/D side-step) | left virtual stick |
| Camp interaction | walk up to an NPC / gate, then E or tap the prompt | tap the floating prompt |
| Look | mouse (click to lock) | swipe right |
| Attack / 4-step chain | LMB | sword button |
| Guard / timed parry | RMB | shield button |
| Feint (cancel wind-up) | RMB during wind-up | shield during wind-up |
| Kick (breaks guard) | Q | kick button |
| Dash | Space | dash button |
| Aim + throw | hold Shift/F, release | hold dart, drag, release |
| Pick up | E | pickup button |
| Pause | Esc | pause button |

## Project layout

```
main/                 scene switcher (camp <-> arena via collection proxies)
scenes/arena/         match controller, HUD scene, generated-asset factories
scenes/camp/          camp hub controller
modules/
  combat_system.lua   deterministic XZ combat simulation
  ai_brain.lua        melee / thrower / boss behaviour + attack tokens
  char_anim.lua       procedural animation (locomotion, combos, flinch, death)
  character_builder.lua slot-based modular look (body + weapon/shield/helmet/back)
  fx.lua              pooled particles, arcs, shockwaves, directional blood
  camera_rig.lua      follow, arena clamp, shake, punch, FOV kicks
  quality.lua         mobile/desktop quality profile (pool sizes, LOD distance)
  registry.lua        content registry used by all data modules
  match_modes.lua     mode manager (register new modes without touching arena)
  profile.lua         save/load, XP, levels
  audio.lua           throttled SFX playback
  ads.lua             Poki SDK wrapper + local mock
  pool_manager.lua    zero-allocation object pools
docs/
  WARBAND_COMBAT.md   Warband mechanics breakdown + tuning notes
data/
  weapons_db.lua      weapons, shields, mods (registry-driven)
  armor_db.lua        armor tiers and look sockets
  enemies_db.lua      enemy archetypes
  npc_presets.lua     body colours, body shapes, socket items
  arenas_db.lua       arenas, series, waves, challenges, props
  modes.lua           mode handlers (tournament/survival/sparring/challenge)
assets/
  models/generated/   GLB + .model/.go wrappers for the procedural environment kit
  models/shieldwall/  rigged character GLB (6 bodies + weapons/shields/helmets) + .model/.go
  materials/          palette (tint) + palette_vc (COLOR_0) + palette_skinned shaders
  sounds/             procedurally generated WAV SFX
  references/         concept art (excluded from the build via .defignore)
tools/
  blender/generate_assets.py   procedural asset kit + .blend source
  blender/rig_shieldwall.py    rigs/animates the Shieldwall templates -> characters.glb
  gen_character_collection.py  regenerates the character collection
  make_sfx.py                  procedural WAV SFX
  make_web_bundle.py           assembles the branded HTML5/Poki folder
  update_font_chars.py         syncs the DF font glyph set with i18n strings
  build_web.ps1                one-command release build (tests + wasm + zip)
  validate.ps1                 syntax + content checks, optional Bob build
  test_content.lua             pure-Lua content integrity test
  test_combat.lua              pure-Lua combat mechanics test
  test_i18n.lua                localization completeness test
  web/index.html               branded HTML5 loading page
```

## Adding content

Everything gameplay-facing is registered, so the shop/UI/game pick it up
automatically:

```lua
-- data/weapons_db.lua
local WEAPONS = {
  chainsaw = {
    kind = "melee", title = "Бензопила", damage = 45, range = 2.5, arc = 150,
    windup = 0.3, recovery = 0.4, stamina = 18, price = 2500,
    visual = { model = "weapon_saw", color = "steel" }, -- existing mesh variant
  },
}
-- add id to WEAPON_META.order + { tags = {"melee"}, sort = 5 }
```

Adding an enemy is one entry in `data/enemies_db.lua` plus a preset in
`npc_presets.lua`. Adding a new mode is one table in `data/modes.lua` with the
hooks `total/round/start/update/on_kill/reward/rules`; no arena edits required.

Every player-facing title lives in `modules/i18n.lua`. After adding strings,
run `python tools/update_font_chars.py` so the DF font atlas includes any new
glyphs (the release build and `tools/validate.ps1` enforce this).

## Asset pipeline

All environment/prop content is procedurally authored and flat-shaded.  The
player and NPC characters use the Shieldwall template scene
(`postapoc_shieldwall_assets.blend`): one shared skeleton, six body archetypes
and every weapon/shield/helmet/back variant live in
`assets/models/shieldwall/characters.glb`.

```bash
# 1. Generate the procedural environment/prop GLBs + .model/.go wrappers
blender --background --factory-startup --python tools/blender/generate_assets.py

# 2. Rig + animate the Shieldwall character templates and export characters.glb
blender --background postapoc_shieldwall_assets.blend --python tools/blender/rig_shieldwall.py

# 3. Regenerate the character collection (root/shadow/model)
python tools/gen_character_collection.py

# 4. Regenerate combat SFX
python tools/make_sfx.py

# 5. Optional QA renders of the kit -> assets/references/renders
blender --background --factory-startup --python tools/blender/preview_assets.py
```

The rigged character GLB exposes these mesh variants (toggled at runtime with
`model.set_mesh_enabled`):

- bodies: `body_scrapper`, `body_raider`, `body_juggernaut`, `body_warlord`,
  `body_egyptian`, `body_hoplite`
- weapons: pipe, machete, bat, saw, shiv, claw, hammer, crossbow, harpoon,
  dart, spear, khopesh
- shields: stop sign, manhole, car door, round, Egyptian
- helmets: goggles, centurion, welding, bandana, Egyptian, warlord skull
- backs: quiver, pack

Animations: `idle`, `walk`, `run`, `attack_1`, `attack_2`, `attack_3`,
`attack_heavy`, `block`, `hit`, `death`, `aim`, `throw`, `kick`, `dash`.

The asset kit is split into:

- **Body kit** — torso/head/legs/arms/belt/pads/shadow.
- **Slot variants** — 7 weapons, 4 shields, 4 helmets, 2 back items. The builder
  enables exactly one variant per slot; no cube-stretching.
- **Environment modules** — wall + stands with baked crowd, gate, floor with
  baked patches, rocks, barrels, blocks, tires, spikes, torches, statues,
  scrap piles.
- **Camp modules** — forge, tent, ring, dummy, crates, weapon rack, clan
  banner, firewood.
- **FX** — faceted shard.

Tinted meshes use `palette.material` and are recoloured at runtime from
`modules/palette.lua`. Multi-colour merged modules use `palette_vc.material`
with baked `COLOR_0` vertex colours — one draw call per module.

## Web optimisation

- No textures; one shared skinned character collection with baked vertex
  colours and six body archetypes reused for every enemy and NPC.
- Object pools sized by `modules/quality.lua` (16/24/40 on mobile, 20/32/64
  on desktop); distant characters animate every other frame.
- Arena environment is ~70 merged modules instead of ~200 primitive game
  objects; the floor and crowd are single meshes.
- `.defignore` removes concept art, Blender files and tools from the bundle.
- `wasm_streaming = 1`, `scale_mode = stretch` in `game.project`.
- SFX are tiny mono WAVs (2–26 KB); the whole release archive is ~1.6 MB.

## Build & run

### Release HTML5 / Poki build (recommended)

```bash
# checks + wasm-web engine + content archive + branded dist/web + zip
powershell -ExecutionPolicy Bypass -File tools/build_web.ps1
```

Outputs:

- `dist/web/` — upload this folder to Poki (or any static host);
- `dist/scrap_pit_html5.zip` — the same bundle as a portal-ready ZIP;
- `dist/html5bundle/` — raw Bob output, useful for debugging.

`tools/build_web.ps1` locates the Defold editor's Java, Bob jar and `python`
automatically. `-Debug` builds an unoptimised engine, `-SkipTests` skips the
Lua checks and `-NoZip` skips the ZIP step.

The first build needs network access: Bob downloads the pinned dependencies
and asks the Defold build server to compile the wasm engine with the Poki
native extension. Subsequent builds reuse the local cache.

> **Important:** HTML5 archives are **not** interchangeable with desktop
> archives. Lua is compiled differently for the wasm engine, so the archive
> must be produced by the same `--platform wasm-web` Bob invocation (or by
> `Defold → Project → Build → HTML5`). A desktop `game.arcd` in a web bundle
> fails at boot with `bad header in precompiled chunk`.

### Desktop / editor

Use the Defold editor, or Bob directly:

```bash
# x86_64 desktop bundle
java -cp <defold>/packages/defold-<sha>.jar com.dynamo.bob.Bob \
  --root . --platform x86_64-win32 --variant debug --archive \
  --output build/verify
```

### Manual HTML5 bundle

```bash
java -cp <defold>/packages/defold-<sha>.jar com.dynamo.bob.Bob \
  --root . --platform wasm-web --architectures wasm-web --variant release \
  --archive --output build/web-build --bundle-output dist/html5bundle \
  resolve build bundle

python tools/make_web_bundle.py dist/html5bundle dist/web
```

## Checks

```bash
# Lua syntax + content cross-references (weapons -> meshes, presets -> items,
# arena waves -> enemies, modes -> handlers), combat + i18n tests, and a
# check that every localized glyph is present in the DF font.
powershell -ExecutionPolicy Bypass -File tools/validate.ps1

# ...and run a Bob build too
powershell -ExecutionPolicy Bypass -File tools/validate.ps1 -Build

# Add glyphs for new translations to assets/fonts/game_font.font
python tools/update_font_chars.py
```

## Notes

- 1920×1080 reference resolution, GUI anchored; touch controls appear when a
  coarse-pointer touch device is detected (touch laptops keep the desktop UI).
- Save version is `1`; `profile.lua` merges defaults so new fields are safe.
- Poki debug logging is off by default; call `ads.set_debug(true)` locally.
- `game.project` title/version are release metadata: **Scrap Pit 1.0.0**.

## Release checklist

1. `powershell -ExecutionPolicy Bypass -File tools/build_web.ps1`
2. Open `dist/web/index.html` through a local HTTP server and confirm:
   - the branded loading screen appears, then the camp/arena;
   - `PokiSDK.gameLoadingFinished` fires once (console);
   - combat, shop, run restart and all 12 languages work;
   - the browser console has no `DEFOLD:ERROR` lines.
3. Upload `dist/scrap_pit_html5.zip` to the Poki developer dashboard.
4. Bump `version` in `game.project` for the next release.
