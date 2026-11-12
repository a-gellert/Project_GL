-- Character looks: body colours per mesh + socket items.
-- `items[x].model` points at a generated low-poly variant slot in character.collection.
-- `body_scale` lets one base body produce runners, brutes and bosses without new meshes.
local registry = require("modules.registry")

local M = {}

local PRESETS = {
	blacksmith = {
		archetype = "juggernaut",
		name = "Р’СѓР»РєР°РЅ",
		body = { skin_color = "dark_soot", torso = "leather", legs = "leather_dark", belt = "rust" },
		sockets = { head = "goggles", hand_r = "smith_hammer" },
		scale = 1.15, body_scale = { torso = 1.1, arm = 1.12, leg = 1.05 },
	},
	trainer = {
		archetype = "hoplite",
		name = "РљР°СЃСЃРёР№",
		body = { skin_color = "tan", torso = "leather", legs = "cloth_red", belt = "brass" },
		sockets = { head = "centurion_helmet", hand_r = "spear", hand_l = "hoplite_shield" },
		scale = 1.05,
	},
	merchant = {
		archetype = "scrapper",
		name = "РЁР°Р№С‚Р°РЅ",
		body = { skin_color = "pale", torso = "cloth_blue", legs = "leather_dark", belt = "brass" },
		sockets = { head = "turban_gasmask", back = "large_junk_pack" },
		scale = 0.95,
	},
	boss_tier_1 = {
		archetype = "juggernaut",
		name = "РњСЏСЃРЅРёРє РЎРІР°Р»РєРё",
		body = { skin_color = "mutant_pale", torso = "rust_dark", legs = "tire", belt = "rust" },
		sockets = { head = "welding_mask", hand_r = "circular_saw_machete", hand_l = "car_door_shield", pads = "rust" },
		scale = 1.3, body_scale = { torso = 1.25, arm = 1.22, leg = 1.15, head = 1.05 },
	},
	boss_tier_2 = {
		archetype = "egyptian",
		name = "РљРѕСЂРѕР»РµРІР° Р”СЋРЅ",
		body = { skin_color = "tan", torso = "brass", legs = "leather_dark", belt = "steel" },
		sockets = { head = "egyptian_helmet", hand_r = "khopesh", hand_l = "egyptian_shield", pads = "brass" },
		scale = 1.25, body_scale = { torso = 1.08, arm = 1.05, leg = 1.1 },
	},
	boss_tier_3 = {
		archetype = "warlord",
		name = "Р РµР°РєС‚РѕСЂ-РљСѓР»Р°Рє",
		body = { skin_color = "mutant_green", torso = "steel", legs = "steel_dark", belt = "copper" },
		sockets = { head = "warlord_helmet", hand_r = "smith_hammer", hand_l = "car_door_shield", pads = "copper" },
		scale = 1.4, body_scale = { torso = 1.3, arm = 1.35, leg = 1.2, head = 1.08 },
	},
	runner = {
		archetype = "scrapper",
		name = "Р‘РµРіСѓРЅ",
		body = { skin_color = "tan", torso = "rags", legs = "rags", belt = "leather_dark" },
		sockets = { hand_r = "shiv", head = "bandana" },
		scale = 0.9, body_scale = { torso = 0.84, arm = 0.9, leg = 0.95 },
	},
	minion = {
		archetype = "scrapper",
		name = "РњРёРЅСЊРѕРЅ",
		body = { skin_color = "pale", torso = "rags", legs = "rags", belt = "rags" },
		sockets = { hand_r = "shiv", head = "bandana" },
		scale = 0.85, body_scale = { torso = 0.8, arm = 0.86, leg = 0.9 },
	},
	raider = {
		archetype = "raider",
		name = "Р РµР№РґРµСЂ",
		body = { skin_color = "tan", torso = "leather", legs = "leather_dark", belt = "rust" },
		sockets = { hand_r = "pipe", head = "bandana" },
		scale = 1.0,
	},
	thrower = {
		archetype = "raider",
		name = "РњРµС‚Р°С‚РµР»СЊ",
		body = { skin_color = "pale", torso = "cloth_blue", legs = "leather", belt = "leather_dark" },
		sockets = { hand_r = "dart", back = "quiver", head = "goggles" },
		scale = 0.95, body_scale = { torso = 0.92, arm = 0.95 },
	},
	mutant = {
		archetype = "juggernaut",
		name = "РњСѓС‚Р°РЅС‚",
		body = { skin_color = "mutant_green", torso = "mutant_green", legs = "rags", belt = "rags" },
		sockets = { hand_r = "claw", head = "welding_mask" },
		scale = 1.1, body_scale = { torso = 1.12, arm = 1.18, leg = 1.06 },
	},
	brute = {
		archetype = "juggernaut",
		name = "Р“СЂРѕРјРёР»Р°",
		body = { skin_color = "dark_soot", torso = "tire", legs = "leather_dark", belt = "rust" },
		sockets = { hand_r = "nail_bat", hand_l = "manhole_cover", pads = "tire", head = "welding_mask" },
		scale = 1.2, body_scale = { torso = 1.28, arm = 1.28, leg = 1.12, head = 1.04 },
	},
	gladiator_a = {
		archetype = "hoplite",
		name = "Р“Р»Р°РґРёР°С‚РѕСЂ",
		body = { skin_color = "tan", torso = "leather", legs = "rags", belt = "rust" },
		sockets = { hand_r = "pipe", head = "bandana" },
		scale = 1.0,
	},
	gladiator_b = {
		archetype = "hoplite",
		name = "Р“Р»Р°РґРёР°С‚РѕСЂ",
		body = { skin_color = "dark_soot", torso = "rags", legs = "leather_dark", belt = "leather" },
		sockets = { hand_r = "wooden_spatha", hand_l = "round_shield", head = "centurion_helmet" },
		scale = 1.05,
	},
}
local PMETA = { order = { "blacksmith", "trainer", "merchant", "boss_tier_1", "boss_tier_2", "boss_tier_3", "runner", "minion", "raider", "thrower", "mutant", "brute", "gladiator_a", "gladiator_b" } }
for i, id in ipairs(PMETA.order) do PMETA[id] = { tags = { "preset" }, sort = i } end
registry.define_all("preset", PRESETS, PMETA)

