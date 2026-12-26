-- Всё, что можно надеть и взять в руки. `mesh` — имена мешей из docs/ART_CONTRACT.md.
-- Названия и описания — в data/lang/*.lua: ключи item_<id> и class_<grip>.
--
-- Оружие: dmg — урон, type — cut / pierce / blunt, reach — достаёт от центра бойца, м,
--   up / swing / back — замах, удар и возврат, с, st — выносливость за удар, arc — размах, градусы,
--   shield — множитель урона по щиту, knock — шанс сбить с ног, cleave — сколько врагов задевает один удар,
--   near — ближе этого расстояния оружие бьёт вполсилы (копьё), moves — порядок ударов без указания направления.
-- Броня: armor — очки защиты, w — вес (замедляет и утомляет).
-- tier — с какой арены продаётся, price — лом, gears — шестерни.
local M = {}

M.weapons = {
	pipe    = { grip = "1h", mesh = { "w_pipe" }, dmg = 17, type = "blunt", reach = 1.75, up = 0.30, swing = 0.17, back = 0.32, st = 9, arc = 130, tier = 1, price = 0, w = 1 },
	machete = { grip = "1h", mesh = { "w_machete" }, dmg = 20, type = "cut", reach = 1.75, up = 0.26, swing = 0.15, back = 0.29, st = 9, arc = 130, bleed = 0.15, tier = 1, price = 220, w = 1 },
	wrench  = { grip = "1h", mesh = { "w_wrench" }, dmg = 22, type = "blunt", reach = 1.68, up = 0.33, swing = 0.17, back = 0.35, st = 11, arc = 125, knock = 0.12, tier = 1, price = 320, w = 2 },
	gladius = { grip = "1h", mesh = { "w_gladius" }, dmg = 23, type = "cut", reach = 1.66, up = 0.23, swing = 0.14, back = 0.26, st = 9, arc = 120, thrust = 1.25, tier = 2, price = 780, w = 1, moves = { "right", "thrust", "left" } },
	signaxe = { grip = "1h", mesh = { "w_signaxe" }, dmg = 35, type = "cut", reach = 1.75, up = 0.31, swing = 0.18, back = 0.33, st = 10, arc = 130, shield = 2.4, tier = 2, price = 860, w = 2 },
	mace    = { grip = "1h", mesh = { "w_mace" }, dmg = 28, type = "blunt", reach = 1.75, up = 0.37, swing = 0.18, back = 0.36, st = 13, arc = 125, knock = 0.15, shield = 1.3, tier = 3, price = 1700, w = 3 },
	trident = { grip = "spear", mesh = { "w_trident" }, dmg = 27, type = "pierce", reach = 2.65, up = 0.3, swing = 0.15, back = 0.31, st = 10, arc = 110, near = 0.95, thrust = 1.15, side = 0.6, tier = 2, price = 900, w = 2, moves = { "thrust", "thrust", "right" } },
	bat     = { grip = "2h", mesh = { "w_bat" }, dmg = 26, type = "blunt", reach = 2.0, up = 0.40, swing = 0.19, back = 0.38, st = 14, arc = 150, knock = 0.15, cleave = 2, shield = 1.3, tier = 1, price = 380, w = 3 },
	blade   = { grip = "2h", mesh = { "w_blade" }, dmg = 39, type = "cut", reach = 2.25, up = 0.40, swing = 0.19, back = 0.40, st = 15, arc = 155, cleave = 3, bleed = 0.12, tier = 2, price = 1050, w = 3 },
	glaive  = { grip = "2h", mesh = { "w_glaive" }, dmg = 42, type = "cut", reach = 2.60, up = 0.42, swing = 0.21, back = 0.4, st = 16, arc = 165, cleave = 3, tier = 3, price = 2100, w = 4 },
	sledge  = { grip = "2h", mesh = { "w_sledge" }, dmg = 45, type = "blunt", reach = 2.05, up = 0.52, swing = 0.21, back = 0.50, st = 20, arc = 140, knock = 0.38, cleave = 2, shield = 1.9, tier = 3, price = 2300, w = 6, moves = { "over", "right", "left" } },
	saw     = { grip = "2h", mesh = { "w_saw" }, dmg = 52, type = "cut", reach = 2.25, up = 0.47, swing = 0.23, back = 0.46, st = 19, arc = 150, cleave = 3, bleed = 0.35, shield = 1.7, tier = 3, price = 3600, gears = 12, w = 6 },
	knives  = { grip = "dual", mesh = { "w_knife_r", "w_knife_l" }, dmg = 14, type = "cut", reach = 1.50, up = 0.17, swing = 0.12, back = 0.19, st = 7, arc = 130, bleed = 0.15, tier = 1, price = 420, w = 1 },
	claws   = { grip = "dual", mesh = { "w_claw_r", "w_claw_l" }, dmg = 17, type = "cut", reach = 1.45, up = 0.17, swing = 0.12, back = 0.19, st = 7, arc = 130, bleed = 0.30, tier = 3, price = 1900, gears = 4, w = 1 },
}
M.weapon_order = { "pipe", "machete", "wrench", "gladius", "signaxe", "mace", "trident", "bat", "blade", "glaive", "sledge", "saw", "knives", "claws" }

-- Метательное и стрелковое: третий слот, работает с любым оружием.
M.ranged = {
	javelin  = { kind = "throw", mesh = "w_javelin", dmg = 34, type = "pierce", ammo = 3, speed = 20, up = 0.32, back = 0.40, tier = 1, price = 0, w = 1, take = true, shield = 1.4 },
	net      = { kind = "net", mesh = "w_net", dmg = 4, type = "blunt", ammo = 2, speed = 13, up = 0.32, back = 0.45, tier = 2, price = 700, w = 1, root = 2.4 },
	crossbow = { kind = "bow", mesh = "w_crossbow", dmg = 44, type = "pierce", ammo = 8, speed = 34, up = 0.40, back = 0.30, reload = 1.6, tier = 2, price = 1300, gears = 2, w = 2, shield = 1.2 },
}
M.ranged_order = { "javelin", "net", "crossbow" }

-- Щит: hp — прочность, arc — сколько закрывает, градусы.
M.shields = {
	lid     = { mesh = "s_lid", hp = 70, arc = 130, w = 1, tier = 1, price = 120 },
	stop    = { mesh = "s_stop", hp = 105, arc = 145, w = 2, tier = 1, price = 340 },
	tire    = { mesh = "s_tire", hp = 140, arc = 140, w = 3, tier = 2, price = 640, bash = 1.5 },
	scutum  = { mesh = "s_scutum", hp = 175, arc = 175, w = 4, tier = 2, price = 980 },
	manhole = { mesh = "s_manhole", hp = 230, arc = 150, w = 5, tier = 3, price = 1600, bash = 1.7 },
	door    = { mesh = "s_door", hp = 270, arc = 195, w = 7, tier = 3, price = 2200, gears = 3 },
}
M.shield_order = { "lid", "stop", "tire", "scutum", "manhole", "door" }

-- Броня по местам. perk — небольшая особенность, её читает modules/stats.lua.
M.armor = {
	helm = {
		bucket   = { mesh = "helm_bucket", armor = 5, w = 1, tier = 1, price = 90 },
		pot      = { mesh = "helm_pot", armor = 4, w = 0, tier = 1, price = 60 },
		cone     = { mesh = "helm_cone", armor = 2, w = 0, tier = 1, price = 150, perk = "favor" },
		goggles  = { mesh = "helm_goggles", armor = 6, w = 0, tier = 1, price = 210 },
		hockey   = { mesh = "helm_hockey", armor = 9, w = 1, tier = 2, price = 420 },
		biker    = { mesh = "helm_biker", armor = 12, w = 2, tier = 2, price = 640 },
		gasmask  = { mesh = "helm_gasmask", armor = 10, w = 1, tier = 2, price = 700, perk = "fire" },
		welding  = { mesh = "helm_welding", armor = 14, w = 2, tier = 2, price = 860 },
		legion   = { mesh = "helm_legion", armor = 17, w = 2, tier = 3, price = 1400 },
		murmillo = { mesh = "helm_murmillo", armor = 21, w = 3, tier = 3, price = 1900, gears = 2 },
		warlord  = { mesh = "helm_warlord", armor = 24, w = 4, tier = 3, price = 2600, gears = 8 },
	},
	torso = {
		rags   = { mesh = "torso_rags", armor = 2, w = 0, tier = 1, price = 0 },
		straps = { mesh = "torso_straps", armor = 7, w = 1, tier = 1, price = 180 },
		tire   = { mesh = "torso_tire", armor = 13, w = 3, tier = 1, price = 420 },
		chain  = { mesh = "torso_chain", armor = 19, w = 3, tier = 2, price = 960 },
		plate  = { mesh = "torso_plate", armor = 27, w = 5, tier = 3, price = 1900 },
		hazard = { mesh = "torso_hazard", armor = 35, w = 8, tier = 3, price = 3400, gears = 10 },
	},
	arms = {
		wraps   = { mesh = "arm_wraps", armor = 1, w = 0, tier = 1, price = 50 },
		tire    = { mesh = "arm_tire", armor = 5, w = 1, tier = 1, price = 240 },
		spikes  = { mesh = "arm_spikes", armor = 7, w = 1, tier = 2, price = 620, perk = "thorns" },
		plate   = { mesh = "arm_plate", armor = 11, w = 2, tier = 2, price = 900 },
		exhaust = { mesh = "arm_exhaust", armor = 14, w = 3, tier = 3, price = 1700, gears = 2 },
	},
	legs = {
		loin   = { mesh = "legs_loin", armor = 1, w = 0, tier = 1, price = 0 },
		pants  = { mesh = "legs_pants", armor = 4, w = 0, tier = 1, price = 140 },
		skirt  = { mesh = "legs_skirt", armor = 9, w = 1, tier = 2, price = 560 },
		plates = { mesh = "legs_plates", armor = 15, w = 3, tier = 3, price = 1500 },
	},
	boots = {
		wraps   = { mesh = "boots_wraps", armor = 1, w = 0, tier = 1, price = 40 },
		leather = { mesh = "boots_leather", armor = 4, w = 0, tier = 1, price = 160 },
		steel   = { mesh = "boots_steel", armor = 9, w = 2, tier = 2, price = 720 },
	},
	back = {
		cape   = { mesh = "back_cape", armor = 1, w = 0, tier = 1, price = 260, perk = "favor" },
		pack   = { mesh = "back_pack", armor = 1, w = 1, tier = 1, price = 380, perk = "ammo" },
		quiver = { mesh = "back_quiver", armor = 0, w = 0, tier = 2, price = 520, perk = "ammo" },
		flag   = { mesh = "back_flag", armor = 0, w = 0, tier = 2, price = 640, perk = "favor" },
	},
}
M.armor_order = {
	helm = { "pot", "bucket", "cone", "goggles", "hockey", "biker", "gasmask", "welding", "legion", "murmillo", "warlord" },
	torso = { "rags", "straps", "tire", "chain", "plate", "hazard" },
	arms = { "wraps", "tire", "spikes", "plate", "exhaust" },
	legs = { "loin", "pants", "skirt", "plates" },
	boots = { "wraps", "leather", "steel" },
	back = { "cape", "pack", "quiver", "flag" },
}

-- Слоты в порядке показа. `none` — слот можно оставить пустым.
M.slots = {
	{ id = "weapon" },
	{ id = "shield", none = true },
	{ id = "ranged", none = true },
	{ id = "helm", none = true },
	{ id = "torso", none = true },
	{ id = "arms", none = true },
	{ id = "legs" },
	{ id = "boots", none = true },
	{ id = "back", none = true },
}
M.ARMOR_SLOTS = { "helm", "torso", "arms", "legs", "boots", "back" }

function M.table_of(slot)
	if slot == "weapon" then return M.weapons, M.weapon_order end
	if slot == "ranged" then return M.ranged, M.ranged_order end
	if slot == "shield" then return M.shields, M.shield_order end
	return M.armor[slot], M.armor_order[slot]
end

function M.get(slot, id)
	local t = M.table_of(slot)
	return t and id and t[id] or nil
end

--- Ключ вещи в сохранении: у брони разных мест бывают одинаковые имена.
function M.key(slot, id) return slot .. ":" .. id end

--- Щит помещается только с одноручным оружием и копьём.
function M.can_hold_shield(weapon_id)
	local w = M.weapons[weapon_id]
	return w ~= nil and (w.grip == "1h" or w.grip == "spear")
end

M.UPGRADE_MAX = 5
M.UPGRADE_STEP = 0.08

--- Цена улучшения вещи с уровня `level` на следующий: лом, шестерни.
function M.upgrade_cost(item, level)
	local base = math.max(120, item.price or 0)
	local scrap = math.floor((60 + base * 0.32) * (1 + level * 0.75) / 10 + 0.5) * 10
	local gears = level >= 3 and (level - 2) * (item.tier or 1) or 0
	return scrap, gears
end

-- Внешность: только вид, на бой не влияет.
M.look = {
	face = { "angry", "grim", "mad", "patch", "scar", "paint", "old" },
	hair = { "none", "buzz", "mohawk", "topknot", "dreads", "long" },
	beard = { "none", "moustache", "full", "braid" },
	skin = { "f6d9c0", "e8b48c", "c98a5e", "9a6240", "6b412b", "d8d2c4", "9fb37a" },
	hair_color = { "2a211c", "5a3a22", "a5672e", "d9b45a", "b8402a", "8f8f92", "3f7a6e", "7a4a9a" },
	cloth = { "c8352b", "2f62b8", "e0a52e", "3f8f4a", "7b3f9d", "d86a24", "2b2b30", "d9d3c6", "2a9d9a", "c2447a" },
	accent = { "e0a52e", "c8352b", "f0ead8", "2b2b30", "2f62b8", "3f8f4a", "d86a24", "9fd8e8" },
}
M.look_order = { "face", "hair", "beard", "skin", "hair_color", "cloth", "accent" }

return M
