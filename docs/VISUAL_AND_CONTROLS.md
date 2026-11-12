# Visual references and controls

## `assets/references/`

The POLYGON reference sheets set the target look:

- warm sand + rust/steel/cloth accents;
- strong low-angle sun, cool/dark ambient in the shade;
- every character and prop is grounded by a contact/cast shadow;
- chunky silhouettes, flat faceted faces, no textures;
- layered arena walls, banners, crowd silhouettes, stone slabs and dust;
- readable poses: big wind-ups, clear shield line, separate kick silhouette.

What was changed to move the project closer:

- `assets/materials/palette.fp` / `palette_vc.fp`: stronger sun/ambient
  contrast, warm bounce from the sand, subtle rim and sun glint;
- `entities/character/character.collection`: two-layer character contact
  shadow (soft penumbra + dark core), offset away from the sun;
- `assets/models/shieldwall/characters.glb`: one shared skeleton, six
  Shieldwall body archetypes (scrapper, raider, juggernaut, warlord, Egyptian,
  hoplite) and all weapon/shield/helmet/back variants, with baked clips for
  idle/walk/run/attacks/block/hit/death;
- `scenes/arena/arena.script` and `scenes/camp/camp.script`: contact shadows
  under props, rocks, tires, statues, torches, wall bases and gate; arena gate
  banners and a broken stone ring on the sand;
- slower, more grounded locomotion and footfall dust in the arena.

## War the Knights (CrazyGames)

Reference: <https://www.crazygames.com/game/war-the-knights>

Notable third-person action controls / feel:

- WASD movement, camera-relative; E to interact; F kick; LMB attack, RMB
  block/aim; Shift sprint; Z crouch; middle mouse throw.
- Readable third-person combat with a strong block/parry loop, kicks and
  crowd brawls rather than a top-down clicker.
- Interaction prompts appear when close to objects rather than a permanent
  menu bar.

What was adopted here:

- camp interaction by walking up to an NPC/gate, with a floating `E` prompt
  (no permanent merchant/arena buttons);
- camera-relative movement: W forward, S backpedal, A/D side-step, while the
  character keeps facing the camera/target;
- `F`-style kick already mapped to `Q` (kept from the combat layout);
- third-person camera, readable wind-ups, shield/kick/parry loop.