-- Socket items: model = variant slot from character.collection, color = palette tint.
local ITEMS = {
	goggles = { part = "helmet", model = "helm_goggles", color = "brass" },
	centurion_helmet = { part = "helmet", model = "helm_centurion", color = "brass" },
	egyptian_helmet = { part = "helmet", model = "helm_egyptian", color = "turquoise" },
	warlord_helmet = { part = "helmet", model = "helm_warlord", color = "bone" },
	turban_gasmask = { part = "helmet", model = "helm_goggles", color = "cloth_blue" },
	welding_mask = { part = "helmet", model = "helm_welding", color = "steel_dark" },
	bandana = { part = "helmet", model = "helm_bandana", color = "cloth_red" },
	smith_hammer = { part = "weapon", model = "weapon_hammer", color = "steel_dark" },
	wooden_spatha = { part = "weapon", model = "weapon_machete", color = "wood" },
	circular_saw_machete = { part = "weapon", model = "weapon_saw", color = "steel" },
	shiv = { part = "weapon", model = "weapon_shiv", color = "steel_dark" },
	pipe = { part = "weapon", model = "weapon_pipe", color = "rust" },
	nail_bat = { part = "weapon", model = "weapon_bat", color = "wood" },
	dart = { part = "weapon", model = "weapon_dart", color = "rust_dark" },
	claw = { part = "weapon", model = "weapon_claw", color = "mutant_pale" },
	spear = { part = "weapon", model = "weapon_spear", color = "bronze" },
	khopesh = { part = "weapon", model = "weapon_khopesh", color = "bronze" },
	round_shield = { part = "shield", model = "shield_round", color = "wood" },
	hoplite_shield = { part = "shield", model = "shield_round", color = "cloth_blue" },
	egyptian_shield = { part = "shield", model = "shield_egyptian", color = "turquoise" },
	car_door_shield = { part = "shield", model = "shield_door", color = "barrel_red" },
	manhole_cover = { part = "shield", model = "shield_manhole", color = "steel_dark" },
	large_junk_pack = { part = "back", model = "back_pack", color = "rags" },
	quiver = { part = "back", model = "back_quiver", color = "leather" },
}
local IMETA = { order = { "goggles", "centurion_helmet", "egyptian_helmet", "warlord_helmet", "turban_gasmask", "welding_mask", "bandana", "smith_hammer", "wooden_spatha", "circular_saw_machete", "shiv", "pipe", "nail_bat", "dart", "claw", "spear", "khopesh", "round_shield", "hoplite_shield", "egyptian_shield", "car_door_shield", "manhole_cover", "large_junk_pack", "quiver" } }
for i, id in ipairs(IMETA.order) do IMETA[id] = { tags = { ITEMS[id].part }, sort = i } end
registry.define_all("item", ITEMS, IMETA)

M.presets = registry.table("preset")
M.items = registry.table("item")

return M
