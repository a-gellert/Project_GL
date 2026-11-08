-- Enemy archetypes: combat stats + AI behaviour. `preset` points to npc_presets.
-- ai: "melee" (approach and swing), "thrower" (keep distance, throw darts), "boss" (combo + charge).
-- Add an enemy by adding one entry with tags = { "melee" | "thrower" | "boss" | "semi_boss" }.
local registry = require("modules.registry")

local M = {}

local ENEMIES = {
	runner = {
		preset = "runner", hp = 40, damage = 8, speed = 4.4, armor = 0.0,
		windup = 0.42, recovery = 0.5, range = 1.7, ai = "melee", combo = 1,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 0.55,
		scrap = 12, xp = 15, tags = { "melee", "trash" },
	},
	minion = {
		preset = "minion", hp = 22, damage = 6, speed = 3.6, armor = 0.0,
		windup = 0.5, recovery = 0.6, range = 1.6, ai = "melee", combo = 1,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 0.5,
		scrap = 6, xp = 6, tags = { "melee", "trash" },
	},
	raider = {
		preset = "raider", hp = 70, damage = 12, speed = 3.5, armor = 0.1,
		windup = 0.5, recovery = 0.55, range = 2.0, ai = "melee", combo = 2,
		damage_type = "blunt", thrust_type = "blunt", heavy_type = "blunt", weight = 0.9,
		scrap = 20, xp = 25, tags = { "melee" },
	},
	thrower = {
		preset = "thrower", hp = 50, damage = 14, speed = 3.2, armor = 0.0,
		windup = 0.7, recovery = 1.6, range = 11, ai = "thrower", combo = 1,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 0.5,
		scrap = 18, xp = 22, tags = { "thrower" },
	},
	mutant = {
		preset = "mutant", hp = 90, damage = 15, speed = 3.9, armor = 0.05,
		windup = 0.38, recovery = 0.5, range = 1.9, ai = "melee", combo = 2,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 1.0,
		scrap = 25, xp = 30, tags = { "melee", "brute" },
	},
	brute = {
		preset = "brute", hp = 220, damage = 22, speed = 2.7, armor = 0.25, shield = true,
		windup = 0.75, recovery = 0.8, range = 2.4, ai = "melee", combo = 1,
		damage_type = "blunt", thrust_type = "blunt", heavy_type = "blunt", weight = 1.4,
		attack_style = "overhead",
		scrap = 70, xp = 80, gears = 1, semi_boss = true, tags = { "melee", "semi_boss" },
	},
	boss = {
		-- preset is chosen per arena (arenas_db.boss)
		hp = 420, damage = 26, speed = 3.2, armor = 0.3, shield = true,
		windup = 0.6, recovery = 0.7, range = 2.6, ai = "boss", combo = 3,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "cut", weight = 1.6,
		scrap = 160, xp = 200, gears = 2, boss = true, tags = { "boss" },
	},
}

local META = { order = { "runner", "minion", "raider", "thrower", "mutant", "brute", "boss" } }
for i, id in ipairs(META.order) do META[id] = { tags = ENEMIES[id].tags, sort = i } end
registry.define_all("enemy", ENEMIES, META)

M.enemies = registry.table("enemy")

-- Stat multiplier per arena tier.
function M.tier_mult(tier)
	return 1 + (tier - 1) * 0.6
end

return M
