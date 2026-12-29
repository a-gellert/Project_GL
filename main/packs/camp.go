components {
  id: "pack"
  component: "/main/packs/pack.script"
}
components {
  id: "items"
  component: "/main/packs/items.script"
}
embedded_components {
  id: "camp"
  type: "factory"
  data: "prototype: \"/assets/models/camp/camp.go\"\n"
  "load_dynamically: true\n"
  ""
}
embedded_components {
  id: "music_camp"
  type: "sound"
  data: "sound: \"/assets/audio/music_camp.ogg\"\n"
  "looping: 1\n"
  "group: \"master\"\n"
  "gain: 1.0\n"
  ""
}
