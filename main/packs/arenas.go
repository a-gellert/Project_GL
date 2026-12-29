components {
  id: "pack"
  component: "/main/packs/pack.script"
}
embedded_components {
  id: "dune_colosseum"
  type: "factory"
  data: "prototype: \"/assets/models/arena/dune_colosseum.go\"\n"
  "load_dynamically: true\n"
  ""
}
embedded_components {
  id: "grand_reactor"
  type: "factory"
  data: "prototype: \"/assets/models/arena/grand_reactor.go\"\n"
  "load_dynamically: true\n"
  ""
}
embedded_components {
  id: "music_fight2"
  type: "sound"
  data: "sound: \"/assets/audio/music_fight2.ogg\"\n"
  "looping: 1\n"
  "group: \"master\"\n"
  "gain: 1.0\n"
  ""
}
