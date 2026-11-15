components {
  id: "arena"
  component: "/scenes/arena/arena.script"
}
embedded_components {
  id: "character_factory"
  type: "collectionfactory"
  data: "prototype: \"/entities/character/character.collection\"\n"
}
embedded_components {
  id: "cube_factory"
  type: "factory"
  data: "prototype: \"/assets/models/cube_part.go\"\n"
}
embedded_components {
  id: "sphere_factory"
  type: "factory"
  data: "prototype: \"/assets/models/sphere_part.go\"\n"
}
embedded_components {
  id: "shadow_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/char_shadow.go\"\n"
}
embedded_components {
  id: "banner_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_banner.go\"\n"
}
embedded_components {
  id: "fx_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/fx_shard.go\"\n"
}
embedded_components {
  id: "dart_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/weapon_shiv.go\"\n"
}
embedded_components {
  id: "wall_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_wall.go\"\n"
}
embedded_components {
  id: "stand_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_stand.go\"\n"
}
embedded_components {
  id: "gate_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_gate.go\"\n"
}
embedded_components {
  id: "floor_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_floor.go\"\n"
}
embedded_components {
  id: "barrel_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_barrel.go\"\n"
}
embedded_components {
  id: "block_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_block.go\"\n"
}
embedded_components {
  id: "rock_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_rock.go\"\n"
}
embedded_components {
  id: "tire_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_tire.go\"\n"
}
embedded_components {
  id: "spike_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_spike.go\"\n"
}
embedded_components {
  id: "torch_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_torch.go\"\n"
}
embedded_components {
  id: "statue_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_statue.go\"\n"
}
embedded_components {
  id: "scrap_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_scrap_pile.go\"\n"
}
embedded_components {
  id: "sfx_swing"
  type: "sound"
  data: "sound: \"/assets/sounds/swing_light.wav\"\n"
}
embedded_components {
  id: "sfx_swing_heavy"
  type: "sound"
  data: "sound: \"/assets/sounds/swing_heavy.wav\"\n"
}
embedded_components {
  id: "sfx_hit"
  type: "sound"
  data: "sound: \"/assets/sounds/hit_flesh.wav\"\n"
}
embedded_components {
  id: "sfx_block"
  type: "sound"
  data: "sound: \"/assets/sounds/hit_block.wav\"\n"
}
embedded_components {
  id: "sfx_parry"
  type: "sound"
  data: "sound: \"/assets/sounds/parry.wav\"\n"
}
embedded_components {
  id: "sfx_slam"
  type: "sound"
  data: "sound: \"/assets/sounds/slam.wav\"\n"
}
embedded_components {
  id: "sfx_dash"
  type: "sound"
  data: "sound: \"/assets/sounds/dash.wav\"\n"
}
embedded_components {
  id: "sfx_death"
  type: "sound"
  data: "sound: \"/assets/sounds/death.wav\"\n"
}
embedded_components {
  id: "sfx_click"
  type: "sound"
  data: "sound: \"/assets/sounds/ui_click.wav\"\n"
}
