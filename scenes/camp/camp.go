components {
  id: "camp"
  component: "/scenes/camp/camp.script"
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
  id: "floor_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_floor.go\"\n"
}
embedded_components {
  id: "wall_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_wall.go\"\n"
}
embedded_components {
  id: "gate_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_gate.go\"\n"
}
embedded_components {
  id: "forge_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_forge.go\"\n"
}
embedded_components {
  id: "tent_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_tent.go\"\n"
}
embedded_components {
  id: "ring_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_ring.go\"\n"
}
embedded_components {
  id: "dummy_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_dummy.go\"\n"
}
embedded_components {
  id: "crate_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_crate.go\"\n"
}
embedded_components {
  id: "rack_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_rack.go\"\n"
}
embedded_components {
  id: "banner_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_banner.go\"\n"
}
embedded_components {
  id: "firewood_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/camp_firewood.go\"\n"
}
embedded_components {
  id: "barrel_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_barrel.go\"\n"
}
embedded_components {
  id: "torch_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_torch.go\"\n"
}
embedded_components {
  id: "rock_factory"
  type: "factory"
  data: "prototype: \"/assets/models/generated/env_rock.go\"\n"
}
embedded_components {
  id: "sfx_click"
  type: "sound"
  data: "sound: \"/assets/sounds/ui_click.wav\"\n"
}
