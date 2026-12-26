-- Из снаряжения и навыков — цифры бойца. Чистые функции, без движка.
local items = require("data.items_db")

local M = {}

M.BASE_HP, M.BASE_STAMINA, M.BASE_SPEED = 100, 100, 4.25
M.POINTS_PER_LEVEL = 2
M.LEVEL_MAX = 30
M.ATTRS = { "str", "agi", "vit", "sta" }
M.ATTR_MAX = 15

-- Как броня держит разные удары: рубящий хуже всего, дробящий проминает.
M.VS = { cut = 1.1, pierce = 0.72, blunt = 0.55 }

function M.armor_factor(armor, kind)
	local a = math.max(0, armor or 0) * (M.VS[kind] or 1)
	return 65 / (65 + a)
end

function M.xp_to_next(level) return 60 + (level - 1) * 55 end

--- gear: { weapon=, shield=, ranged=, helm=, ... } — id вещей; up: { ["weapon:pipe"]=уровень }.
function M.armor_total(gear, up)
	local sum, weight = 0, 0
	for _, slot in ipairs(items.ARMOR_SLOTS) do
		local it = items.get(slot, gear[slot])
		if it then
			local lvl = up and up[items.key(slot, gear[slot])] or 0
			sum = sum + it.armor * (1 + lvl * 0.10) + (lvl > 0 and it.armor > 0 and lvl * 0.4 or 0)
			weight = weight + it.w
		end
	end
	return sum, weight
end

function M.has_perk(gear, perk)
	for _, slot in ipairs(items.ARMOR_SLOTS) do
		local it = items.get(slot, gear[slot])
		if it and it.perk == perk then return true end
	end
	return false
end

--- Полный набор цифр для боя. attrs — навыки игрока { str, agi, vit, sta }, opts — надбавки соперников.
function M.build(gear, attrs, up, opts)
	attrs, up, opts = attrs or {}, up or {}, opts or {}
	local weapon_id = items.weapons[gear.weapon] and gear.weapon or "pipe"
	local w = items.weapons[weapon_id]
	local armor, weight = M.armor_total(gear, up)
	weight = weight + w.w
	local shield = items.can_hold_shield(weapon_id) and items.shields[gear.shield or ""] or nil
	if shield then weight = weight + shield.w end
	local ranged = items.ranged[gear.ranged or ""]
	if ranged then weight = weight + ranged.w end
	local str, agi, vit, sta = attrs.str or 0, attrs.agi or 0, attrs.vit or 0, attrs.sta or 0
	-- Сила помогает нести железо.
	local load = math.max(0, weight - 4 - str * 0.6)
	local wup = up[items.key("weapon", weapon_id)] or 0
	local out = {
		weapon_id = weapon_id, weapon = w,
		ranged_id = ranged and gear.ranged or nil, ranged = ranged,
		shield_id = shield and gear.shield or nil,
		hp = math.floor((opts.hp or M.BASE_HP) + vit * 9 + 0.5),
		stamina = (opts.stamina or M.BASE_STAMINA) + sta * 7,
		regen = (22 + sta * 1.3) * (1 - math.min(0.35, load * 0.012)),
		speed = (opts.speed or M.BASE_SPEED) * (1 + agi * 0.012) * (1 - math.min(0.30, load * 0.012)),
		rate = (1 + agi * 0.015) * (1 - math.min(0.12, load * 0.004)),
		dmg = w.dmg * (1 + str * 0.03) * (1 + wup * items.UPGRADE_STEP) * (opts.dmg or 1),
		ranged_dmg = ranged and ranged.dmg * (1 + agi * 0.03) * (1 + (up[items.key("ranged", gear.ranged)] or 0) * items.UPGRADE_STEP) * (opts.dmg or 1) or 0,
		ammo = ranged and ranged.ammo + (M.has_perk(gear, "ammo") and (ranged.kind == "bow" and 4 or 1) or 0) or 0,
		armor = armor + (opts.armor or 0), weight = weight, load = load,
		helm = items.get("helm", gear.helm) ~= nil,
		dodge_cost = 20 + load * 0.9,
		perk_favor = M.has_perk(gear, "favor"), perk_fire = M.has_perk(gear, "fire"), perk_thorns = M.has_perk(gear, "thorns"),
	}
	if shield then
		local lvl = up[items.key("shield", gear.shield)] or 0
		out.shield = { hp = shield.hp * (1 + lvl * 0.12), max = shield.hp * (1 + lvl * 0.12), arc = shield.arc, bash = shield.bash or 1 }
	end
	return out
end

return M
