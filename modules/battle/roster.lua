-- Собирает бойцов из таблиц: снаряжение по уровню арены, внешность, цифры.
local items = require("data.items_db")
local db = require("data.fighters_db")
local stats = require("modules.battle.stats")
local ai = require("modules.battle.ai")
local C = require("modules.battle.combat")

local M = {}

local function pick(rnd, list)
	return list[math.floor(rnd() * #list) + 1]
end

function M.random_look(rnd, cloth)
	local L = items.look
	return {
		face = pick(rnd, L.face), hair = pick(rnd, L.hair), beard = rnd() < 0.5 and "none" or pick(rnd, L.beard),
		skin = math.floor(rnd() * 6) + 1, hair_color = math.floor(rnd() * 6) + 1,
		cloth = cloth or math.floor(rnd() * #L.cloth) + 1, accent = math.floor(rnd() * #L.accent) + 1,
	}
end

--- Рядовой боец класса `class` для арены уровня tier.
function M.fighter(class, tier, rnd)
	local c = db.classes[class]
	local gear = { weapon = pick(rnd, c.weapons[tier]) }
	if c.shields then gear.shield = pick(rnd, c.shields[tier]) end
	gear.ranged = c.ranged
	for slot, list in pairs(db.tier_gear[tier]) do
		local id = pick(rnd, list)
		if id ~= "" then gear[slot] = id end
	end
	if class == "shooter" then gear.back = "quiver" end
	return { class = class, gear = gear, look = M.random_look(rnd), hp = c.hp, str = c.str, speed = c.speed, scale = c.scale or (0.95 + rnd() * 0.09), poise = c.poise, ai = c.ai }
end

function M.champion(id, rnd)
	local h = db.champions[id]
	local c = db.classes[h.class]
	local p = {}
	for k, v in pairs(c.ai) do p[k] = v end
	for k, v in pairs(h.ai or {}) do p[k] = v end
	local look = M.random_look(rnd)
	look.hair, look.beard = "none", "none"
	for k, v in pairs(h.look or {}) do look[k] = v end
	return { class = h.class, champion = id, name = id, gear = h.gear, look = look, hp = h.hp, str = c.str, speed = c.speed, scale = h.scale or 1, poise = h.poise or 12, ai = p, boss = h.boss, named = true }
end

--- Сила растёт с уровнем арены.
M.TIER_HP = { 1.15, 1.75, 2.45 }
M.TIER_DMG = { 0.46, 0.58, 0.70 }
M.TIER_SKILL = { 0.80, 1.0, 1.18 }

--- opts: team, x, z, face, weak, cloth
function M.spawn(w, f, tier, opts)
	local k = opts.weak or 1
	local hp = f.named and f.hp * k or f.hp * M.TIER_HP[tier] * k
	local st = stats.build(f.gear, { str = f.str }, nil, { hp = hp, dmg = M.TIER_DMG[tier] * (0.5 + 0.5 * k) * (opts.dmg or 1), speed = f.speed })
	st.regen = st.regen * 0.9
	local look = f.look
	if opts.cloth then
		look = {}
		for a, b in pairs(f.look) do look[a] = b end
		look.cloth = opts.cloth
	end
	local u = C.add_unit(w, { st = st, team = opts.team, x = opts.x, z = opts.z, face = opts.face, scale = f.scale, poise = f.poise, name = f.name, class = f.class, boss = f.boss, gear = f.gear, look = look, ref = f })
	u.named = f.named
	ai.init(u, f.ai, M.TIER_SKILL[tier] * (opts.skill or 1))
	return u
end

return M
