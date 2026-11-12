// Generates entities/character/character.collection for the skinned Shieldwall
// character model.  The body/equipment variants are meshes inside
// assets/models/shieldwall/characters.glb; the collection only needs the root,
// two contact-shadow layers and one model game object.
// Run: node tools/gen_character.js
const fs = require("fs");
const path = require("path");

const v3 = (n, [x, y, z]) => `  ${n} {\n    x: ${x}\n    y: ${y}\n    z: ${z}\n  }\n`;

let out = 'name: "character"\n';
out += 'embedded_instances {\n  id: "root"\n';
for (const child of ["shadow_soft", "shadow", "model"]) {
  out += `  children: "${child}"\n`;
}
out += '  data: ""\n' + v3("position", [0, 0, 0]) + v3("scale3", [1, 1, 1]) + '}\n';

out += 'instances {\n  id: "shadow_soft"\n';
out += '  prototype: "/assets/models/generated/char_shadow.go"\n';
out += v3("position", [0, 0.012, 0]) + v3("scale3", [1.75, 1, 2.15]) + '}\n';

out += 'instances {\n  id: "shadow"\n';
out += '  prototype: "/assets/models/generated/char_shadow.go"\n';
out += v3("position", [0, 0.024, 0]) + v3("scale3", [1.12, 1, 1.46]) + '}\n';

out += 'instances {\n  id: "model"\n';
out += '  prototype: "/assets/models/shieldwall/character.go"\n';
// glTF +Z front -> game -Z front.
out += '  rotation {\n    x: 0\n    y: 1\n    z: 0\n    w: 0\n  }\n';
out += v3("position", [0, 0, 0]) + v3("scale3", [1, 1, 1]) + '}\n';

out += 'scale_along_z: 1\n';
fs.writeFileSync(path.join(__dirname, "..", "entities", "character", "character.collection"), out);
console.log("wrote entities/character/character.collection");
