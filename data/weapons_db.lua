-- Weapon, shield and blacksmith-module definitions.
-- Add a new weapon by adding one entry + optional tags. The registry builds all
-- shop/loadout lists automatically, so UI and combat pick it up with no edits.
-- `visual.model` is a generated low-poly mesh from tools/blender/generate_assets.py.
local registry = require("modules.registry")

local M = {}

local WEAPONS = {
	rusty_pipe = {
		kind = "melee", title = "Ржавая труба", damage = 12, range = 2.0, arc = 110,
		windup = 0.14, recovery = 0.22, stamina = 7, price = 0,
		damage_type = "blunt", thrust_type = "blunt", heavy_type = "blunt", weight = 0.85,
		visual = { model = "weapon_pipe", color = "rust" },
	},
	spring_machete = {
		kind = "melee", title = "Мачете из рессоры", damage = 16, range = 2.15, arc = 100,
		windup = 0.12, recovery = 0.20, stamina = 7, price = 250,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 0.65,
		bleed_chance = 0.10,
		visual = { model = "weapon_machete", color = "steel" },
	},
	nail_bat = {
		kind = "melee", title = "Бита с гвоздями", damage = 22, range = 2.2, arc = 125,
		windup = 0.20, recovery = 0.28, stamina = 10, price = 500,
		damage_type = "blunt", thrust_type = "blunt", heavy_type = "blunt", weight = 1.25,
		bleed_chance = 0.20,
		visual = { model = "weapon_bat", color = "wood" },
	},
	saw_blade = {
		kind = "melee", title = "Пила на рукоятке", damage = 32, range = 2.4, arc = 145,
		windup = 0.26, recovery = 0.34, stamina = 14, price = 1100,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 1.55,
		bleed_chance = 0.08,
		visual = { model = "weapon_saw", color = "steel_dark" },
	},
	rebar_dart = {
		kind = "throw", title = "Дротики из арматуры", damage = 24, ammo = 3,
		speed = 18, speed_charge = 10, gravity = 9.8, charge_time = 0.55, cooldown = 0.32, price = 0,
		visual = { model = "weapon_dart", color = "rust_dark" },
	},
	harpoon = {
		kind = "throw", title = "Охотничьи гарпуны", damage = 36, ammo = 4,
		speed = 20, speed_charge = 12, gravity = 9.8, charge_time = 0.65, cooldown = 0.38, price = 600,
		visual = { model = "weapon_harpoon", color = "steel" },
	},
	spring_crossbow = {
		kind = "ranged", title = "Рессорный арбалет", damage = 42, ammo = 1, reload = 1.6,
		speed = 38, speed_charge = 0, gravity = 2.0, charge_time = 0.25, cooldown = 0.2, price = 900,
		visual = { model = "weapon_crossbow", color = "brass" },
	},
}

local WEAPON_META = {
	order = { "rusty_pipe", "spring_machete", "nail_bat", "saw_blade",
		"rebar_dart", "harpoon", "spring_crossbow" },
	rusty_pipe = { tags = { "melee" }, sort = 1 },
	spring_machete = { tags = { "melee" }, sort = 2 },
	nail_bat = { tags = { "melee" }, sort = 3 },
	saw_blade = { tags = { "melee" }, sort = 4 },
	rebar_dart = { tags = { "throw" }, sort = 1 },
	harpoon = { tags = { "throw" }, sort = 2 },
	spring_crossbow = { tags = { "ranged" }, sort = 3 },
}
registry.define_all("weapon", WEAPONS, WEAPON_META)

local SHIELDS = {
	road_sign = { title = "Дорожный знак", block = 0.7, price = 150, model = "shield_stop", color = "cloth_red" },
	manhole_cover = { title = "Крышка люка", block = 0.85, price = 400, model = "shield_manhole", color = "steel_dark" },
}
registry.define_all("shield", SHIELDS, {
	order = { "road_sign", "manhole_cover" },
	road_sign = { tags = { "shield" }, sort = 1 },
	manhole_cover = { tags = { "shield" }, sort = 2 },
})

local MODS = {
	barbed_wire = { title = "Колючая проволока", desc = "+25% шанс кровотечения (ближний бой)", price = 300, gears = 1 },
	battery = { title = "Аккумулятор", desc = "Электрошок атакующего при блоке", price = 400, gears = 2 },
	propane = { title = "Баллон с пропаном", desc = "Поджигающие снаряды", price = 450, gears = 2 },
}
registry.define_all("mod", MODS, {
	order = { "barbed_wire", "battery", "propane" },
	barbed_wire = { tags = { "mod" }, sort = 1 },
	battery = { tags = { "mod" }, sort = 2 },
	propane = { tags = { "mod" }, sort = 3 },
})

M.weapons = registry.table("weapon")
M.shields = registry.table("shield")
M.mods = registry.table("mod")
M.melee_order = registry.ids("weapon", "melee")
M.secondary_order = registry.ids("weapon", "throw")
M.secondary_order[#M.secondary_order + 1] = registry.ids("weapon", "ranged")[1]
M.shield_order = registry.ids("shield")
M.mod_order = registry.ids("mod")

M.UPGRADE_MAX = 5
M.UPGRADE_DAMAGE = 0.15

function M.upgrade_cost(level)
	return 120 + level * 140
end

function M.get(id)
	return M.weapons[id]
end

-- Four-step, direction-less attack chain used by every melee weapon.
-- Warband's four directions are replaced by four readable moves with
-- different reach, arc, damage type and timing; the player only clicks.
-- `style` drives both procedural animation and the weapon trail FX.
function M.melee_profile(weapon)
	weapon = weapon or {}
	local arc = weapon.arc or 110
	local cut = weapon.damage_type or "cut"
	local thrust = weapon.thrust_type or "pierce"
	local heavy = weapon.heavy_type or cut
	return {
		{
			style = "slash", type = cut, arc = arc, range = 1.0,
			damage = 1.0, windup = 1.0, recovery = 0.95, step = 2.0, stamina = 1.0,
		},
		{
			style = "backhand", type = cut, arc = arc + 10, range = 0.98,
			damage = 1.08, windup = 0.95, recovery = 1.0, step = 2.25, stamina = 1.0,
		},
		{
			style = "thrust", type = thrust, arc = 46, range = 1.24,
			damage = 1.16, windup = 0.95, recovery = 1.05, step = 3.2, stamina = 0.9,
		},
		{
			style = "overhead", type = heavy, arc = 72, range = 0.96,
			damage = 1.55, windup = 1.24, recovery = 1.3, step = 2.7, stamina = 1.3,
			guard_damage = 1.7,
		},
	}
end

return M
