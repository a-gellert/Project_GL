-- Combat math from the design doc. Pure functions, no engine calls.
--
-- Warband-inspired armour model: the same armour value protects differently
-- against cut / pierce / blunt attacks.  `speed_mult` and `sweet_mult` are the
-- close-combat timing/spacing rewards calculated in modules/combat_system.lua.
local M = {}

M.BASE_HP = 100
M.BASE_STR = 10
M.BASE_AGI = 10
M.POINTS_PER_LEVEL = 10
M.ARMOR_CAP = 0.75

-- How much of the armour percentage applies to each damage type.
-- Cut is stopped by armour, pierce slips through, blunt transfers the impact.
M.ARMOR_VS_TYPE = {
	cut = 1.0,
	pierce = 0.72,
	blunt = 0.55,
}

local function clamp_armor(armor_percent)
	return math.min(math.max(armor_percent or 0, 0.0), M.ARMOR_CAP)
end

local function armor_effect(damage_type)
	return M.ARMOR_VS_TYPE[damage_type or "cut"] or 1.0
end

local function variance()
	return 0.9 + (math.random() * 0.2)
end

function M.calculate_melee_damage(base_weapon_dmg, str, agi, armor_percent, damage_type, speed_mult, sweet_mult)
	local raw_dmg = base_weapon_dmg * (1 + str / 100) * (1 + agi / 150)
	local armor = clamp_armor(armor_percent) * armor_effect(damage_type)
	return raw_dmg * variance() * (1 - armor) * (speed_mult or 1) * (sweet_mult or 1)
end

function M.calculate_ranged_damage(base_weapon_dmg, str, agi, armor_percent, damage_type)
	local raw_dmg = base_weapon_dmg * (1 + str / 150) * (1 + agi / 100)
	local armor = clamp_armor(armor_percent) * armor_effect(damage_type or "pierce")
	return raw_dmg * variance() * (1 - armor)
end

-- Flat damage (enemies, statuses): only variance, type and armor.
function M.calculate_flat_damage(dmg, armor_percent, damage_type, speed_mult, sweet_mult)
	local armor = clamp_armor(armor_percent) * armor_effect(damage_type)
	return dmg * variance() * (1 - armor) * (speed_mult or 1) * (sweet_mult or 1)
end

function M.get_move_speed(base_speed, agi)
	return base_speed * (1 + (agi - 10) / 200)
end

function M.get_attack_rate(agi)
	return 1.0 + (agi - 10) / 100
end

function M.get_max_stamina(agi)
	return 100 + (agi - 10)
end

-- Player stats from invested points: { hp, str, agi }.
function M.player_stats(points)
	return {
		hp = M.BASE_HP + (points.hp or 0),
		str = M.BASE_STR + (points.str or 0),
		agi = M.BASE_AGI + (points.agi or 0),
	}
end

return M
